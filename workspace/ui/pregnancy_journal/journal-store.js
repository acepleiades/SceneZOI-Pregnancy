// SPDX-License-Identifier: GPL-3.0-only
(function (global) {
    'use strict';

    const MAX_SNAPSHOT_LENGTH = 65536;
    const MAX_RECORDS = 128;
    const MAX_SENDERS = 16;
    const identifier = /^[A-Za-z0-9_.-]{1,120}$/;
    const journalId = /^[A-Za-z0-9_.-]{1,64}$/;
    const participantId = /^[1-9][0-9]{0,19}$/;
    const attemptStatus = /^[a-z][a-z0-9_]{0,63}$/;
    const maxExposureTick = '9223371604854775807';
    const recordFields = new Set(['instance_id', 'session_id', 'actor_id', 'target_id', 'completion_index',
        'event_index', 'status', 'draw', 'exposed_at', 'native_origin', 'automated', 'treated']);

    function validIdentifier(value) {
        return typeof value === 'string' && identifier.test(value);
    }

    function copy(value) {
        return JSON.parse(JSON.stringify(value));
    }

    function validIndex(value) {
        return Number.isInteger(value) && value > 0 && value <= 2147483647;
    }

    function validExposure(row) {
        if (row.status === 'prevented_by_dose' && row.treated !== true) return false;
        const {status, draw, exposed_at, native_origin, automated, treated} = row;
        if (exposed_at === undefined) {
            return status !== 'exposure_open' && native_origin === undefined && automated === undefined && treated === undefined;
        }
        if (typeof exposed_at !== 'string' || !/^(?:0|[1-9][0-9]{0,18})$/.test(exposed_at) ||
            (exposed_at.length === maxExposureTick.length && exposed_at > maxExposureTick) ||
            draw === undefined || (treated !== undefined && typeof treated !== 'boolean')) return false;
        if (native_origin === 'player') return automated === undefined;
        return native_origin === 'autonomy' && (automated === 'actor' || automated === 'target' || automated === 'both');
    }

    function validRecord(row, seen) {
        if (!row || typeof row !== 'object' || Array.isArray(row)) return false;
        const {instance_id, session_id, actor_id, target_id, completion_index, event_index, status, draw} = row;
        const hasDraw = Object.prototype.hasOwnProperty.call(row, 'draw');
        if (Object.keys(row).some(field => !recordFields.has(field)) ||
            typeof instance_id !== 'string' || !journalId.test(instance_id) ||
            typeof session_id !== 'string' || !journalId.test(session_id) ||
            typeof actor_id !== 'string' || !participantId.test(actor_id) ||
            typeof target_id !== 'string' || !participantId.test(target_id) || actor_id === target_id ||
            !validIndex(completion_index) || !validIndex(event_index) ||
            typeof status !== 'string' || !attemptStatus.test(status) || !validExposure(row)) return false;

        if (hasDraw && (typeof draw !== 'number' || !(draw >= 0 && draw < 1))) return false;
        if (!hasDraw && (status === 'pending_cleanup' || status === 'handoff_claimed' || status === 'roll_missed')) {
            return false;
        }

        const id = [instance_id, session_id, actor_id, target_id, completion_index].join('|');
        if (seen.has(id)) return false;
        seen.add(id);
        return true;
    }

    function validateSnapshot(value) {
        try {
            const encoded = typeof value === 'string' ? value : JSON.stringify(value);
            if (!encoded || encoded.length > MAX_SNAPSHOT_LENGTH) return null;
            const data = JSON.parse(encoded);
            if (!data || data.version !== 1 || Object.keys(data).length !== 2 ||
                !Array.isArray(data.records) || data.records.length > MAX_RECORDS) return null;
            const seen = new Set();
            if (!data.records.every(row => validRecord(row, seen))) return null;
            return data;
        } catch (_) {
            return null;
        }
    }

    function create(sdk, generation) {
        if (!validIdentifier(generation)) throw new TypeError('Invalid journal view generation');

        let loadNumber = 0;
        let revision = 0;
        let saveEpoch = 0;
        let snapshot = null;
        let status = 'awaiting_load';
        let source = null;
        const sequences = new Map();

        function currentGeneration() {
            return generation + ':' + loadNumber;
        }

        function result(code, ok, request) {
            const response = {ok, code, generation: currentGeneration(), revision, save_epoch: saveEpoch};
            if (request) {
                response.sender = request.sender;
                response.sequence = request.sequence;
            }
            return response;
        }

        function load(value) {
            if (status === 'sdk_unavailable') return;
            loadNumber += 1;
            revision = 0;
            saveEpoch = 0;
            sequences.clear();
            snapshot = validateSnapshot(value);
            status = snapshot ? 'ready' : 'load_error';
            source = snapshot ? 'restored' : null;
        }

        if (sdk && typeof sdk.register === 'function' && typeof sdk.onLoad === 'function') {
            try {
                sdk.register(() => {
                    saveEpoch += 1;
                    // Native collection establishes save provenance only for a valid current snapshot.
                    if (source === 'provisional') source = 'collected';
                    return snapshot && copy(snapshot);
                });
                sdk.onLoad(load);
            } catch (_) {
                snapshot = null;
                status = 'sdk_unavailable';
            }
        } else {
            status = 'sdk_unavailable';
        }

        return {
            read() {
                return {generation: currentGeneration(), revision, save_epoch: saveEpoch, status, source,
                    snapshot: snapshot && copy(snapshot)};
            },

            confirmMissing(expectedGeneration) {
                if (expectedGeneration !== currentGeneration()) return result('stale_generation', false);
                if (status !== 'awaiting_load') return result(status, false);
                snapshot = {version: 1, records: []};
                status = 'ready';
                source = 'provisional';
                return result('ok', true);
            },

            write(request) {
                if (!request || request.generation !== currentGeneration()) return result('stale_generation', false);
                if (status !== 'ready') return result(status, false);
                if (!validIdentifier(request.sender) || !Number.isSafeInteger(request.sequence) || request.sequence < 1 ||
                    !Number.isSafeInteger(request.save_epoch) || request.save_epoch < 0) {
                    return result('invalid_request', false);
                }
                if (request.save_epoch !== saveEpoch) return result('save_epoch_changed', false);
                const previous = sequences.get(request.sender);
                if (previous !== undefined && request.sequence <= previous) return result('stale_sequence', false);
                if (request.revision !== revision) return result('stale_revision', false);
                if (previous === undefined && sequences.size === MAX_SENDERS) return result('too_many_senders', false);

                const next = validateSnapshot(request.snapshot);
                if (!next) return result('invalid_snapshot', false);
                snapshot = next;
                sequences.set(request.sender, request.sequence);
                revision += 1;
                return result('ok', true, request);
            },
        };
    }

    const store = {create};
    if (typeof module === 'object' && module.exports) module.exports = store;
    else global.PregnancyJournalStore = store;
})(typeof window === 'object' ? window : undefined);
