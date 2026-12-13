-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")
local Native = require("SceneZOIPregnancy.NativePregnancy")
local Profiles = {}
local TRAITS = {"Adventurer", "Arrogant", "Artist", "Cooperator", "Flirt", "Helper", "Needy",
    "Peacemaker", "Perfectionist", "Risk-averse", "Romantic"}
local PARENTING = "Parenting"

local function zoiId(value)
    local number = math.tointeger(tonumber(value) or 0)
    if not number or number <= 0 then return end
    local id = inzoi.FB1EntityId()
    id.Value = number
    return id
end

local function resolve(value)
    local id = zoiId(value)
    local manager = inzoi.getB2Manager("FB2EntityManager")
    local zoi = id and manager and manager:FindCharacter(id)
    local bio = zoi and zoi:GetComponent(inzoi.EB2ComponentType.Bio)
    if bio and zoi:IsDeath() == false and Native.isAdult(zoi) then return zoi, bio end
end

function Profiles.adults(actor, target)
    local ok, valid = pcall(function()
        local first, second = resolve(actor), resolve(target)
        return first and second and Native.isLovablePair(first:GetEntityId(), second:GetEntityId())
    end)
    return ok and valid == true
end

function Profiles.findAdult(id)
    local ok, zoi = pcall(resolve, id)
    if ok then return zoi end
end

function Profiles.authority(id, autonomyAtEntry)
    local zoi = Profiles.findAdult(id)
    local ok, result = pcall(function()
        local manager = inzoi.getB2Manager("FB2AutonomyOptionManager")
        local kinds = inzoi.EB1AutonomyOptionType
        if not zoi or not manager or not kinds then return end
        -- SceneZOI suppresses live AutonomyEnable for playback. Only the
        -- pre-suppression observation can grant permission during this lease.
        local autonomyEnabled = autonomyAtEntry == true
        local follow
        if autonomyEnabled then follow = manager:IsFollowGlobalAutonomyEnabled() end
        if follow then
            autonomyEnabled = manager:GetGlobalOption().AutonomyEnable.Value == true
        end
        return {
            autonomy_enabled = autonomyEnabled,
            follow_global = follow,
            allow_pregnancy = manager:ResolveToggleOption(zoi, kinds.AllowPregnancy) == true,
        }
    end)
    return ok and result or {}
end

local function optional(read)
    local ok, value = pcall(read)
    if ok then return value end
end

local function parentingActive(zoi, components)
    if components.Ambition == nil then return false end
    local ambition = zoi:GetComponent(components.Ambition)
    if not ambition or ambition:GetPlayingAmbitionItemId() ~= PARENTING
        or ambition:IsCompleteAmbitionItem(PARENTING) ~= false then
        return false
    end
    local step = ambition:GetAmbitionCurrentStep(PARENTING, false)
    return type(step) == "number" and math.tointeger(step) ~= nil and step >= 0
end

local function namedPartner(relationship, otherId)
    local data = relationship:FindRelationshipData(otherId)
    for _, entry in ipairs(data and data.RelationshipInfoList or {}) do
        local name = tostring(entry.Id):lower()
        if name == "youth_lover" or name == "engagement" then return name end
    end
    return false
end

function Profiles.read(who, other, snapshot)
    local ok, zoi, bio = pcall(resolve, who)
    if not ok or not zoi then return end
    local components = inzoi.EB2ComponentType
    local profile = {available = true, traits = {}}
    for _, trait in ipairs(TRAITS) do
        profile.traits[trait] = optional(function()
            local component = zoi:GetComponent(components.Trait)
            return component and component:HasTrait(trait) == true
        end)
    end
    local otherId = zoiId(other)
    local spouse = optional(function()
        if not otherId then return end
        local partner = bio:GetSpouseCharacter()
        if not partner then return false end
        return partner:GetEntityId().Value == otherId.Value
    end)
    local relationship = otherId and optional(function() return zoi:GetComponent(components.Relationship) end)
    profile.partnership = spouse == true and "spouse" or (relationship and optional(function()
        return namedPartner(relationship, otherId)
    end)) or "none"
    profile.committed = profile.partnership ~= "none"
    profile.relationship_stat = spouse == true and "Family" or "Romance"
    local relationshipScore = relationship and optional(function()
        local value = relationship:FindRelationshipStatData(otherId, profile.relationship_stat)
        return value and tonumber(value.Value)
    end)
    local close, veryClose = 50, 60
    profile.relationship_score = relationshipScore
    if spouse then close, veryClose = 10, 30 end
    profile.closeness = (relationshipScore or 0) >= veryClose and 2 or (relationshipScore or 0) >= close and 1 or 0
    profile.unfamiliar = spouse == false and not profile.committed and relationshipScore ~= nil and relationshipScore < 30
    -- Parenting is a native ambition item. It is a motive only with this partner's
    -- directed closeness and can still lose to another motive or a cautious reply.
    profile.parenting = optional(function()
        return parentingActive(zoi, components)
    end) == true
    profile.family_context = profile.closeness > 0 and profile.parenting
    local mood = optional(function()
        return zoi:GetComponent(components.Emotion):GetCurrentEmotionType()
    end)
    local types = inzoi.EB1EmotionType or {}
    profile.tired = mood ~= nil and mood == types.Tired
    profile.angry = mood ~= nil and mood == types.Irritated
    profile.worried = mood ~= nil and (mood == types.Worried or mood == types.Uneasy)
    profile.touched = mood ~= nil and mood == types.Touched
    profile.positive = optional(function()
        return zoi:GetComponent(components.Emotion):GetCurrentEmotionTendency() == inzoi.EB1EmotionTendency.Positive
    end)
    local task = snapshot and Client.task(snapshot, who, "excitement")
    profile.excitement = task and task.percent
    profile.own_high = task and type(task.percent) == "number" and task.percent >= 65 or false
    return profile
end

return Profiles
