// SPDX-License-Identifier: GPL-3.0-only
(function () {
    'use strict';

    const sdk = window.inzoi;
    if (!sdk || !sdk.cli || !sdk.trigger || !sdk.view) return;

    const owner = window.location.href.match(/\/([A-Za-z][A-Za-z0-9_-]*_[A-Za-z0-9]{6,16})(?:\/ui)?\/pregnancy_settings\//i);
    const key = {mod_id: owner ? owner[1] : 'SceneZOIPregnancy_77FD0233', section: 'pregnancy_settings', key: 'autonomy_mode'};
    const validModes = new Set(['off', 'npc_only', 'full']);
    const settings = document.getElementById('settings');
    const modes = document.getElementById('modes');
    const status = document.getElementById('status');
    const apply = document.getElementById('apply');
    const close = document.getElementById('close');
    const options = Array.from(modes.querySelectorAll('[data-mode]'));
    let selected = 'off';
    let opening = 0;
    let saving = false;

    async function cfg(operation, params) {
        const result = await sdk.cli.execute(operation, params);
        if (result && result.success === false) throw new Error(result.message);
        const data = result && result.data !== undefined ? result.data : result;
        if (typeof data !== 'string') return data;
        try { return JSON.parse(data); } catch (_) { return data; }
    }

    async function readMode() {
        const result = await cfg('uimod.cfg_load', key);
        const mode = result && result.value !== undefined ? result.value : result;
        if (validModes.has(mode)) return mode;
    }

    function choose(mode) {
        selected = mode;
        for (const option of options) {
            const active = option.getAttribute('data-mode') === mode;
            option.setAttribute('aria-pressed', String(active));
            option.classList.toggle('is-selected', active);
        }
    }

    function busy(value) {
        for (const option of options) option.disabled = value;
        apply.disabled = value;
    }

    async function open() {
        if (saving) return;
        const stamp = ++opening;
        settings.hidden = false;
        sdk.view.show();
        busy(true);
        status.textContent = '';
        let mode;
        try { mode = await readMode(); } catch (_) { /* The preference is absent on first use. */ }
        if (stamp !== opening) return;
        choose(mode || 'off');
        busy(false);
    }

    function dismiss() {
        if (saving) return;
        opening += 1;
        settings.hidden = true;
        sdk.view.hover(false);
        sdk.view.hide();
    }

    settings.addEventListener('mouseenter', () => sdk.view.hover(true));
    settings.addEventListener('mouseleave', () => sdk.view.hover(false));
    for (const option of options) {
        option.addEventListener('click', () => choose(option.getAttribute('data-mode')));
    }
    close.addEventListener('click', dismiss);
    apply.addEventListener('click', async function () {
        if (settings.hidden || apply.disabled || !validModes.has(selected)) return;
        const value = selected;
        saving = true;
        close.disabled = true;
        busy(true);
        try {
            await cfg('uimod.cfg_save', {...key, value});
            if (await readMode() !== value) throw new Error('Setting did not round-trip');
            status.textContent = 'Saved';
        } catch (_) {
            status.textContent = 'Could not confirm the saved setting. Try again.';
        } finally {
            saving = false;
            close.disabled = false;
            busy(false);
        }
    });
    sdk.trigger.onActivated(function (event) {
        if (event && (event.triggerId === 'pregnancy_settings_open' || event.triggerId === 'pregnancy_settings_key'
            || event.command === 'pregnancy.settings' || event.type === 'keybind')) open();
    });
})();
