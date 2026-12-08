// SPDX-License-Identifier: GPL-3.0-only
'use strict';

const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {runInNewContext} = require('node:vm');
const {create} = require('../workspace/ui/pregnancy_journal/journal-store.js');

const empty = {version: 1, records: []};
const row = {
    instance_id: 'host.1', session_id: 'session.1', actor_id: '20522', target_id: '20526',
    completion_index: 1, event_index: 7, status: 'pending_cleanup', draw: 0.02,
};
const first = {version: 1, records: [row]};
const second = {version: 1, records: [{...row, session_id: 'session.2', draw: 0.09}]};

function setup() {
    let save, load;
    const store = create({
        register(callback) { save = callback; },
        onLoad(callback) { load = callback; },
    }, 'view.1');
    return {store, save, load};
}

function write(store, snapshot, sequence = 1, sender = 'relay.1') {
    const {generation, revision, save_epoch} = store.read();
    return {generation, revision, save_epoch, sender, sequence, snapshot};
}

{
    const {store, save} = setup();
    const initial = store.read();
    assert.equal(initial.status, 'awaiting_load');
    assert.equal(save(), null);
    assert.equal(store.read().source, null, 'collection before initialization cannot authorize this view');
    assert.equal(store.write(write(store, first)).code, 'awaiting_load');
    assert.equal(store.confirmMissing('another.view:0').code, 'stale_generation');
    assert.equal(store.confirmMissing(initial.generation).ok, true);
    assert.equal(store.read().source, 'provisional');
    assert.deepEqual(save(), empty);
    assert.equal(store.read().source, 'collected');
    assert.equal(store.read().generation, initial.generation, 'collecting a save preserves the live generation');

    const accepted = store.write(write(store, first));
    assert.deepEqual(accepted, {ok: true, code: 'ok', generation: initial.generation, revision: 1, save_epoch: 2,
        sender: 'relay.1', sequence: 1});
    assert.equal(store.confirmMissing(initial.generation).ok, false);
    assert.deepEqual(save(), first);

    store.read().snapshot.records.pop();
    save().records[0].draw = 0.5;
    assert.deepEqual(save(), first, 'readers and the native collector get detached copies');
}

{
    const {store, save, load} = setup();
    load(JSON.stringify(first));
    const loaded = store.read();
    const oldWrite = write(store, empty, 2);
    assert.equal(loaded.status, 'ready');
    assert.equal(loaded.source, 'restored');
    assert.equal(loaded.revision, 0);
    assert.deepEqual(save(), first);
    assert.equal(store.confirmMissing(loaded.generation).ok, false);

    load(JSON.stringify(second));
    assert.notEqual(store.read().generation, loaded.generation);
    assert.equal(store.read().save_epoch, 0);
    assert.equal(store.write(oldWrite).code, 'stale_generation');
    assert.equal(store.confirmMissing(loaded.generation).code, 'stale_generation');
    assert.deepEqual(save(), second, 'loading a fork replaces the previous snapshot');

    load(JSON.stringify(empty));
    assert.deepEqual(save(), empty, 'an empty save clears previous records');
    assert.equal(store.write(write(store, first)).ok, true, 'the new generation starts at revision zero');

    load('{corrupt');
    assert.equal(store.read().status, 'load_error');
    assert.equal(save(), null, 'a corrupt load never exposes the previous save state');
    assert.equal(store.confirmMissing(store.read().generation).code, 'load_error');
    assert.equal(store.write(write(store, first)).code, 'load_error');
    load(JSON.stringify(first));
    assert.deepEqual(save(), first, 'a later valid load recovers from the error');
}

{
    const {store, save, load} = setup();
    load(JSON.stringify(first));
    const stale = write(store, second);
    assert.equal(stale.save_epoch, 0);
    assert.deepEqual(save(), first);
    const rejected = store.write(stale);
    assert.deepEqual(rejected, {ok: false, code: 'save_epoch_changed', generation: stale.generation,
        revision: 0, save_epoch: 1});
    assert.deepEqual(store.read().snapshot, first);
    assert.equal(store.write({...stale, save_epoch: undefined}).code, 'invalid_request');
    assert.equal(store.write(write(store, second)).save_epoch, 1, 'a fresh request can use the same sequence');

    load(JSON.stringify(first));
    assert.equal(store.read().save_epoch, 0);
    assert.equal(store.write(stale).code, 'stale_generation');
}

{
    const {store, save, load} = setup();
    load(JSON.stringify(empty));
    const delayed = write(store, second, 1, 'relay.2');
    assert.equal(store.write(write(store, first, 2)).ok, true);
    assert.equal(store.write(delayed).code, 'stale_revision');
    assert.equal(store.write(write(store, empty, 1)).code, 'stale_sequence');
    assert.equal(store.write(write(store, empty, 2)).code, 'stale_sequence');
    assert.equal(store.write(write(store, {version: 2, records: []}, 1, 'relay.2')).code, 'invalid_snapshot');
    assert.deepEqual(save(), first, 'rejected writes leave the saved state intact');
    assert.equal(store.write(write(store, second, 1, 'relay.2')).ok, true);
    assert.deepEqual(save(), second, 'a new relay can continue from the current revision');
}

{
    const {store, save, load} = setup();
    load(JSON.stringify(empty));
    const tooMany = Array.from({length: 129}, (_, index) => ({...row, completion_index: index + 1}));
    const invalidSnapshots = [
        {version: 1, records: tooMany},
        {version: 1, records: [row, {...row, event_index: 8}]},
        {version: 1, records: [{...row, target_id: row.actor_id}]},
        {version: 1, records: [{...row, actor_id: 20522}]},
        {version: 1, records: [{...row, completion_index: 2147483648}]},
        {version: 1, records: [{...row, draw: undefined}]},
        {version: 1, records: [{...row, draw: 1}]},
        {version: 1, records: [{...row, other: 1}]},
        ' '.repeat(65536) + JSON.stringify(empty),
    ];
    for (const snapshot of invalidSnapshots) {
        assert.equal(store.write(write(store, snapshot)).code, 'invalid_snapshot');
    }
    assert.deepEqual(save(), empty);
}

{
    const {store, save, load} = setup();
    load(JSON.stringify(first));
    const exposure = {...row, status: 'exposure_open', native_origin: 'autonomy', automated: 'both',
        exposed_at: '638400000000000001', treated: true};
    const later = {...exposure, completion_index: 2, status: 'handoff_claimed', native_origin: 'player',
        exposed_at: '9223371604854775807'};
    delete later.automated;
    const snapshot = {version: 1, records: [exposure, later]};
    assert.equal(store.write(write(store, snapshot)).ok, true);
    assert.deepEqual(save(), snapshot);
    load(JSON.stringify(snapshot));
    assert.deepEqual(store.read().snapshot, snapshot);

    for (const change of [
        {exposed_at: 638400000000000000}, {exposed_at: '9223371604854775808'}, {exposed_at: '01'},
        {exposed_at: undefined}, {draw: undefined}, {native_origin: undefined}, {treated: 'true'},
        {native_origin: 'player'}, {automated: 'performer'}, {automated: undefined},
    ]) {
        assert.equal(store.write(write(store, {version: 1, records: [{...exposure, ...change}]})).code, 'invalid_snapshot');
    }
    assert.deepEqual(save(), snapshot);
}

{
    const store = create(null, 'view.1');
    assert.equal(store.read().status, 'sdk_unavailable');
    assert.equal(store.confirmMissing(store.read().generation).ok, false);
    assert.equal(store.write(write(store, first)).code, 'sdk_unavailable');

    const browser = {window: {}};
    runInNewContext(readFileSync(require.resolve('../workspace/ui/pregnancy_journal/journal-store.js'), 'utf8'), browser);
    assert.equal(typeof browser.window.PregnancyJournalStore.create, 'function');
}

console.log('Pregnancy journal storage passed');
