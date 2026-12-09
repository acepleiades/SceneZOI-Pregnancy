// SPDX-License-Identifier: GPL-3.0-only
'use strict';

const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {runInNewContext} = require('node:vm');

const prompt = {
    open: true, token: 'prompt.159.221.1', target_id: '123', name: '민아 김',
    question_id: 'mod_SpeechBubble_SceneZOIPregnancy_AskConceive', language: 'ko', expires_at: 60,
};
const localizedQuestion = '콘돔 없이 해도 될까?';

function runApp(app, window, fields) {
    const path = require.resolve('../workspace/ui/' + app + '/app.js');
    runInNewContext(readFileSync(path, 'utf8'), {window, ...fields});
}

function mailbox() {
    const mock = {
        time: 59, request: {...prompt}, writes: [], pauses: [], paused: false,
        world: {phase: 'in_game', game_started: true, loading: false, possessed_entity_id: 123},
    };
    mock.date = {now: () => mock.time * 1000};
    mock.cli = {
        async execute(command, params = {}) {
            if (command === 'game.get_state') return {data: JSON.stringify(mock.world)};
            if (command === 'environment.get_time') return {data: {paused: mock.paused}};
            if (command === 'environment.pause') {
                const was_paused = mock.paused;
                mock.paused = params.enable;
                mock.pauses.push(params.enable);
                return {data: {was_paused}};
            }
            if (command === 'l10n.get') {
                assert.equal(params.key, prompt.question_id);
                return {data: {[prompt.question_id]: localizedQuestion}};
            }
            assert.equal(params.mod_id, 'PregnancyQA_A1B2C3');
            if (params.section === 'pregnancy_journal') return {data: {}};
            assert.equal(params.section, 'pregnancy_prompt');
            if (command === 'uimod.cfg_load') {
                assert.equal(params.key, 'request');
                return {data: {value: Buffer.from(JSON.stringify(mock.request)).toString('hex')}};
            }
            assert.equal(command, 'uimod.cfg_save');
            assert.equal(params.key, 'reply');
            mock.writes.push(params.value);
            if (mock.showBarrier && params.value.endsWith('|shown')) await mock.showBarrier;
            return {success: true};
        },
    };
    return mock;
}

function view(mock) {
    let tick;
    const elements = Object.fromEntries(['dialog', 'recipient', 'question', 'yes', 'no'].map(id => [id, {
        hidden: true, disabled: true, focus() { this.hasFocus = true; },
        setAttribute(name) { if (name === 'hidden') this.hidden = true; },
        removeAttribute(name) { if (name === 'hidden') this.hidden = false; },
        addEventListener(_, handler) { this.click = handler; },
    }]));
    runApp('protection_prompt', {
        location: {href: 'coui://inzoi/mod/PregnancyQA_A1B2C3/ui/protection_prompt/index.html'},
        inzoi: {
            cli: mock.cli,
            view: {
                hover(capture) { mock.capturingInput = capture; },
                resize(width, height) { mock.viewSize = [width, height]; },
            },
        },
    }, {
        Date: mock.date,
        document: {
            documentElement: {classList: {toggle(_, enabled) { mock.promptActive = enabled; }}},
            getElementById: id => elements[id], addEventListener() {},
        },
        setTimeout(callback) { tick = callback; },
    });
    return {elements, tick: () => tick()};
}

const flush = () => new Promise(resolve => setImmediate(resolve));

async function modal() {
    const mock = mailbox();
    const app = view(mock);
    let release;
    mock.showBarrier = new Promise(resolve => { release = resolve; });
    await flush();
    assert.equal(app.elements.recipient.textContent, '(민아 김에게)');
    assert.equal(app.elements.question.textContent, localizedQuestion);
    assert.equal(app.elements.yes.disabled, true);
    await app.elements.yes.click();
    assert.deepEqual(mock.writes, [prompt.token + '|shown'], 'no click before shown is acknowledged');
    release();
    await flush();
    assert.equal(app.elements.no.hasFocus, true);
    assert.equal(mock.paused, true);
    assert.equal(mock.promptActive, true);
    mock.time = 65;
    await app.tick();
    assert.equal(app.elements.dialog.hidden, false, 'an open prompt waits beyond its delivery deadline');
    await Promise.all([app.elements.yes.click(), app.elements.no.click()]);
    assert.deepEqual(mock.writes, [prompt.token + '|shown', prompt.token + '|yes']);
    assert.equal(mock.capturingInput, false);
    assert.equal(mock.promptActive, false);
    assert.deepEqual(mock.viewSize, [1, 1]);
    assert.deepEqual(mock.pauses, [true, false]);
    mock.request = {...prompt, token: 'prompt.159.221.2', expires_at: 72};
    await app.tick();
    assert.equal(app.elements.dialog.hidden, false, 'a second prompt opens after the first is hidden');
    await app.elements.no.click();

    const decline = mailbox();
    const visible = view(decline);
    await flush();
    await visible.elements.no.click();
    assert.deepEqual(decline.writes, [prompt.token + '|shown', prompt.token + '|no']);

    const canceled = mailbox();
    const dismissed = view(canceled);
    await flush();
    canceled.request.open = false;
    await dismissed.tick();
    await dismissed.elements.yes.click();
    assert.equal(dismissed.elements.dialog.hidden, true);
    assert.deepEqual(canceled.writes, [prompt.token + '|shown']);

    const stale = mailbox();
    stale.time = 61;
    const expired = view(stale);
    await flush();
    assert.equal(expired.elements.dialog.hidden, true);
    assert.deepEqual(stale.writes, []);

    const prepaused = mailbox();
    prepaused.paused = true;
    const playerPause = view(prepaused);
    await flush();
    await playerPause.elements.no.click();
    assert.equal(prepaused.paused, true);
    assert.deepEqual(prepaused.pauses, [], 'preserve a pause that was already active');
}

modal().then(() => {
    console.log('Pregnancy protection prompt UI tests passed');
}).catch(error => {
    console.error(error);
    process.exitCode = 1;
});
