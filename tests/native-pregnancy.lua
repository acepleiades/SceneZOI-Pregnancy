-- SPDX-License-Identifier: GPL-3.0-only
local NativePregnancy = require("SceneZOIPregnancy.NativePregnancy")

local SOURCE, RECEIVER, ANOTHER = "101", "202", "303"
local MALE, FEMALE = 0, 1
local ADULT_BODY, YOUTH_BODY = 2, 3
local USER, AUTONOMY = 3, 8
local SUCCESS = "PregnancyTest_Success"

local all, effects = {}, {}
local world = {allowNative = true, outcome = "confirmed"}

local function character(id, sex, bodyAge)
    local bio = {state = "None", father = 0, capacity = true}
    function bio:GetCurrentPregnancyState() return self.state end
    function bio:GetCurrentPartnerGeneticEntityId() return {Value = self.father} end
    function bio:CanPregnancyCheckFamilyCount() return self.capacity end
    function bio:GetGenderType() return sex end
    function bio:IsPregnant(hiddenAware)
        return self.state ~= "None" and (not hiddenAware or self.state ~= "PregnancyTest")
    end

    local buffs = {active = {}}
    function buffs:HasBuff(name) return self.active[name] == true end
    function buffs:AddBuffImmediately(name, detail, emotion)
        assert(name == SUCCESS and emotion == "None")
        assert(detail.Reason == "Coop" and detail.Initiator.Value == tonumber(SOURCE))
        assert(bio.prepared == detail.Initiator.Value, "Stock test must run after Prepare")
        effects[#effects + 1] = "stock_test"
        if world.outcome == "delayed" then return end
        self.active[name] = true
        bio.state = "PregnancyTest"
        bio.father = world.outcome == "wrong_father" and -1 or bio.prepared
        if world.outcome == "changed_before_error" then error("Applied before error") end
    end

    local zoi = {bio = bio, buffs = buffs, permitsPregnancy = true, isDead = false, autonomy = true}
    function zoi:GetComponent(name) return name == "Bio" and self.bio or self.buffs end
    function zoi:IsDeath() return self.isDead end
    function zoi:GetBodyAgeType() return bodyAge end
    all[tonumber(id)] = zoi
    return zoi
end

local entityManager = {}
function entityManager:FindCharacter(id) return all[id.Value] end

local autonomyManager = {}
function autonomyManager:ResolveToggleOption(zoi, option)
    if option == "AutonomyEnable" then return zoi.autonomy end
    assert(option == "AllowPregnancy")
    return zoi.permitsPregnancy
end
function autonomyManager:IsFollowGlobalAutonomyEnabled() return world.followGlobal == true end
function autonomyManager:GetGlobalOption() return {AutonomyEnable = {Value = world.globalAutonomy}} end

inzoi = {
    getB2Manager = function(name)
        if name == "FB2EntityManager" then return entityManager end
        assert(name == "FB2AutonomyOptionManager")
        assert(not world.omitAutonomyManager, "Missing autonomy manager")
        return autonomyManager
    end,
    FB1EntityId = function() return {Value = 0} end,
    FB1Condition = function() return {} end,
    FB1Execute = function() return {} end,
    FB1BuffDetail = function() return {} end,
    FB2ScriptContext = function(selfId, targetId, reason)
        assert(reason == "Coop")
        return {SelfEntityId = selfId, TargetEntityId = targetId, Reason = reason}
    end,
    EB1BodyAgeType = {Adult = ADULT_BODY, Youth = YOUTH_BODY},
    EB1GenderType = {Male = MALE, Female = FEMALE},
    EB2ComponentType = {Bio = "Bio", Buff = "Buff"},
    EB1ScriptReason = {Coop = "Coop"},
    EB1InteractionPlayReason = {User = USER, Autonomy = AUTONOMY},
    EB1AutonomyOptionType = {AllowPregnancy = "AllowPregnancy", AutonomyEnable = "AutonomyEnable"},
    EB1BaseObject = {Self = "Self"},
    EB1ConditionType = {CanPregnancy = "CanPregnancy", IsLovable = "IsLovable"},
    FB2Script_Relationship = {
        Condition_IsLovable = function(context, condition)
            assert(condition.BaseObject == "Self" and condition.Command == "IsLovable"
                and condition.CompareType == "Equal" and condition.UseHand == "Default")
            return context.SelfEntityId.Value ~= world.unlovableFrom
        end,
    },
    EB1CompareType = {Equal = "Equal"},
    EB1UseHandType = {Default = "Default"},
    EB1ExecuteType = {Pregnancy = "Pregnancy"},
    B2Script_Marriage = {
        Condition_CanPregnancy = function(context, condition)
            assert(context.PlayReason == world.expectedReason, "Wrong native origin")
            assert(context.SelfEntityId.Value == tonumber(RECEIVER))
            assert(context.TargetEntityId.Value == tonumber(SOURCE))
            assert(condition.BaseObject == "Self" and condition.Command == "CanPregnancy"
                and condition.CompareType == "Equal" and condition.UseHand == "Default")
            return world.allowNative
        end,
        Execute_Pregnancy = function(context, command)
            assert(context.PlayReason == world.expectedReason)
            assert(command.BaseObject == "Self" and command.Command == "Pregnancy" and command.Prob == 1)
            assert(command.S1 == "Prepare", "Only the stock test should start pregnancy")
            effects[#effects + 1] = "prepare"
            all[context.SelfEntityId.Value].bio.prepared = context.TargetEntityId.Value
        end,
    },
}

local function expect(result, status)
    assert(result.status == status, "Expected " .. status .. ", got " .. tostring(result.status)
        .. (result.error and (": " .. result.error) or ""))
    return result
end

local function reset(sourceBody, targetBody)
    all, effects = {}, {}
    world = {allowNative = true, outcome = "confirmed", expectedReason = USER}
    package.loaded["SceneZOIPregnancy.NativePregnancy"] = nil
    NativePregnancy = require("SceneZOIPregnancy.NativePregnancy")
    return character(SOURCE, MALE, sourceBody or ADULT_BODY),
        character(RECEIVER, FEMALE, targetBody or ADULT_BODY)
end

local _, receiver = reset()
expect(NativePregnancy.inspect(SOURCE, RECEIVER, "unknown"), "unknown_origin")
expect(NativePregnancy.inspect("999999999999999999999999999999", RECEIVER, "player"), "invalid_pair")
expect(NativePregnancy.inspect(SOURCE, SOURCE, "player"), "invalid_pair")
expect(NativePregnancy.begin(SOURCE, ANOTHER, "player"), "participant_unavailable")
expect(NativePregnancy.begin(RECEIVER, SOURCE, "player"), "incompatible_pair")
receiver.isDead = true
expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "dead_participant")
assert(#effects == 0)

reset(YOUTH_BODY)
expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "ineligible_body_age")
reset(ADULT_BODY, YOUTH_BODY)
expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "ineligible_body_age")
assert(NativePregnancy.receiverState(RECEIVER) == "ineligible_receiver" and #effects == 0)

reset()
for _, id in ipairs({SOURCE, RECEIVER}) do
    world.unlovableFrom = tonumber(id)
    expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "not_lovable")
    assert(NativePregnancy.receiverState(RECEIVER) == "available" and #effects == 0)
end
world.unlovableFrom = nil
local result = expect(NativePregnancy.inspect(SOURCE, RECEIVER, "player"), "eligible")
assert(result.native_allowed and not result.pregnant and not result.visible
    and not result.test_ready and result.state == "None" and result.father_id == nil)
assert(#effects == 0)

local source
source, receiver = reset()
local authority = {automated = {SOURCE, RECEIVER}}
world.expectedReason, world.allowNative = AUTONOMY, false
assert(expect(NativePregnancy.begin(SOURCE, RECEIVER, "autonomy", authority), "native_disallowed").native_allowed == false)
world.allowNative = true
receiver.permitsPregnancy = false
assert(expect(NativePregnancy.begin(SOURCE, RECEIVER, "autonomy", authority), "autonomy_disabled").native_allowed)
receiver.permitsPregnancy, source.permitsPregnancy = true, false
expect(NativePregnancy.begin(SOURCE, RECEIVER, "autonomy", authority), "autonomy_disabled")
source.permitsPregnancy = true
expect(NativePregnancy.begin(SOURCE, RECEIVER, "autonomy"), "autonomy_unverified")
receiver.autonomy = false
expect(NativePregnancy.inspect(SOURCE, RECEIVER, "autonomy", authority, true), "eligible")
expect(NativePregnancy.inspect(SOURCE, RECEIVER, "autonomy", authority), "autonomy_disabled")
expect(NativePregnancy.begin(SOURCE, RECEIVER, "autonomy", authority), "autonomy_disabled")
local playerReplied = {automated = {SOURCE}}
expect(NativePregnancy.inspect(SOURCE, RECEIVER, "autonomy", playerReplied), "eligible")
world.followGlobal, world.globalAutonomy = true, false
expect(NativePregnancy.begin(SOURCE, RECEIVER, "autonomy", playerReplied), "autonomy_disabled")
world.followGlobal = false
world.expectedReason, world.omitAutonomyManager = USER, true
expect(NativePregnancy.inspect(SOURCE, RECEIVER, "player"), "eligible")
assert(#effects == 0)

reset()
world.expectedReason = AUTONOMY
local autonomousStart = expect(NativePregnancy.begin(SOURCE, RECEIVER, "autonomy", authority), "started")
assert(autonomousStart.father_id == SOURCE and autonomousStart.test_ready and not autonomousStart.visible)
expect(NativePregnancy.begin(SOURCE, RECEIVER, "autonomy", authority), "already_pregnant")
assert(table.concat(effects, ",") == "prepare,stock_test")

_, receiver = reset()
receiver.bio.capacity = false
expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "household_full")
receiver.bio.capacity = true
for _, name in ipairs({SUCCESS, "PregnancyTest_Failure", "PregnancyTest_Success_UserCheat"}) do
    receiver.buffs.active[name] = true
    expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "pending_test")
    receiver.buffs.active[name] = nil
end
receiver.bio.state, receiver.bio.father = "PregnancyTest", tonumber(ANOTHER)
local hidden = expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "already_pregnant")
assert(hidden.pregnant and not hidden.visible and hidden.father_id == ANOTHER and #effects == 0)

reset()
world.allowNative = nil
expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "native_unavailable")
assert(#effects == 0)

reset()
local started = expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "started")
assert(started.state == "PregnancyTest" and started.father_id == SOURCE and started.test_ready
    and started.pregnant and not started.visible)
assert(not NativePregnancy.pregnancyKnown(RECEIVER), "The concealed test stage must not affect protection")
all[tonumber(RECEIVER)].bio.state = "PregnancyEarly"
assert(NativePregnancy.pregnancyKnown(RECEIVER), "The native discovered stage can affect protection")
assert(not NativePregnancy.pregnancyKnown(SOURCE), "The father is not a pregnant participant")
all[tonumber(RECEIVER)].bio.state = "PregnancyTest"
assert(table.concat(effects, ",") == "prepare,stock_test")
expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "already_pregnant")
assert(#effects == 2)

reset()
world.outcome = "changed_before_error"
expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "started")
assert(#effects == 2)

reset()
world.outcome = "wrong_father"
expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "start_unconfirmed")
assert(#effects == 2)

reset()
world.outcome = "delayed"
expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "start_unconfirmed")
expect(NativePregnancy.begin(SOURCE, RECEIVER, "player"), "start_unconfirmed")
assert(#effects == 2, "A start with uncertain readback must not repeat the mutation")
