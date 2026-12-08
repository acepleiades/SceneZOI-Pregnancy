-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")
local Conversation = require("SceneZOIPregnancy.Conversation")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")

local ManualProtection = {}
local POLICY = "barrier_protection.external"

local function pair(snapshot)
    if type(snapshot.participants) ~= "table" or #snapshot.participants ~= 2 then return end
    local actor, target
    for _, action in ipairs(Client.actions(snapshot)) do
        if action.type == "vaginal_sex" and action.actor and action.target and action.actor ~= action.target then
            if actor and (actor ~= action.actor or target ~= action.target) then return end
            actor, target = action.actor, action.target
        end
    end
    return actor, target
end

function ManualProtection.new(options)
    local seen = {}
    local manual = {}

    function manual:reset()
        seen = {}
    end

    function manual:onEvent(event, host)
        local session = event.session_id or event.id
        if not session or not host then return end
        if event.name == "session_ended" then
            seen[session] = nil
            return
        end
        if (event.name ~= "addon_control_changed" and event.name ~= "appearance_changed")
            or event.phase ~= "playing" or event.node_kind ~= "loop" or event.content_rating ~= "EXPLICIT" then return end
        local origin = SceneTrust.origin(event)
        if not SceneTrust.playerOrigin(origin) and origin ~= "hzoi_npc" then return end
        local actor, target = pair(event)
        local policy = (event.participant_policies or {})[POLICY]
        local row = actor and policy and policy.visible and policy.participants[actor]
        local change = row and row.player_change
        if not change or row.auto ~= false or change.toggle ~= "enabled"
            or type(row.policy_revision) ~= "number" or (seen[session] or 0) >= row.policy_revision
            or (change.participant_id ~= actor and change.participant_id ~= target) then return end
        seen[session] = row.policy_revision
        if not options.adults(actor, target) then return end

        local chooser = change.participant_id
        local other = chooser == actor and target or actor
        local progress = Client.task(event, actor, "excitement")
        local percent = progress and tonumber(progress.percent) or 0
        local beforeLease = {}
        for _, participant in ipairs(event.participants) do
            beforeLease[participant.id] = participant.autonomy_at_entry
        end
        local context = {session_id=session, instance_id=host, scene_id=event.node_id, node_id=event.node_id,
            actor_id=actor, target_id=target, revision=event.revision, origin=origin,
            stage=event.plan and event.plan.stage, focused=event.focused == true, protection="on",
            before_lease=beforeLease, policy_revision=row.policy_revision,
            active_seconds=tonumber((event.result_facts or {}).playing_seconds) or 0,
            beat=percent >= 75 and "late" or percent >= 45 and "middle" or "opening", conception_capable=true}
        if change.mode == "on" and row.on == true and change.previous_on == false then
            options.restored(context, chooser)
            return
        end
        if change.mode ~= "off" or row.on ~= false or change.previous_on ~= true then return end
        local profiles = {[chooser]=options.profile(chooser, other, event), [other]=options.profile(other, chooser, event)}
        local result = Conversation.reactToRemoval(context, chooser, profiles[chooser], profiles[other])
        if result.status == "unavailable" then return end
        result.decision_origin, result.answer_origin = "player", "reaction"
        options.removed(context, result, profiles)
    end

    return manual
end

return ManualProtection
