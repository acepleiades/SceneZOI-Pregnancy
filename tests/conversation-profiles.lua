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
local relationship = {}
function relationship:FindRelationshipStatData(other, stat)
    assert(stat == "Romance")
    return {Value = romance[other.Value]}
end

local bio = {}
function bio:GetGrowthStep() return "adult" end
function bio:GetSpouseCharacter() return nil end

local zoi = {Bio = bio, Ambition = ambition, Relationship = relationship}
function zoi:IsDeath() return false end
function zoi:GetComponent(component) return self[component] end

inzoi = {
    FB1EntityId = function() return {} end,
    EB2ComponentType = {Bio = "Bio", Ambition = "Ambition", Relationship = "Relationship"},
    EB1GrowthStep = {Adult = "adult"},
    getB2Manager = function(name)
        assert(name == "FB2EntityManager")
        return {FindCharacter = function(_, id) return id.Value == 101 and zoi or nil end}
    end,
}

assert(Profiles.read("101", "202").family_context)
assert(not Profiles.read("101", "303").family_context, "The motive uses directed closeness to this partner")
ambition.step = -1
assert(not Profiles.read("101", "202").family_context)
ambition.step, ambition.completed = 2, true
assert(not Profiles.read("101", "202").family_context)
ambition.completed, ambition.item = false, "Family"
assert(not Profiles.read("101", "202").family_context, "Family is a category, not the Parenting item")
zoi.Ambition = nil
assert(Profiles.read("101", "202").available and not Profiles.read("101", "202").family_context)
