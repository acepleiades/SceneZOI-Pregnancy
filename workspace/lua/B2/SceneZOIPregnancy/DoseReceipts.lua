-- SPDX-License-Identifier: GPL-3.0-only
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")

local DoseReceipts = {}

local PREFIX = "SceneZOIPregnancy_Dose_"
local LIFETIME_MINUTES = 7 * 24 * 60

local function receiptTag(row)
    local draw = row.draw
    if type(draw) ~= "number" or not (draw >= 0 and draw < 1) then return end

    -- FName is case-insensitive. Encode the original bytes, including the exact
    -- binary draw, so a receipt can only apply to the same saved exposure.
    local key = string.pack(">s1s1s1s1I4I4s1ds1s1",
        row.instance_id, row.session_id, row.actor_id, row.target_id,
        row.completion_index, row.event_index, row.exposed_at, draw + 0.0,
        row.native_origin, row.automated or "")
    if #key > 256 then return end
    return PREFIX .. key:gsub(".", function(byte) return ("%02x"):format(byte:byte()) end)
end

local function checkReceipt(row, create)
    local tag = receiptTag(row)
    if not tag then return end
    local person = Profiles.findAdult(row.target_id)
    if not person then return end
    local present = person:HasTag(tag)
    if present == false and create then
        person:AddTag(tag, LIFETIME_MINUTES)
        present = person:HasTag(tag)
    end
    if type(present) == "boolean" then return present end
end

function DoseReceipts.has(row)
    local ok, present = pcall(checkReceipt, row, false)
    if ok then return present end
end

function DoseReceipts.stamp(row)
    local ok, present = pcall(checkReceipt, row, true)
    if ok then return present end
end

return DoseReceipts
