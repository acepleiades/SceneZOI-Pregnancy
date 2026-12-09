-- SPDX-License-Identifier: GPL-3.0-only
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local Consequences = require("SceneZOIPregnancy.Consequences")
local NativeConsequences = {}

local function minutes()
    local clock = inzoi.getB2Manager("FB2TimeManager")
    if not clock then return end
    return clock:GetDay() * 1440 + clock:GetHour() * 60 + clock:GetMinute()
end

function NativeConsequences.minutes()
    local ok, value = pcall(minutes)
    if ok and type(value) == "number" and value >= 0 and value < math.huge then return value end
end

local function mood(zoi, initiator, id)
    if not zoi or not initiator then return {status = "participant_unavailable"} end
    local buffs = zoi:GetComponent(inzoi.EB2ComponentType.Buff)
    if not buffs then return {status = "native_unavailable"} end
    if buffs:HasBuff(id) then return {status = "already_active", buff_id = id} end
    local detail = inzoi.FB1BuffDetail()
    detail.Initiator, detail.Reason = initiator:GetEntityId(), inzoi.EB1ScriptReason.Coop
    buffs:AddBuffImmediately(id, detail, "None")
    return {status = buffs:HasBuff(id) == true and "applied" or "unconfirmed", buff_id = id}
end

function NativeConsequences.mood(effect, otherId)
    return mood(Profiles.findAdult(effect.participant_id), Profiles.findAdult(otherId), "SceneZOIPregnancy_SecondThoughts")
end

function NativeConsequences.doseMood(who)
    local reaction = Consequences.doseReaction(Profiles.read(who))
    if reaction then
        local zoi = Profiles.findAdult(who)
        return mood(zoi, zoi, "SceneZOIPregnancy_" .. reaction)
    end
end

local function score(zoi, target, stat)
    local relation = zoi:GetComponent(inzoi.EB2ComponentType.Relationship)
    local row = relation and relation:FindRelationshipStatData(target, stat)
    return row and tonumber(row.Value)
end

function NativeConsequences.relationship(effect)
    local actor, target = Profiles.findAdult(effect.actor_id), Profiles.findAdult(effect.target_id)
    if not actor or not target then return {status = "participant_unavailable"} end
    local actorId, targetId = actor:GetEntityId(), target:GetEntityId()
    local stat = effect.stat
    local actorBefore, targetBefore = score(actor, targetId, stat), score(target, actorId, stat)
    if actorBefore == nil or targetBefore == nil then return {status = "relationship_unavailable"} end
    local context = inzoi.FB2ScriptContext(actorId, targetId, inzoi.EB1ScriptReason.Coop)
    local command = inzoi.FB1Execute()
    command.BaseObject, command.Command = inzoi.EB1BaseObject.Self, inzoi.EB1ExecuteType.AddRelationship
    command.S1, command.S2, command.F1, command.Prob = stat, "None", effect.delta, 1
    inzoi.FB2Script_Relationship.Execute_AddRelationship(context, command)
    local actorAfter, targetAfter = score(actor, targetId, stat), score(target, actorId, stat)
    local complete = actorAfter ~= nil and targetAfter ~= nil
    return {
        status = not complete and "unconfirmed"
            or (actorAfter ~= actorBefore or targetAfter ~= targetBefore) and "applied" or "unchanged",
        actor_before = actorBefore, actor_after = actorAfter, target_before = targetBefore, target_after = targetAfter,
    }
end

return NativeConsequences
