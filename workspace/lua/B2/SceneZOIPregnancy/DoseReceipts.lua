-- SPDX-License-Identifier: GPL-3.0-only
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local Key = require("SceneZOIPregnancy.ReceiptKey")

local DoseReceipts = {}

local PREFIX = "SceneZOIPregnancy_Dose_"
local LIFETIME_MINUTES = 7 * 24 * 60

local function checkReceipt(row, create)
    local key = Key.encode(row)
    if not key then return end
    local tag = PREFIX .. key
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
