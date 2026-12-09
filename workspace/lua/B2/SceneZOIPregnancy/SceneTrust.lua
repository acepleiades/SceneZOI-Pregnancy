-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")
local SceneTrust = {}

local REVIEWED = {
    ["hzoi.standing_rear"] = {owner = "hzoi", fingerprint = "fnv1a64:f4c5b6159b98f2e0"},
}

function SceneTrust.reviewedScene(event)
    local expected, actual = REVIEWED[event.node_id], event.scene_identity
    return expected ~= nil and type(actual) == "table" and expected.owner == actual.owner
        and expected.fingerprint == actual.fingerprint
end

function SceneTrust.internalFinish(event, actor, target)
    if REVIEWED[event.node_id] then return SceneTrust.reviewedScene(event) end
    if not actor or not target or not event.scene_identity or type(event.scene_identity.owner) ~= "string"
        or event.scene_identity.owner == "" then return false end
    local found = false
    for _, action in ipairs(Client.actions(event, actor)) do
        if action.actor == actor and action.type == "vaginal_sex" then
            local data = (action.addon_data or {})["scenezoi.pregnancy"]
            if action.target ~= target or type(data) ~= "table" or data.version ~= 1
                or data.finish ~= "internal" then return false end
            found = true
        elseif action.actor == actor and action.type == "anal_sex" then return false end
    end
    return found
end

function SceneTrust.finish(event, actor, target)
    if event.task.completion_event ~= "orgasm" then return "unreviewed_finish" end
    if SceneTrust.internalFinish(event, actor, target) then return "reviewed" end
    return REVIEWED[event.node_id] and "unverified_scene" or "unreviewed_finish"
end

function SceneTrust.origin(event)
    local origin = event.start_origin
    if type(origin) ~= "table" then return "unknown" end
    local hasInitiator = type(origin.initiator_id) == "string" and origin.initiator_id:match("^[1-9]%d*$")
    if origin.source == "manual_picker" and origin.operation == "start" and origin.background == false
        and origin.planned == false and event.addon_id == nil and hasInitiator then
        return "manual_picker"
    end
    if origin.source == "addon" and type(event.addon_id) == "string" then
        if event.addon_id == "hzoi.gameplay" and origin.operation == "start_autonomous_scene"
            and origin.background == true and origin.planned == true and hasInitiator then
            local context = type(event.addon_context) == "table" and event.addon_context["hzoi.gameplay"]
            if type(context) == "table" and context.version == 1 and context.initiator_id == origin.initiator_id then
                if context.invitation_origin == "player" then return "hzoi_player" end
                if context.invitation_origin == "npc" then return "hzoi_npc" end
            end
        end
        return "addon"
    end
    return "unknown"
end

function SceneTrust.playerOrigin(origin)
    return origin == "manual_picker" or origin == "hzoi_player"
end

function SceneTrust.protectionWalkout(event, addonId)
    local facts = event.result_facts
    local stop = facts and facts.stop_origin
    return stop and facts.stop_reason == "addon_requested"
        and stop.addon_id == (addonId or "scenezoi.pregnancy") and stop.reason == "protection_disagreement"
end

return SceneTrust
