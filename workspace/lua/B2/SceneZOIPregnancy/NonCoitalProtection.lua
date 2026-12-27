-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")
local Conversation = require("SceneZOIPregnancy.Conversation")
local Autonomy = require("SceneZOIPregnancy.Autonomy")
local Pairs = require("SceneZOIPregnancy.ContactPairs")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")

local NonCoitalProtection = {}
local POLICY = "barrier_protection.external"

local function policyRow(event, actor)
    local policy = (event.participant_policies or {})[POLICY]
    return policy and policy.visible and policy.participants[actor]
end

local function receipt(row, entry, write)
    if not row or not write then return false end
    if write.manual then
        local choice = row.action_scopes and row.action_scopes[entry.target]
        local click = choice and choice.player_change
        return click and click.id == entry.playerId and choice.action == entry.action and choice.mode == "off"
    end
    if not write.id then return false end
    local change
    if write.action then
        local scope = row.scope
        if scope and scope.other_id == entry.target and scope.action == write.action then change = row.change end
    else
        local pair = row.pair_scopes and row.pair_scopes[entry.target]
        if pair and pair.mode == write.mode then change = pair.change end
    end
    return change and change.request_id == write.id and change.addon_id == entry.addonId
end

local function sourceClick(row, entry)
    if entry.playerId then return false end
    local change = row and row.player_change
    return change and row.policy_revision == entry.sourceRevision and row.auto == false and row.on == false
        and change.toggle == "enabled" and change.mode == "off" and change.participant_id == entry.chooser
end

local function context(event, entry)
    local before = {}
    for _, person in ipairs(event.participants or {}) do before[person.id] = person.autonomy_at_entry end
    local progress = Client.task(event, entry.actor, "excitement")
    local percent = progress and tonumber(progress.percent) or 0
    return {session_id=entry.session, instance_id=entry.host, scene_id=event.node_id, node_id=event.node_id,
        revision=event.revision, stage=event.plan and event.plan.stage, origin=SceneTrust.origin(event),
        focused=event.focused == true, actor_id=entry.actor, target_id=entry.target, before_lease=before,
        beat=percent >= 75 and "late" or percent >= 45 and "middle" or "opening", protection="on",
        active_seconds=tonumber((event.result_facts or {}).playing_seconds) or 0, conception_capable=true,
        task_holds=Pairs.speechTasks(event)}
end

function NonCoitalProtection.new(options)
    local sessions = {}
    local self = {}

    local function isCurrent(entry)
        local session = sessions[entry.session]
        return session and session.entries[entry.key] == entry
    end

    local function release(entry)
        if entry.release then entry.release(); entry.release = nil end
    end

    local function cancelReview(entry)
        local review = entry.review
        entry.review = nil
        if review and review.close then review.close() end
        release(entry)
    end

    local function hold(session, entry)
        if session.holds[entry.actor] and not session.holds[entry.actor].clearing then return true end
        local hold = {}
        session.holds[entry.actor] = hold
        if not options.request("set_task_controls", {session_id=entry.session, participant_id=entry.actor,
            task_id="excitement", rate_multiplier=0, completion_hold=true}, function(reply)
            if reply.ok == false and session.holds[entry.actor] == hold then
                session.holds[entry.actor] = nil
                if isCurrent(entry) then entry.retry = true end
            end
        end) then session.holds[entry.actor] = nil end
        return session.holds[entry.actor] == hold
    end

    local function clearHolds(id, session, event)
        for actor, hold in pairs(session.holds) do
            local reviewing
            for _, entry in pairs(session.entries) do
                if entry.actor == actor and (entry.review or entry.resolving) then reviewing = true; break end
            end
            if not hold.clearing and not reviewing and Client.task(event, actor, "excitement") then
                hold.clearing = true
                if not options.request("set_task_controls", {session_id=id, participant_id=actor,
                    task_id="excitement", rate_multiplier=1, completion_hold=false}, function(reply)
                    if reply.ok then
                        if session.holds[actor] == hold then session.holds[actor] = nil end
                    else hold.clearing = false end
                end) then hold.clearing = false end
            end
        end
    end

    local function writePolicy(entry, event, row, mode, action, final)
        if entry.write or entry.retry then return end
        local write = {mode=mode, action=action, final=final, revision=event.revision, sent=os.clock()}
        entry.write = write
        local id = options.request("set_participant_policy", {
            session_id=entry.session, policy_id=POLICY, participant_id=entry.actor, mode=mode,
            expected_revision=event.revision, expected_policy_revision=row.policy_revision,
            expected_auto=row.auto, expected_on=row.on,
            scope={other_id=entry.target, action=action},
        }, function(reply)
            if reply.ok == false and isCurrent(entry) and entry.write == write then
                entry.write, entry.retry = nil, true
                options.report("transition_protection_policy_retry", {session_id=entry.session, code=reply.code})
            end
        end)
        if type(id) == "string" then write.id = id
        else entry.write, entry.retry = nil, true end
    end

    local function resolve(entry, review, mode, doneRelease)
        if not isCurrent(entry) or entry.review ~= review then
            if doneRelease then doneRelease() end
            return
        end
        entry.review = nil
        if review.close then review.close() end
        entry.release = doneRelease
        entry.resolving = mode
        entry.result = review.result
        -- Obtain the committed state again. The player can have changed the
        -- switch, or navigated, while the last line was displayed.
        self:poll(entry.session)
    end

    local function beginReview(session, entry, event)
        if entry.retry or entry.review or event.game_scale == 0 then return end
        local ctx = context(event, entry)
        local other = entry.chooser == entry.actor and entry.target or entry.actor
        local profiles = {[entry.chooser]=options.profile(entry.chooser, other, event),
            [other]=options.profile(other, entry.chooser, event)}
        local result = Conversation.reactToRemoval(ctx, entry.chooser, profiles[entry.chooser], profiles[other])
        if result.status == "unavailable" then return end
        result.after_oral_removal = true
        result.decision_origin, result.answer_origin = "player", "reaction"
        local review = {ctx=ctx, result=result}
        entry.review = review
        if Client.task(event, entry.actor, "excitement") and not hold(session, entry) then
            entry.review = nil
            entry.retry = true
            return
        end
        local function speak()
            local function finished(completed, doneRelease)
                if not completed then
                    if isCurrent(entry) and entry.review == review then
                        cancelReview(entry)
                        entry.retry = true
                    end
                    if doneRelease then doneRelease() end
                    return
                end
                resolve(entry, review, result.status == "yes" and "off" or "on", doneRelease)
            end
            if options.converse(ctx, result, profiles, finished) == false and entry.review == review then finished(false) end
        end
        local controlled = options.controlled()
        if controlled == other and not Autonomy.canDecide({controlled_id=controlled,
            participants={[other]=options.authority(other, ctx.before_lease[other])}}, other) then
            if not ctx.focused then cancelReview(entry); return end
            result.status = "player_reply_required"
            local close = options.prompt(ctx, result, profiles, function(answer)
                if not isCurrent(entry) or entry.review ~= review then return end
                if type(answer) ~= "boolean" then return resolve(entry, review, "on") end
                result.status = answer and "yes" or "no"
                result.player_answer, result.answer_origin, result.hesitant = true, "player", false
                speak()
            end)
            if type(close) == "function" and entry.review == review then review.close = close
            elseif entry.review == review then cancelReview(entry); entry.retry = true end
        else
            speak()
        end
    end

    function self:changed(event, host, actor, row, contact)
        local id = event.session_id or event.id
        local session = sessions[id]
        local change = row.player_change
        if not change then return end
        local scope = change.scope
        if session then
            for key, entry in pairs(session.entries) do
                if entry.actor == actor and (not scope or scope.other_id == entry.target) then
                    cancelReview(entry)
                    session.entries[key] = nil
                end
            end
        end
        local leadIn = scope and scope.lead_in == true and event.content_rating == "EXPLICIT"
            and event.node_kind == "loop"
        if not options.supports() or (contact == nil and not leadIn) or change.toggle ~= "enabled" or change.mode ~= "off"
            or row.on ~= false or row.auto ~= false or change.previous_on ~= true then return end
        local target, action
        if leadIn and options.adults(actor, scope.other_id) then
            target = scope.other_id
        elseif contact and options.adults(actor, contact.target) then
            target, action = contact.target, contact.action
        end
        if scope and (scope.other_id ~= target or (not leadIn and type(scope.action) ~= "string")
            or type(change.id) ~= "number") then return end
        if options.register then options.register() end
        session = session or {host=host, entries={}, holds={}}
        sessions[id] = session
        local key = target and Pairs.key(actor, target) or actor
        session.entries[key] = {key=key, actor=actor, target=target, action=scope and scope.action or action,
            chooser=change.participant_id, session=id, host=host, sourceRevision=row.policy_revision, addonId=options.addonId,
            playerId=scope and change.id, scope=scope and {manual=true, action=scope.action}}
    end

    local function refresh(entry, session, event, row, contacts, nonCoital)
        if entry.write and receipt(row, entry, entry.write) then
            entry.scope, entry.write = entry.write, nil
            if entry.scope.final then
                entry.settled = true
                entry.resolving = nil
                release(entry)
                if entry.result then
                    options.report("transition_protection_decision", {session_id=entry.session, wearer_id=entry.actor,
                        partner_id=entry.target, outcome=entry.scope.mode, decision_maker_id=entry.chooser,
                        answer_origin=entry.result.answer_origin})
                    if entry.scope.mode == "off" and options.committed then
                        options.committed(context(event, entry), entry.result)
                    end
                end
            end
        end
        if not row then return end
        if entry.write and (event.revision ~= entry.write.revision or os.clock() - entry.write.sent >= 6) then
            entry.write = nil
        end
        local scoped = receipt(row, entry, entry.scope)
        if not scoped and not sourceClick(row, entry) then
            -- Appearance may still be preparing a delegated write. A raw
            -- player receipt, however, immediately supersedes our decision.
            if not entry.write or row.player_change then
                cancelReview(entry)
                session.entries[entry.key] = nil
            end
            return
        end
        if entry.settled then return end
        local coitalTarget = contacts[entry.actor]
        if not entry.target then
            -- An ambiguous wearer click cannot be treated as a decision with
            -- any partner. Keep the current scene's click and restore on entry.
            if coitalTarget then
                entry.target = coitalTarget
                entry.resolving = "on"
            else return end
        end
        local coital = coitalTarget == entry.target
        if not coital and entry.review then cancelReview(entry) end
        -- An earlier oral/anal click cannot override a separate vaginal
        -- recommendation, grant authority for a finish or hold tasks forever.
        local prediction = Pairs.vaginalAuto(row, entry.target)
        local policy = event.participant_policies[POLICY]
        local known = (coital or not scoped) and options.pregnancyKnown(entry.target)
        if coital and (Pairs.infertile(row, entry.target)
            or policy.auto_rules and known
            or row.auto and not row.on and prediction and prediction.on == false) then
            local speaking = entry.review and not entry.review.close
            cancelReview(entry)
            session.entries[entry.key] = nil
            if speaking and options.cancelSpeech then options.cancelSpeech(entry.session, entry.actor) end
            return
        end
        if entry.resolving then
            writePolicy(entry, event, row, entry.resolving, nil, true)
        elseif not scoped then
            local carry = not policy.auto_rules and known
            writePolicy(entry, event, row, "off", not carry and entry.action or nil, carry)
        elseif coital then
            if entry.chooser ~= entry.actor and entry.chooser ~= entry.target then
                writePolicy(entry, event, row, "on", nil, true)
            elseif known then writePolicy(entry, event, row, "off", nil, true)
            elseif row.on == true then beginReview(session, entry, event) end
        elseif not entry.playerId and nonCoital and nonCoital.target == entry.target and nonCoital.action ~= entry.scope.action then
            writePolicy(entry, event, row, "off", nonCoital.action)
        end
    end

    function self:onEvent(event, host)
        local id = event.session_id or event.id
        local session = sessions[id]
        if not session or session.host ~= host then return end
        if event.name == "session_ending" or event.name == "session_ended" then
            for _, entry in pairs(session.entries) do cancelReview(entry) end
            sessions[id] = nil
            return
        end
        if event.name == "node_leaving" or event.name == "node_preparing" or event.name == "plan_stage_changed" then
            for _, entry in pairs(session.entries) do cancelReview(entry) end
            return
        end
        if event.phase ~= "playing" then return end
        local eligible = event.node_kind == "loop" and event.content_rating == "EXPLICIT"
        local contacts = eligible and Pairs.contacts(event) or {}
        local nonCoital = eligible and Pairs.nonCoitalBarrierContacts(event) or {}
        for _, entry in pairs(session.entries) do
            local review = entry.review
            if review and (event.node_id ~= review.ctx.node_id or event.revision ~= review.ctx.revision
                or event.focused ~= review.ctx.focused) then cancelReview(entry) end
            refresh(entry, session, event, policyRow(event, entry.actor), contacts, nonCoital[entry.actor])
        end
        clearHolds(id, session, event)
        if not next(session.entries) and not next(session.holds) then sessions[id] = nil end
    end

    function self:poll(id)
        local session = sessions[id]
        if not session or session.poll then return end
        session.poll = true
        if not options.request("get_session", {session_id=id}, function(reply)
            session.poll = nil
            local snapshot = reply.ok and reply.instance_id == session.host and reply.result and reply.result.session
            if sessions[id] == session and snapshot then self:onEvent(snapshot, session.host) end
        end) then session.poll = nil end
    end

    function self:tick(now)
        for id, session in pairs(sessions) do
            if session.tick ~= now then
                session.tick = now
                local pending = next(session.holds) ~= nil
                for _, entry in pairs(session.entries) do
                    entry.retry = nil
                    pending = pending or not entry.settled
                end
                if pending then self:poll(id) end
            end
        end
    end

    function self:blocked(event, host, actor, target)
        local session = sessions[event.session_id]
        if not session or session.host ~= host then return false end
        local row = policyRow(event, actor)
        for _, entry in pairs(session.entries) do
            if entry.actor == actor and (sourceClick(row, entry) or entry.target == target and not entry.settled
                and (receipt(row, entry, entry.scope) or receipt(row, entry, entry.write))) then return true end
        end
        return false
    end

    function self:conceptionApproved(event, host, actor, target)
        local session = sessions[event.session_id]
        local entry = session and session.host == host and session.entries[Pairs.key(actor, target)]
        local row = entry and policyRow(event, actor)
        return row and entry.target == target and entry.settled and entry.result and entry.scope.mode == "off"
            and row.on == false and row.active_pair_scopes and row.active_pair_scopes[target] == true
            and receipt(row, entry, entry.scope) or false
    end

    function self:reset()
        for _, session in pairs(sessions) do
            for _, entry in pairs(session.entries) do cancelReview(entry) end
        end
        sessions = {}
    end

    return self
end

return NonCoitalProtection
