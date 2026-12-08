// SPDX-License-Identifier: GPL-3.0-only
(function () {
    'use strict';

    const sdk = window.inzoi;
    if (!sdk || !sdk.cli || typeof sdk.cli.execute !== 'function') return;

    const appOwner = window.location.href.match(/\/([A-Za-z][A-Za-z0-9_-]*_[A-Za-z0-9]{6,16})(?:\/ui)?\/pregnancy_journal\//i);
    const modId = appOwner ? appOwner[1] : 'SceneZOIPregnancy_77FD0233';
    const viewId = 'view.' + Date.now().toString(36) + '.' + Math.random().toString(36).slice(2);
    const store = window.PregnancyJournalStore.create(sdk.saveState, viewId);
    const pollInterval = 250;
    const legacyLoadDelay = 1500;
    const maxPacketLength = 140000;
    let activeWorld;
    let activeSince;
    let provisionalGeneration;
    let previous;

    async function execute(command, params) {
        const reply = await sdk.cli.execute(command, params);
        if (reply && reply.success === false) throw new Error(reply.message);
        const data = reply && reply.data !== undefined ? reply.data : reply;
        if (typeof data !== 'string') return data;
        try { return JSON.parse(data); } catch (_) { return data; }
    }

    function cfg(command, key, value) {
        const params = {mod_id: modId, section: 'pregnancy_journal', key};
        if (value !== undefined) params.value = value;
        return execute(command, params);
    }

    function decodeRequest(raw) {
        if (typeof raw !== 'string' || !raw.length || raw.length > maxPacketLength ||
            raw.length % 2 || /[^0-9a-f]/i.test(raw)) return null;
        try {
            const request = JSON.parse(raw.replace(/../g, pair => String.fromCharCode(parseInt(pair, 16))));
            if (!request || (request.operation !== 'read' && request.operation !== 'write') ||
                typeof request.sender !== 'string' || !/^journal\.[A-Za-z0-9_.-]{1,112}$/.test(request.sender) ||
                !Number.isSafeInteger(request.sequence) || request.sequence < 1) return null;
            return request;
        } catch (_) {
            return null;
        }
    }

    function encode(packet) {
        return JSON.stringify(packet).replace(/./g, letter => letter.charCodeAt(0).toString(16).padStart(2, '0'));
    }

    async function liveState(generation) {
        let world;
        try { world = await execute('game.get_state'); } catch (_) { world = null; }
        const state = store.read();
        if (state.generation !== generation || !world || world.phase !== 'in_game' ||
            world.game_started !== true || world.loading !== false || !(world.possessed_entity_id > 0)) {
            activeWorld = undefined;
            return null;
        }

        const worldKey = [generation, world.map_id, world.possessed_entity_id].join('|');
        const now = performance.now();
        if (activeWorld !== worldKey) {
            activeWorld = worldKey;
            activeSince = now;
        }
        // Legacy saves never call onLoad. Start a provisional journal only after
        // gameplay is stable. A later native callback always replaces this view's state.
        if (state.status === 'awaiting_load' && now - activeSince >= legacyLoadDelay) {
            if (store.confirmMissing(generation).ok) provisionalGeneration = generation;
            return store.read();
        }
        return state;
    }

    async function exchange() {
        const generation = store.read().generation;
        const live = await liveState(generation);
        if (!live) return;
        const value = await cfg('uimod.cfg_load', 'request');
        const state = store.read();
        if (state.generation !== generation) return;
        const raw = value && value.value !== undefined ? value.value : value;
        const request = decodeRequest(raw);
        if (!request) return;

        const read = request.operation === 'read';
        // Cache the response before acknowledging so a cfg failure does not
        // cause a successful compare-and-swap to be applied again.
        const version = read ? [state.status, state.revision, state.save_epoch].join(':') : 'write:' + state.save_epoch;
        if (!previous || previous.raw !== raw || previous.generation !== generation || previous.version !== version) {
            const reply = {operation: request.operation, sender: request.sender, sequence: request.sequence};
            if (read) {
                Object.assign(reply, {generation, revision: state.revision, save_epoch: state.save_epoch, status: state.status});
                if (state.status === 'ready') {
                    reply.source = provisionalGeneration === generation ? 'provisional' : 'restored';
                    reply.snapshot = state.snapshot;
                }
            } else {
                Object.assign(reply, store.write(request));
            }
            previous = {raw, generation, version, packet: encode(reply), published: false};
        }
        if (!previous.published) {
            await cfg('uimod.cfg_save', 'reply', previous.packet);
            previous.published = true;
        }
    }

    async function poll() {
        try { await exchange(); } catch (_) { /* An empty mailbox or interrupted CLI call is retried. */ }
        setTimeout(poll, pollInterval);
    }

    poll();
})();
