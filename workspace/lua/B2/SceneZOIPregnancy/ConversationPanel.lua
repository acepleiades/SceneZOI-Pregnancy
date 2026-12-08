-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")
local Conversation = require("SceneZOIPregnancy.Conversation")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")

local ConversationPanel = {}
local ACTION = "protection.conversation"
local CONFIRM = "protection.confirm"
local REASSURE = "protection.reassure"
local POLICY = "barrier_protection.external"
local BEAT_INDEX = {opening = 1, middle = 2, late = 3}
local MANUAL = "They agreed. Use the barrier toggle if you choose."
local LABELS = {
    yes = MANUAL,
    no = "They want to keep protection on.",
    hesitate = "They’re unsure. Give them a moment.",
}
local CONCERNS = {avoiding = true, worried = true, unfamiliar = true, risk_averse = true, perfectionist = true}

local function policyOf(snapshot)
    return (snapshot.participant_policies or {})[POLICY]
end

local function wearer(policy, actor)
    return policy and policy.participants and policy.participants[actor]
end

local function candidate(snapshot, host, player, addonId)
    if snapshot.phase ~= "playing" or snapshot.node_kind ~= "loop" or snapshot.focused == false
        or snapshot.content_rating ~= "EXPLICIT" or type(snapshot.node_id) ~= "string" then return end
    local origin = SceneTrust.origin(snapshot)
    if not SceneTrust.playerOrigin(origin) and origin ~= "hzoi_npc" then return end
    if type(snapshot.participants) ~= "table" or #snapshot.participants ~= 2 then return end
    local actor, target
    for _, action in ipairs(Client.actions(snapshot)) do
        if action.type == "vaginal_sex" and action.actor and action.target and action.actor ~= action.target then
            if actor and (actor ~= action.actor or target ~= action.target) then return end
            actor, target = action.actor, action.target
        end
    end
    if not actor or (player ~= actor and player ~= target) then return end
    local policy = policyOf(snapshot)
    local row = wearer(policy, actor)
    if not row or row.on ~= true then return end
    local delegated = false
    for _, id in ipairs(policy.delegates or {}) do
        if id == addonId then delegated = true end
    end
    local task = Client.task(snapshot, actor, "excitement")
    local progress = task and tonumber(task.percent) or 0
    local facts = snapshot.result_facts or {}
    local session = snapshot.session_id or snapshot.id
    if type(session) ~= "string" or session == "" then return end
    return {
        instance_id = host, session_id = session,
        actor_id = actor, target_id = target, scene_id = snapshot.node_id, revision = snapshot.revision,
        origin = origin, protection = "on", auto = row.auto, policy_revision = row.policy_revision, delegated = delegated,
        beat = progress >= 75 and "late" or progress >= 45 and "middle" or "opening",
        active_seconds = tonumber(facts.playing_seconds) or 0,
    }
end

function ConversationPanel.new(options)
    local model, panel = Conversation.new(), {}
    local current, hostId, registered, registering, lastPoll, listing
    local closed = {}

    local function canRemove(row)
        return row.context.delegated and options.canDelegate and options.canDelegate()
            and type(row.context.policy_revision) == "number" and type(row.context.auto) == "boolean"
            and model:allowsRemoval(row.result, row.context)
    end

    local function clear(reason)
        if not current then return end
        model:cancel(reason)
        if current.result then closed[current.context.session_id] = true end
        if current.present then
            options.request("clear_panel_action", {session_id = current.context.session_id, action_id = current.action})
        end
        current = nil
    end

    local function publish()
        local row = current
        if not row then return end
        if not registered then
            if not registering then
                local host = hostId
                registering = true
                if not options.request("register_integration", {capabilities = {"panel", "attachments"}}, function(reply)
                    if hostId ~= host then return end
                    registering = false
                    registered = reply.ok == true
                    if registered then publish() end
                end) then registering = false end
            end
            return
        end
        local result = row.result
        local followUp = result and result.status == "hesitate" and result.attempt < 3
            and BEAT_INDEX[row.context.beat] > BEAT_INDEX[row.beat]
            and row.context.active_seconds - row.askedAt >= 4
        local label = not result and "Ask to remove protection" or (followUp and "Ask again" or LABELS[result.status])
        local enabled = not result or followUp == true
        local action = ACTION
        if row.change then
            action, label, enabled = CONFIRM, row.change.label, false
        elseif result and result.status == "yes" and canRemove(row) then
            action, label, enabled = CONFIRM, "They agreed. Remove protection", true
        elseif options.reassured and result and result.status == "no" and CONCERNS[result.reason] then
            action, label, enabled = REASSURE, row.reassurance or "They said no. Reassure them", row.reassurance == nil
        end
        local key = label .. ":" .. tostring(enabled)
        if row.present == key and row.action == action then return end
        if row.action and row.action ~= action then
            options.request("clear_panel_action", {session_id = row.context.session_id, action_id = row.action})
        end
        row.present, row.action = key, action
        options.request("set_panel_action", {
            session_id = row.context.session_id, action_id = action, label = label,
            enabled = enabled, content_rating = "EXPLICIT",
        }, function(reply)
            if current == row and row.present == key and row.action == action and not reply.ok then
                row.present = nil
                if reply.code == "integration_not_registered" then registered = false end
            end
        end)
    end

    local function settle(row, status, label, code)
        row.change.label = label
        row.change.done = true
        local context = row.context
        options.report("protection_change", {
            status = status, code = code, session_id = context.session_id, scene_id = context.scene_id,
            decision_origin = "player", encounter_origin = context.origin,
            decision_maker_id = row.player, wearer_id = context.actor_id, request_id = row.change.id,
        })
        if status == "committed" and options.confirmed then options.confirmed(context, row.result) end
        publish()
    end

    local function observeChange(snapshot, host, player)
        local row = current
        local context, change = row.context, row.change
        if host ~= context.instance_id or player ~= row.player or snapshot.node_id ~= context.scene_id
            or snapshot.focused == false then
            clear("decision_invalidated")
            return
        end
        if snapshot.phase ~= "playing" then return end
        local live = wearer(policyOf(snapshot), context.actor_id)
        if not live then
            clear("decision_invalidated")
            return
        end
        if live.policy_revision == context.policy_revision then return end
        local source = live.change
        if live.on == false and change.id
            and source and source.addon_id == options.addonId and source.request_id == change.id then
            if not change.done then settle(row, "committed", "Protection removed") end
        else
            clear("decision_invalidated")
        end
    end

    local function remove(row)
        local context = row.context
        local change = {label = "Removing protection…"}
        row.change = change
        local sent = options.request("set_participant_policy", {
            session_id = context.session_id, policy_id = POLICY, participant_id = context.actor_id, mode = "off",
            expected_revision = context.revision, expected_policy_revision = context.policy_revision,
            expected_on = true, expected_auto = context.auto,
        }, function(reply)
            if current ~= row or change.done then return end
            change.id = reply.request_id or change.id
            if not reply.ok then settle(row, "rejected", MANUAL, reply.code) end
        end)
        if type(sent) == "string" then change.id = sent end
        if not sent then settle(row, "rejected", MANUAL, "disconnected") end
        publish()
    end

    local function refresh(snapshot, host)
        local player = options.controlled()
        if current and current.change and current.context.session_id == (snapshot.session_id or snapshot.id) then
            observeChange(snapshot, host, player)
            return
        end
        local context = candidate(snapshot, host, player, options.addonId)
        if not context or not options.adults(context.actor_id, context.target_id) then
            if current and current.context.session_id == (snapshot.session_id or snapshot.id) then clear("scene_invalidated") end
            return
        end
        if closed[context.session_id] then return end
        local previous = current and current.context
        if previous and previous.session_id == context.session_id and previous.scene_id == context.scene_id then
            if previous.revision ~= context.revision or previous.auto ~= context.auto or current.player ~= player
                or previous.policy_revision ~= context.policy_revision or previous.origin ~= context.origin
                or previous.delegated ~= context.delegated
                or previous.actor_id ~= context.actor_id or previous.target_id ~= context.target_id then
                clear("decision_invalidated")
                return
            end
            current.context = context
        else
            clear("scene_changed")
            current = {context = context, player = player}
        end
        publish()
    end

    function panel:onEvent(event, host)
        hostId = host
        local kind = event.name
        if kind == "panel_action_clicked" then
            if not current or event.session_id ~= current.context.session_id
                or not event.panel_action or event.panel_action.action_id ~= current.action then return end
            local action = event.panel_action.action_id
            refresh(event, host)
            if not current or current.change or action ~= current.action then return end
            if action == CONFIRM then
                if canRemove(current) then remove(current) end
                return
            end
            local context, player = current.context, current.player
            local other = context.actor_id == player and context.target_id or context.actor_id
            if action == REASSURE then
                if current.reassurance then return end
                local profile = options.profile(other, player, event)
                local accepted = profile and profile.available == true
                    and ((profile.closeness or 0) >= 1 or profile.touched == true)
                current.reassurance = accepted and "They appreciated the reassurance." or "You agreed to keep protection on."
                options.reassured(context, current.result, accepted == true)
                publish()
                return
            end
            local asker, responder = options.profile(player, other, event), options.profile(other, player, event)
            local result = model:ask(context, player, asker, responder)
            if LABELS[result.status] then
                current.result, current.beat, current.askedAt = result, context.beat, context.active_seconds
                result.decision_origin, result.encounter_origin = "player", context.origin
                options.report("protection_conversation", result)
                if options.exchanged then options.exchanged(context, result, asker, responder) end
                publish()
            end
        elseif kind == "node_leaving" or kind == "session_ending" or kind == "session_ended" then
            if current and current.context.session_id == event.session_id then clear("scene_left") end
            if kind == "session_ended" and event.session_id then closed[event.session_id] = nil end
        else
            refresh(event, host)
        end
    end

    function panel:tick(now)
        if not current or listing or now == lastPoll then return end
        lastPoll, listing = now, true
        local host, row = hostId, current
        if not options.request("get_session", {session_id = row.context.session_id}, function(reply)
            if host ~= hostId then return end
            listing = false
            if current ~= row then return end
            if not reply.ok or not reply.result or type(reply.result.session) ~= "table"
                or not reply.result.session.id then clear("scene_unavailable")
            else refresh(reply.result.session, host) end
        end) then listing = false end
    end

    function panel:reset()
        hostId, current, registered, registering, lastPoll, listing = nil, nil, false, false, nil, false
        closed = {}
        model:reset()
    end

    function panel:yieldToAutonomy(session)
        if current and current.context.session_id == session then clear("autonomous_exchange") end
        closed[session] = true
    end

    return panel
end

return ConversationPanel
