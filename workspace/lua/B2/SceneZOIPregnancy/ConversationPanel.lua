-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")
local Conversation = require("SceneZOIPregnancy.Conversation")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")

local ConversationPanel = {}
local ACTION = "protection.conversation"
local POLICY = "barrier_protection.external"
local BEAT_INDEX = {opening = 1, middle = 2, late = 3}
local LABELS = {
    yes = "They agreed. Use the barrier toggle if you choose.",
    no = "They want to keep protection on.",
    hesitate = "They’re unsure. Give them a moment.",
}

local function candidate(snapshot, host, player)
    if snapshot.phase ~= "playing" or snapshot.node_kind ~= "loop" or snapshot.focused == false
        or snapshot.content_rating ~= "EXPLICIT" or type(snapshot.node_id) ~= "string" then return end
    if SceneTrust.origin(snapshot) ~= "manual_picker" then return end
    if type(snapshot.participants) ~= "table" or #snapshot.participants ~= 2 then return end
    local actor, target
    for _, action in ipairs(Client.actions(snapshot)) do
        if action.type == "vaginal_sex" and action.actor and action.target and action.actor ~= action.target then
            if actor and (actor ~= action.actor or target ~= action.target) then return end
            actor, target = action.actor, action.target
        end
    end
    if not actor or (player ~= actor and player ~= target) then return end
    local policy = (snapshot.participant_policies or {})[POLICY]
    local row = policy and policy.participants and policy.participants[actor]
    if not row or row.on ~= true then return end
    local task = Client.task(snapshot, actor, "excitement")
    local progress = task and tonumber(task.percent) or 0
    local facts = snapshot.result_facts or {}
    local session = snapshot.session_id or snapshot.id
    if type(session) ~= "string" or session == "" then return end
    return {
        instance_id = host, session_id = session,
        actor_id = actor, target_id = target, scene_id = snapshot.node_id, revision = snapshot.revision,
        protection = "on", auto = row.auto,
        beat = progress >= 75 and "late" or progress >= 45 and "middle" or "opening",
        active_seconds = tonumber(facts.playing_seconds) or 0,
    }
end

function ConversationPanel.new(options)
    local model, panel = Conversation.new(), {}
    local current, hostId, registered, registering, lastPoll, listing
    local closed = {}

    local function clear(reason)
        if not current then return end
        model:cancel(reason)
        if current.result then closed[current.context.session_id] = true end
        if current.present then
            options.request("clear_panel_action", {session_id = current.context.session_id, action_id = ACTION})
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
                if not options.request("register_integration", {capabilities = {"panel"}}, function(reply)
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
        local key = label .. ":" .. tostring(enabled)
        if row.present == key then return end
        row.present = key
        options.request("set_panel_action", {
            session_id = row.context.session_id, action_id = ACTION, label = label,
            enabled = enabled, content_rating = "EXPLICIT",
        }, function(reply)
            if current == row and not reply.ok then
                row.present = nil
                if reply.code == "integration_not_registered" then registered = false end
            end
        end)
    end

    local function refresh(snapshot, host)
        local player = options.controlled()
        local context = candidate(snapshot, host, player)
        if not context or not options.adults(context.actor_id, context.target_id) then
            if current and current.context.session_id == (snapshot.session_id or snapshot.id) then clear("scene_invalidated") end
            return
        end
        if closed[context.session_id] then return end
        local previous = current and current.context
        if previous and previous.session_id == context.session_id and previous.scene_id == context.scene_id then
            if previous.revision ~= context.revision or previous.auto ~= context.auto or current.player ~= player then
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
                or not event.panel_action or event.panel_action.action_id ~= ACTION then return end
            refresh(event, host)
            if not current then return end
            local context, player = current.context, current.player
            local other = context.actor_id == player and context.target_id or context.actor_id
            local result = model:ask(context, player, options.profile(player, other, event), options.profile(other, player, event))
            if LABELS[result.status] then
                current.result, current.beat, current.askedAt = result, context.beat, context.active_seconds
                options.report("protection_conversation", result)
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
        local host = hostId
        if not options.request("get_session", {session_id = current.context.session_id}, function(reply)
            if host ~= hostId then return end
            listing = false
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

    return panel
end

return ConversationPanel
