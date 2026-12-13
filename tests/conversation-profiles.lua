-- SPDX-License-Identifier: GPL-3.0-only
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")

local ambition = {item = "Parenting", step = 0, completed = false}
function ambition:GetPlayingAmbitionItemId() return self.item end
function ambition:GetAmbitionCurrentStep(item, forUI)
    assert(item == "Parenting" and forUI == false)
    return self.step
end
function ambition:IsCompleteAmbitionItem(item)
    assert(item == "Parenting")
    return self.completed
end

local romance = {[202] = 62, [303] = 22}
local family = {[202] = -20}
local relationshipNames = {}
local relationship = {}
function relationship:FindRelationshipStatData(other, stat)
    local scores = stat == "Romance" and romance or stat == "Family" and family
    return scores and {Value = scores[other.Value]}
end
function relationship:FindRelationshipData(other)
    return {RelationshipInfoList = {{Id = relationshipNames[other.Value]}}}
end

local bio = {}
function bio:GetSpouseCharacter() return self.spouse end

local zoi = {Bio = bio, Ambition = ambition, Relationship = relationship}
function zoi:IsDeath() return false end
function zoi:GetBodyAgeType() return "adult" end
function zoi:GetComponent(component) return self[component] end

local autonomy = {followGlobal = true, globalEnabled = true, pregnancyAllowed = true}
function autonomy:IsFollowGlobalAutonomyEnabled() return self.followGlobal end
function autonomy:GetGlobalOption() return {AutonomyEnable = {Value = self.globalEnabled}} end
function autonomy:ResolveToggleOption(owner, kind)
    assert(owner == zoi and kind == "AllowPregnancy", "Never use the lease's live forced disable as permission")
    return self.pregnancyAllowed
end

inzoi = {
    FB1EntityId = function() return {} end,
    EB2ComponentType = {Bio = "Bio", Ambition = "Ambition", Relationship = "Relationship"},
    EB1BodyAgeType = {Adult = "adult"},
    EB1AutonomyOptionType = {AutonomyEnable = "AutonomyEnable", AllowPregnancy = "AllowPregnancy"},
    getB2Manager = function(name)
        if name == "FB2AutonomyOptionManager" then return autonomy end
        assert(name == "FB2EntityManager")
        return {FindCharacter = function(_, id) return id.Value == 101 and zoi or nil end}
    end,
}

relationshipNames[202] = "romance6"
local scoreBand = Profiles.read("101", "202")
assert(scoreBand.family_context and scoreBand.closeness == 2 and not scoreBand.committed,
    "The Sweetheart score band does not establish a named partnership")
for _, name in ipairs({"Youth_Lover", "engagement"}) do
    relationshipNames[202] = name
    local established = Profiles.read("101", "202")
    assert(established.committed and established.closeness == 2 and established.relationship_stat == "Romance")
    assert(not Profiles.read("101", "303").committed, "Commitment is specific to this pair")
    romance[202] = 22
    local strained = Profiles.read("101", "202")
    assert(strained.closeness == 0 and not strained.unfamiliar and not strained.family_context)
    romance[202] = 62
end
relationshipNames[202] = nil
romance[202] = 95
bio.spouse = {GetEntityId = function() return {Value = 202} end}
local strained = Profiles.read("101", "202")
assert(strained.committed and strained.relationship_stat == "Family" and strained.closeness == 0
    and not strained.unfamiliar and not strained.family_context, "Old Romance cannot mask low Family between spouses")
family[202] = 10
assert(Profiles.read("101", "202").closeness == 1)
family[202] = 29
assert(Profiles.read("101", "202").closeness == 1)
family[202] = 30
assert(Profiles.read("101", "202").closeness == 2 and Profiles.read("101", "202").family_context)
assert(Profiles.read("101", "303").relationship_stat == "Romance" and Profiles.read("101", "303").unfamiliar,
    "An affair partner still reads Romance even if the Zoi is married")
bio.spouse = nil
romance[202] = 62

assert(Profiles.read("101", "202").family_context)
assert(Profiles.read("101").parenting and not Profiles.read("101").family_context,
    "The Zoi's own Parenting ambition is available for a private decision without a partner")
assert(not Profiles.read("101", "303").family_context, "The motive uses directed closeness to this partner")
ambition.step = -1
assert(not Profiles.read("101", "202").family_context)
ambition.step, ambition.completed = 2, true
assert(not Profiles.read("101", "202").family_context)
ambition.completed, ambition.item = false, "Family"
assert(not Profiles.read("101", "202").family_context, "Family is a category, not the Parenting item")
zoi.Ambition = nil
assert(Profiles.read("101", "202").available and not Profiles.read("101", "202").family_context)

local beforeLease = Profiles.authority("101", true)
assert(beforeLease.autonomy_enabled and beforeLease.allow_pregnancy)
assert(not Profiles.authority("101", false).autonomy_enabled)
assert(not Profiles.authority("101", nil).autonomy_enabled)
autonomy.globalEnabled = false
assert(not Profiles.authority("101", true).autonomy_enabled)
autonomy.followGlobal, autonomy.pregnancyAllowed = false, false
local afterChange = Profiles.authority("101", true)
assert(afterChange.autonomy_enabled and not afterChange.allow_pregnancy)
