// SPDX-License-Identifier: GPL-3.0-only
'use strict';

const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {runInNewContext} = require('node:vm');
const source = readFileSync(require.resolve('../workspace/ui/pregnancy_settings/app.js'), 'utf8');

async function test() {
    let preference;
    let writes = 0;
    let failSave = false;
    function mount() {
        function element() {
            return {handlers: {}, addEventListener(event, callback) { this.handlers[event] = callback; }};
        }
        const choices = ['off', 'npc_only', 'full'].map(value => ({
            ...element(),
            value,
            getAttribute(name) { assert.equal(name, 'data-mode'); return this.value; },
            setAttribute(name, state) { assert.equal(name, 'aria-pressed'); this.pressed = state; },
            classList: {toggle(name) { assert.equal(name, 'is-selected'); }},
        }));
        const nodes = Object.fromEntries(['settings', 'status', 'modes', 'apply', 'close'].map(id => [id, element()]));
        nodes.settings.hidden = true;
        nodes.modes.querySelectorAll = () => choices;
        let trigger;
        const window = {
            location: {href: 'coui://inzoi/mod/SceneZOIPregnancyQA_AB1234/ui/pregnancy_settings/index.html'},
            inzoi: {
                trigger: {onActivated(callback) { trigger = callback; }},
                view: {show() {}, hover() {}, hide() {}},
                cli: {async execute(operation, params) {
                    assert.equal(params.mod_id, 'SceneZOIPregnancyQA_AB1234');
                    assert.equal(params.section, 'pregnancy_settings');
                    assert.equal(params.key, 'autonomy_mode');
                    if (operation === 'uimod.cfg_load') {
                        return preference === undefined ? {success: false} : {data: JSON.stringify({value: preference})};
                    }
                    assert.equal(operation, 'uimod.cfg_save');
                    if (failSave) return {success: false};
                    writes += 1;
                    preference = params.value;
                    return {success: true};
                }},
            },
        };
        runInNewContext(source, {window, document: {getElementById: id => nodes[id]}});
        return {
            async open(event = {type: 'command', command: 'pregnancy.settings'}) {
                trigger(event);
                await new Promise(resolve => setImmediate(resolve));
            },
            select(mode) { choices.find(option => option.value === mode).handlers.click(); },
            selected: () => choices.find(option => option.pressed === 'true').value,
            apply: () => nodes.apply.handlers.click(),
            status: () => nodes.status.textContent,
        };
    }

    let view = mount();
    await view.open();
    assert.equal(view.selected(), 'off');
    assert.equal(writes, 0);
    view.select('full');
    assert.equal(writes, 0, 'Full must be applied explicitly');
    await view.apply();
    assert.equal(preference, 'full');
    assert.equal(view.status(), 'Saved');

    view = mount();
    await view.open({type: 'keybind', triggerId: 'pregnancy_settings_key'});
    assert.equal(view.selected(), 'full', 'A remount restores the confirmed preference');
    view.select('npc_only');
    failSave = true;
    await view.apply();
    assert.equal(preference, 'full');
    assert.match(view.status(), /Could not confirm/);
    failSave = false;
    await view.apply();
    assert.equal(preference, 'npc_only');
}

test().then(() => console.log('Pregnancy settings view passed')).catch(error => {
    console.error(error);
    process.exitCode = 1;
});
