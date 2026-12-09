// SPDX-License-Identifier: GPL-3.0-only
(function () {
    'use strict';

    const sdk = window.inzoi;
    if (!sdk || !sdk.cli || !sdk.view) return;

    const owner = window.location.href.match(/\/([A-Za-z][A-Za-z0-9_-]*_[A-Za-z0-9]{6,16})(?:\/ui)?\/protection_prompt\//i);
    const modId = owner ? owner[1] : 'SceneZOIPregnancy_77FD0233';
    const dialog = document.getElementById('dialog');
    const recipient = document.getElementById('recipient');
    const question = document.getElementById('question');
    const yes = document.getElementById('yes');
    const no = document.getElementById('no');
    const labels = {
        en: ['To {name}', 'Yes', 'No'],
        ko: ['{name}에게', '예', '아니요'],
        de: ['An {name}', 'Ja', 'Nein'],
        es: ['Para {name}', 'Sí', 'No'],
        fr: ['À {name}', 'Oui', 'Non'],
        it: ['A {name}', 'Sì', 'No'],
        ja: ['{name}へ', 'はい', 'いいえ'],
        nl: ['Aan {name}', 'Ja', 'Nee'],
        pl: ['Do: {name}', 'Tak', 'Nie'],
        pt: ['Para {name}', 'Sim', 'Não'],
        ru: ['Для {name}', 'Да', 'Нет'],
        tr: ['Alıcı: {name}', 'Evet', 'Hayır'],
        'zh-cn': ['给{name}', '是', '否'],
        'zh-tw': ['給{name}', '是', '否'],
    };

    let active;
    let opening = false;
    let saving = false;
    let lastClosed;

    async function execute(command, params) {
        const reply = await sdk.cli.execute(command, params);
        if (reply && reply.success === false) throw new Error(reply.message);
        const data = reply && reply.data !== undefined ? reply.data : reply;
        if (typeof data !== 'string') return data;
        try { return JSON.parse(data); } catch (_) { return data; }
    }

    function cfg(command, key, value) {
        const params = {mod_id: modId, section: 'pregnancy_prompt', key};
        if (value !== undefined) params.value = value;
        return execute(command, params);
    }

    async function readPrompt() {
        const value = await cfg('uimod.cfg_load', 'request');
        const raw = value && value.value !== undefined ? value.value : value;
        if (typeof raw !== 'string' || raw.length > 4096 || raw.length % 2 || !/^[0-9a-f]+$/i.test(raw)) return null;
        try {
            const request = JSON.parse(decodeURIComponent(raw.replace(/../g, '%$&')));
            return request && request.open === true &&
                typeof request.token === 'string' && /^prompt\.\d+\.\d+\.\d+$/.test(request.token) &&
                typeof request.target_id === 'string' && /^[1-9]\d{0,19}$/.test(request.target_id) &&
                typeof request.name === 'string' && request.name.length > 0 && request.name.length <= 200 &&
                typeof request.question_id === 'string' && /^mod_SpeechBubble_SceneZOIPregnancy_Ask[A-Za-z]+$/.test(request.question_id) &&
                typeof request.language === 'string' && Number.isSafeInteger(request.expires_at) ? request : null;
        } catch (_) { return null; }
    }

    async function inWorld(prompt) {
        const world = await execute('game.get_state');
        return world && world.phase === 'in_game' && world.game_started === true && world.loading === false &&
            String(world.possessed_entity_id) === prompt.target_id;
    }

    function current(request, prompt) {
        return request && request.token === prompt.token && request.target_id === prompt.target_id &&
            request.question_id === prompt.question_id;
    }

    function setDisabled(disabled) { yes.disabled = no.disabled = disabled; }

    function captureInput(capture) {
        document.documentElement.classList.toggle('prompt-active', capture);
        // The idle view still polls, but occupies no usable click target.
        sdk.view.resize(capture ? 1920 : 1, capture ? 1080 : 1);
        if (typeof sdk.view.hover === 'function') sdk.view.hover(capture);
        else if (typeof engine !== 'undefined') {
            engine.call('_uimod_request', JSON.stringify({type: 'view', action: 'hover', over: capture, promiseId: 0}));
        }
        if (capture && typeof engine !== 'undefined') {
            engine.call('_uimod_request', JSON.stringify({type: 'view', action: 'focus', promiseId: 0}));
        }
    }

    async function close(prompt) {
        if (active !== prompt) return;
        if (prompt.ownsPause) {
            await execute('environment.pause', {enable: false});
            prompt.ownsPause = false;
        }
        lastClosed = prompt.token;
        active = null;
        dialog.setAttribute('hidden', '');
        setDisabled(true);
        captureInput(false);
    }

    async function pause(prompt) {
        const time = await execute('environment.get_time');
        if (!time || typeof time.paused !== 'boolean') throw new Error('Time state unavailable');
        if (time.paused) return;
        const result = await execute('environment.pause', {enable: true});
        prompt.ownsPause = !result || result.was_paused !== true;
        const paused = await execute('environment.get_time');
        if (!paused || paused.paused !== true) throw new Error('Simulation pause unavailable');
    }

    async function activate(prompt) {
        if (opening || active || prompt.token === lastClosed || prompt.expires_at <= Math.floor(Date.now() / 1000)) return;
        opening = true;
        try {
            if (!await inWorld(prompt)) return;
            const localized = await execute('l10n.get', {key: prompt.question_id});
            const text = localized && localized[prompt.question_id];
            if (typeof text !== 'string' || !text.trim() || text === prompt.question_id) {
                if (current(await readPrompt(), prompt)) await cfg('uimod.cfg_save', 'reply', prompt.token + '|dismiss');
                lastClosed = prompt.token;
                return;
            }
            if (!current(await readPrompt(), prompt) || !await inWorld(prompt) ||
                prompt.expires_at <= Math.floor(Date.now() / 1000)) return;
            const language = prompt.language.toLowerCase();
            const [to, confirm, decline] = labels[language] || labels[language.split('-')[0]] || labels.en;
            document.documentElement.lang = language;
            recipient.textContent = '(' + to.replace('{name}', () => prompt.name) + ')';
            question.textContent = text;
            yes.textContent = confirm;
            no.textContent = decline;
            active = prompt;
            dialog.removeAttribute('hidden');
            captureInput(true);
            await pause(prompt);
            await cfg('uimod.cfg_save', 'reply', prompt.token + '|shown');
            setDisabled(false);
            no.focus();
        } catch (_) {
            if (active === prompt) await close(prompt);
        }
        finally { opening = false; }
    }

    async function poll() {
        try {
            if (opening || saving) return;
            const prompt = active;
            const request = await readPrompt();
            if (!prompt && request) await activate(request);
            else if (prompt && (!current(request, prompt) || !await inWorld(prompt)) && !saving) await close(prompt);
        } catch (_) { /* A transient CLI failure can be retried on the next poll. */ }
        finally { setTimeout(poll, 250); }
    }

    async function submit(answer) {
        const prompt = active;
        if (!prompt || opening || saving) return;
        saving = true;
        setDisabled(true);
        try {
            const present = current(await readPrompt(), prompt) && await inWorld(prompt);
            if (active !== prompt) return;
            if (!present) return await close(prompt);
            if (prompt.ownsPause) {
                await execute('environment.pause', {enable: false});
                prompt.ownsPause = false;
            }
            await cfg('uimod.cfg_save', 'reply', prompt.token + '|' + answer);
            await close(prompt);
        } catch (_) {
            if (active === prompt) {
                try { await pause(prompt); } catch (_) { /* Continue to permit dismissal. */ }
                setDisabled(false);
            }
        } finally { saving = false; }
    }

    yes.addEventListener('click', () => submit('yes'));
    no.addEventListener('click', () => submit('no'));
    document.addEventListener('keydown', event => {
        if (event.key === 'Escape' && active) {
            event.preventDefault();
            submit('dismiss');
        }
    });
    // Hiding the native view suspends polling. Keep the overlay alive and hide only the dialog.
    captureInput(false);
    poll();
})();
