-- SPDX-License-Identifier: GPL-3.0-only
local SceneTrust = {}

local REVIEWED = {
    ["hzoi.standing_rear"] = {owner = "hzoi", fingerprint = "fnv1a64:f4c5b6159b98f2e0"},
}

function SceneTrust.finish(event)
    local expected = REVIEWED[event.node_id]
    if not expected or event.task.completion_event ~= "orgasm" then return "unreviewed_finish" end
    local actual = event.scene_identity
    if type(actual) ~= "table" or expected.owner ~= actual.owner or expected.fingerprint ~= actual.fingerprint then
        return "unverified_scene"
    end
    return "reviewed"
end

function SceneTrust.origin(event)
    local origin = event.start_origin
    if type(origin) ~= "table" then return "unknown" end
    if origin.source == "manual_picker" and origin.operation == "start" and origin.background == false
        and origin.planned == false and event.addon_id == nil
        and type(origin.initiator_id) == "string" and origin.initiator_id:match("^[1-9]%d*$") then
        return "manual_picker"
    end
    if origin.source == "addon" and type(event.addon_id) == "string" then return "addon" end
    return "unknown"
end

return SceneTrust
