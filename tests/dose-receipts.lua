-- SPDX-License-Identifier: GPL-3.0-only
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local Receipts = require("SceneZOIPregnancy.DoseReceipts")

local function exposure(overrides)
    local row = {instance_id = "Host.1", session_id = "session.1", actor_id = "101", target_id = "202",
        completion_index = 2, event_index = 6, exposed_at = "638400000000000001", draw = 0.05,
        native_origin = "autonomy", automated = "actor"}
    for field, value in pairs(overrides or {}) do row[field] = value end
    return row
end

local stored, writes = {}, 0
local zoi = {}
function zoi:HasTag(tag)
    return stored[tag:lower()] == true
end
function zoi:AddTag(tag, duration)
    assert(tag:match("^SceneZOIPregnancy_Dose_[0-9a-f]+$") and duration == 10080)
    stored[tag:lower()] = true
    writes = writes + 1
end
Profiles.findAdult = function(id) if id == "202" or id == "203" then return zoi end end

local row = exposure()
assert(Receipts.has(row) == false)
assert(Receipts.stamp(row) == true and writes == 1)
assert(Receipts.stamp(row) == true and writes == 1)
assert(Receipts.has(exposure()) == true)
assert(Receipts.has(exposure({instance_id = "host.1"})) == false)
assert(Receipts.has(exposure({session_id = "session.2"})) == false)
assert(Receipts.has(exposure({actor_id = "102"})) == false)
assert(Receipts.has(exposure({target_id = "203"})) == false)
assert(Receipts.has(exposure({completion_index = 3})) == false)
assert(Receipts.has(exposure({event_index = 7})) == false)
assert(Receipts.has(exposure({exposed_at = "638400000000000002"})) == false)
assert(Receipts.has(exposure({draw = 0.05 + 2 ^ -57})) == false)
local player = exposure({native_origin = "player"})
player.automated = nil
assert(Receipts.has(player) == false)
assert(Receipts.has(exposure({automated = "target"})) == false)
assert(Receipts.has(exposure({target_id = "300"})) == nil)
assert(Receipts.stamp(exposure({draw = 0 / 0})) == nil)

function zoi:AddTag() end
assert(Receipts.stamp(exposure({completion_index = 4})) == false)
function zoi:HasTag() error("unavailable") end
assert(Receipts.has(row) == nil)
assert(Receipts.stamp(row) == nil)
