// SPDX-License-Identifier: GPL-3.0-only
'use strict';

const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {runInNewContext} = require('node:vm');

const empty = {version: 1, records: []};
const loaded = {version: 1, records: [{
    instance_id: 'host.1', session_id: 'session.1', actor_id: '20522', target_id: '20526',
    completion_index: 1, event_index: 7, status: 'roll_missed', draw: 0.7,
}]};
const gameReady = {phase: 'in_game', game_started: true, loading: false,
    map_id: 'city', possessed_entity_id: 20522};
const sender = 'journal.test';

async function test() {
    let save, load, tick, clock = 0, failAck = false, beforeRequest;
    let world = {...gameReady, loading: true};
    let request = {operation: 'read', sender, sequence: 1};
    const replies = [];
    const window = {
        location: {href: 'coui://inzoi/mod/JournalQA_A1B2C3/ui/pregnancy_journal/index.html'},
        inzoi: {
            saveState: {register(callback) { save = callback; }, onLoad(callback) { load = callback; }},
            cli: {
                async execute(command, params) {
                    if (command === 'game.get_state') return {success: true, data: JSON.stringify(world)};
                    assert.equal(params.mod_id, 'JournalQA_A1B2C3');
                    assert.equal(params.section, 'pregnancy_journal');
                    if (command === 'uimod.cfg_load') {
                        assert.equal(params.key, 'request');
                        if (beforeRequest) beforeRequest();
                        return {success: true, data: JSON.stringify({value: Buffer.from(JSON.stringify(request)).toString('hex')})};
                    }
                    assert.equal(command, 'uimod.cfg_save');
                    assert.equal(params.key, 'reply');
                    if (failAck) {
                        failAck = false;
                        return {success: false, message: 'interrupted write'};
                    }
                    replies.push(JSON.parse(Buffer.from(params.value, 'hex').toString('ascii')));
                    return {success: true};
                },
            },
        },
    };
    const context = {
        window, performance: {now: () => clock},
        setTimeout(callback) {
            assert.equal(tick, undefined, 'only one poll can be scheduled');
            tick = callback;
        },
    };
    for (const file of ['journal-store.js', 'app.js']) {
        const path = require.resolve('../workspace/ui/pregnancy_journal/' + file);
        runInNewContext(readFileSync(path, 'utf8'), context);
    }

    async function step(time) {
        clock = time;
        const callback = tick;
        tick = undefined;
        callback();
        await new Promise(resolve => setImmediate(resolve));
        return replies.at(-1);
    }
    function saved() { return JSON.parse(JSON.stringify(save())); }

    await new Promise(resolve => setImmediate(resolve));
    assert.deepEqual(replies, [], 'no response while loading');
    world = gameReady;
    assert.equal((await step(100)).status, 'awaiting_load');
    await step(1500);
    assert.equal(saved(), null);
    const legacy = await step(1600);
    assert.equal(legacy.source, 'provisional');
    assert.deepEqual(legacy.snapshot, empty);

    const {generation, revision, save_epoch} = legacy;
    request = {operation: 'write', sender, sequence: 2, generation, revision, save_epoch, snapshot: loaded};
    failAck = true;
    assert.equal((await step(1850)).operation, 'read', 'failed ACK leaves the old reply in the mailbox');
    const accepted = await step(2100);
    assert.deepEqual(accepted, {operation: 'write', sender, sequence: 2, ok: true, code: 'ok', generation,
        revision: 1, save_epoch});

    request = {operation: 'write', sender, sequence: 3, generation, revision: 1, save_epoch, snapshot: empty};
    failAck = true;
    assert.equal(await step(2350), accepted);
    assert.deepEqual(saved(), empty, 'the native collector sees the cache before the ACK');
    const stale = await step(2600);
    assert.deepEqual(stale, {operation: 'write', sender, sequence: 3, ok: false, code: 'save_epoch_changed',
        generation, revision: 2, save_epoch: save_epoch + 1}, 'a save invalidates the cached successful ACK');

    request = {operation: 'read', sender, sequence: 4};
    const collected = await step(2700);
    assert.equal(collected.source, 'collected', 'the first native collection authorizes the current view');
    assert.equal(collected.generation, generation);
    assert.equal(collected.save_epoch, save_epoch + 1);

    request = {operation: 'read', sender, sequence: 5};
    beforeRequest = () => load(JSON.stringify(loaded));
    assert.equal(await step(2850), collected, 'a callback during the read discards the old-world exchange');
    beforeRequest = undefined;
    const restored = await step(3100);
    assert.equal(restored.source, 'restored');
    assert.equal(restored.revision, 0);
    assert.equal(restored.save_epoch, 0);
    assert.notEqual(restored.generation, generation);
    assert.deepEqual(restored.snapshot, loaded);
    assert.deepEqual(saved(), loaded);

    load('{corrupt');
    assert.equal((await step(3350)).status, 'load_error');
    const corrupt = await step(4900);
    assert.equal(corrupt.status, 'load_error');
    assert.equal(corrupt.snapshot, undefined);
    assert.equal(corrupt.source, undefined);
    assert.equal(saved(), null);
}

test().then(() => console.log('Pregnancy journal view passed')).catch(error => {
    console.error(error);
    process.exitCode = 1;
});
