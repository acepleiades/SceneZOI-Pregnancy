-- SPDX-License-Identifier: GPL-3.0-only
local Key = require("SceneZOIPregnancy.ReceiptKey")
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")

local WindowReceipts = {}
local PREFIX = "scenezoipregnancy_window_"
local LIFETIME_MINUTES = 7 * 24 * 60

function WindowReceipts.new()
    local tracked = {}
    local receipts = {}

    function receipts.stamp(row)
        local person = Profiles.findAdult(row.target_id)
        local key = Key.encode(row)
        if not person or not key then return false end
        person:AddTag(PREFIX .. key, LIFETIME_MINUTES)
        if person:HasTag(PREFIX .. key) then
            tracked[key] = row.target_id
            return true
        end
        return false
    end

    -- Run after a save-backed journal loads. The UI can be missing even the
    -- pending row, so it cannot supply the list of Zois to look up.
    function receipts.read()
        local rows = {}
        local manager = inzoi.getB2Manager("FB2EntityManager")
        local people = manager and manager:GetAllEntities(inzoi.EB2EntityType.Character)
        if not people then return end
        local seenCharacter = false
        for _, person in pairs(people) do
            seenCharacter = true
            local tags = person.EntityTags
            for i = 1, tags:Num() do
                local value = tostring(tags:Get(i).Value):lower()
                if value:sub(1, #PREFIX) == PREFIX then
                    local key = value:sub(#PREFIX + 1)
                    local row = Key.decode(key)
                    if row and row.target_id == tostring(person:GetEntityId().Value) and person:HasTag(value) then
                        rows[#rows + 1] = row
                        tracked[key] = row.target_id
                    end
                end
            end
        end
        if seenCharacter then return rows end
    end

    -- Keep the native copy through the open window. Once the save view has a
    -- later state, the tag can be retired before the settled row is reclaimed.
    function receipts.cached(snapshot)
        if not next(tracked) then return end
        for _, row in ipairs(snapshot.records) do
            if row.exposed_at and row.status ~= "exposure_open" then
                local key = Key.encode(row)
                if tracked[key] then
                    local person = Profiles.findAdult(row.target_id)
                    if person then
                        person:RemoveTag_WithLock(PREFIX .. key)
                        if not person:HasTag(PREFIX .. key) then tracked[key] = nil end
                    end
                end
            end
        end
    end

    function receipts.reset() tracked = {} end
    return receipts
end

return WindowReceipts
