-- SPDX-License-Identifier: GPL-3.0-only
local TEST_SUCCESS = "PregnancyTest_Success"
local TEST_STAGE = "PregnancyTest"
local HEARD_NEWS = "Pregnancy_HeardFromPartner"

local NativePregnancy = {}
local uncertainStarts = {}

local function numericId(value)
    if type(value) == "string" and value:match("^[1-9]%d*$") then
        local number = math.tointeger(tonumber(value))
        if number and number > 0 then return number end
    end
end

local function entityId(value)
    local id = inzoi.FB1EntityId()
    id.Value = value
    return id
end

function NativePregnancy.isAdult(zoi)
    local adult = inzoi.EB1BodyAgeType.Adult
    return adult ~= nil and zoi:GetBodyAgeType() == adult
end

function NativePregnancy.isLovablePair(first, second)
    if first.Value == second.Value then return false end
    local condition = inzoi.FB1Condition()
    condition.BaseObject = inzoi.EB1BaseObject.Self
    condition.Command = inzoi.EB1ConditionType.IsLovable
    condition.CompareType = inzoi.EB1CompareType.Equal
    condition.UseHand = inzoi.EB1UseHandType.Default
    condition.S1, condition.S2 = "None", "None"
    condition.F1, condition.F2 = 0, 0
    local reason = inzoi.EB1ScriptReason.Coop
    local check = inzoi.FB2Script_Relationship.Condition_IsLovable
    return check(inzoi.FB2ScriptContext(first, second, reason), condition) == true
        and check(inzoi.FB2ScriptContext(second, first, reason), condition) == true
end

local function readState(bio, buffs)
    local father = bio:GetCurrentPartnerGeneticEntityId()
    local fatherValue = father and father.Value
    local state = bio:GetCurrentPregnancyState()
    local pregnant = bio:IsPregnant(false)
    local visible = bio:IsPregnant(true)
    local testReady = buffs:HasBuff(TEST_SUCCESS)
    assert(type(state) == "string" and type(pregnant) == "boolean"
        and type(visible) == "boolean" and type(testReady) == "boolean", "Invalid native pregnancy readback")
    return {
        state = state,
        father_id = type(fatherValue) == "number" and fatherValue > 0 and tostring(fatherValue) or nil,
        pregnant = pregnant,
        visible = visible,
        test_ready = testReady,
    }
end

local function findLivingAdult(zoiId)
    local number = numericId(zoiId)
    local manager = number and inzoi.getB2Manager("FB2EntityManager")
    local person = manager and manager:FindCharacter(entityId(number))
    local bio = person and person:GetComponent(inzoi.EB2ComponentType.Bio)
    if bio and person:IsDeath() == false and NativePregnancy.isAdult(person) then
        return bio, person:GetComponent(inzoi.EB2ComponentType.Buff)
    end
end

function NativePregnancy.discoveryState(receiverId)
    local ok, state = pcall(function()
        local bio, buffs = findLivingAdult(receiverId)
        if bio and buffs then return readState(bio, buffs) end
    end)
    if ok then return state end
end

function NativePregnancy.pregnancyKnown(receiverId)
    local ok, known = pcall(function()
        local bio = findLivingAdult(receiverId)
        if not bio or bio:IsPregnant(true) ~= true then return false end
        local stage = bio:GetCurrentPregnancyState()
        return type(stage) == "string" and stage ~= "" and stage ~= "None" and stage ~= TEST_STAGE
    end)
    return ok and known == true
end

function NativePregnancy.disclosureState(partnerId)
    local ok, state = pcall(function()
        local _, buffs = findLivingAdult(partnerId)
        if not buffs then return end
        local heard = buffs:HasBuff(HEARD_NEWS)
        if heard == false then return false end
        if heard ~= true then return end
        local buff = buffs:GetBuff(HEARD_NEWS)
        if not buff then return end
        local detail = buff.Detail
        local from = detail and detail.Initiator
        local value = from and from.Value
        return {from = type(value) == "number" and value > 0 and tostring(value) or nil}
    end)
    if ok then return state end
end

local function evaluate(actorId, targetId, origin, automated)
    local actorNumber, targetNumber = numericId(actorId), numericId(targetId)
    if not actorNumber or not targetNumber or actorNumber == targetNumber then
        return {status = "invalid_pair"}
    end
    if origin ~= "player" and origin ~= "autonomy" then return {status = "unknown_origin"} end

    local manager = inzoi.getB2Manager("FB2EntityManager")
    if not manager then return {status = "native_unavailable"} end
    local sourceId, receiverId = entityId(actorNumber), entityId(targetNumber)
    local source, receiver = manager:FindCharacter(sourceId), manager:FindCharacter(receiverId)
    if not source or not receiver then return {status = "participant_unavailable"} end
    local sourceDead, receiverDead = source:IsDeath(), receiver:IsDeath()
    if sourceDead == true or receiverDead == true then return {status = "dead_participant"} end
    if sourceDead ~= false or receiverDead ~= false then return {status = "native_unavailable"} end

    local components = inzoi.EB2ComponentType
    local sourceBio, receiverBio = source:GetComponent(components.Bio), receiver:GetComponent(components.Bio)
    local buffs = receiver:GetComponent(components.Buff)
    if not sourceBio or not receiverBio or not buffs then return {status = "native_unavailable"} end
    if not NativePregnancy.isAdult(source) or not NativePregnancy.isAdult(receiver) then
        return {status = "ineligible_body_age"}
    end
    local genders = inzoi.EB1GenderType
    if genders.Male == nil or genders.Female == nil then return {status = "native_unavailable"} end
    if sourceBio:GetGenderType() ~= genders.Male or receiverBio:GetGenderType() ~= genders.Female then
        return {status = "incompatible_pair"}
    end
    if not NativePregnancy.isLovablePair(sourceId, receiverId) then return {status = "not_lovable"} end

    local result = readState(receiverBio, buffs)
    if result.pregnant or (result.state ~= "None" and result.state ~= "") then
        result.status = "already_pregnant"
        return result
    end
    local pendingFailure = buffs:HasBuff("PregnancyTest_Failure")
    local pendingCheat = buffs:HasBuff("PregnancyTest_Success_UserCheat")
    if result.test_ready or pendingFailure == true or pendingCheat == true then
        result.status = "pending_test"
        return result
    end
    if pendingFailure ~= false or pendingCheat ~= false then
        result.status = "native_unavailable"
        return result
    end

    local hasCapacity = receiverBio:CanPregnancyCheckFamilyCount()
    if hasCapacity ~= true then
        result.status = hasCapacity == false and "household_full" or "native_unavailable"
        return result
    end

    local playReason = inzoi.EB1InteractionPlayReason[origin == "player" and "User" or "Autonomy"]
    local marriage = inzoi.B2Script_Marriage
    if not playReason or not marriage or type(marriage.Condition_CanPregnancy) ~= "function" then
        result.status = "native_unavailable"
        return result
    end
    local context = inzoi.FB2ScriptContext(receiverId, sourceId, inzoi.EB1ScriptReason.Coop)
    context.PlayReason = playReason
    if context.PlayReason ~= playReason then
        result.status = "native_unavailable"
        return result
    end
    local condition = inzoi.FB1Condition()
    condition.BaseObject = inzoi.EB1BaseObject.Self
    condition.Command = inzoi.EB1ConditionType.CanPregnancy
    condition.CompareType = inzoi.EB1CompareType.Equal
    condition.UseHand = inzoi.EB1UseHandType.Default
    condition.S1, condition.S2 = "None", "None"
    condition.F1, condition.F2 = 0, 0
    local nativeAllowed = marriage.Condition_CanPregnancy(context, condition)
    if type(nativeAllowed) ~= "boolean" then
        result.status = "native_unavailable"
        return result
    end
    result.native_allowed = nativeAllowed
    if not nativeAllowed then
        result.status = "native_disallowed"
        return result
    end

    if origin == "autonomy" then
        local options = inzoi.getB2Manager("FB2AutonomyOptionManager")
        local kinds = inzoi.EB1AutonomyOptionType
        local allowPregnancy = kinds.AllowPregnancy
        if not options or allowPregnancy == nil then
            result.status = "native_unavailable"
            return result
        end
        if options:ResolveToggleOption(source, allowPregnancy) ~= true
            or options:ResolveToggleOption(receiver, allowPregnancy) ~= true then
            result.status = "autonomy_disabled"
            return result
        end
        if automated then
            local enable = kinds.AutonomyEnable
            if enable == nil then
                result.status = "native_unavailable"
                return result
            end
            local followGlobal = options:IsFollowGlobalAutonomyEnabled()
            if followGlobal and options:GetGlobalOption().AutonomyEnable.Value ~= true then
                result.status = "autonomy_disabled"
                return result
            end
            for _, participant in ipairs(automated) do
                local person = participant == actorId and source or participant == targetId and receiver
                if not person or options:ResolveToggleOption(person, enable) ~= true then
                    result.status = "autonomy_disabled"
                    return result
                end
            end
        end
    end

    result.status = "eligible"
    return result, {
        sourceId = sourceId,
        context = context,
        marriage = marriage,
        bio = receiverBio,
        buffs = buffs,
    }
end

local function assess(actorId, targetId, origin, automated)
    local ok, result, native = pcall(evaluate, actorId, targetId, origin, automated)
    if not ok then return {status = "native_unavailable", error = tostring(result)} end
    return result, native
end

function NativePregnancy.inspect(actorId, targetId, origin, attempt, beforeCleanup)
    -- SceneZOI suspends the Zois' free will while playing. Their live toggles
    -- can be checked again after SceneZOI restores them.
    local result = assess(actorId, targetId, origin, not beforeCleanup and attempt and attempt.automated)
    return result
end

function NativePregnancy.receiverState(targetId)
    local ok, state = pcall(function()
        local number = numericId(targetId)
        if not number then return "ineligible_receiver" end
        local manager = inzoi.getB2Manager("FB2EntityManager")
        local receiver = manager and manager:FindCharacter(entityId(number))
        if not receiver then return "participant_unavailable" end
        local components = inzoi.EB2ComponentType
        local bio = receiver:GetComponent(components.Bio)
        local dead = receiver:IsDeath()
        local female = inzoi.EB1GenderType.Female
        if not bio or type(dead) ~= "boolean" or female == nil then return "native_unavailable" end
        if dead or not NativePregnancy.isAdult(receiver) or bio:GetGenderType() ~= female then
            return "ineligible_receiver"
        end
        local pregnancy, stage = bio:IsPregnant(false), bio:GetCurrentPregnancyState()
        if type(pregnancy) ~= "boolean" or type(stage) ~= "string" then return "native_unavailable" end
        if pregnancy or (stage ~= "None" and stage ~= "") then return "already_pregnant" end
        return "available"
    end)
    return ok and state or "native_unavailable"
end

local function prepareArguments(native)
    local command = inzoi.FB1Execute()
    command.BaseObject = inzoi.EB1BaseObject.Self
    command.Command = inzoi.EB1ExecuteType.Pregnancy
    command.S1, command.S2 = "Prepare", "None"
    command.F1, command.F2, command.Prob = 0, 0, 1
    local detail = inzoi.FB1BuffDetail()
    detail.Initiator = native.sourceId
    detail.Reason = inzoi.EB1ScriptReason.Coop
    return command, detail
end

function NativePregnancy.begin(actorId, targetId, origin, attempt)
    if origin == "autonomy" and not (attempt and attempt.automated and #attempt.automated > 0) then
        return {status = "autonomy_unverified"}
    end
    local result, native = assess(actorId, targetId, origin, attempt and attempt.automated)
    if result.status ~= "eligible" then return result end
    if uncertainStarts[targetId] then
        result.status = "start_unconfirmed"
        return result
    end
    if type(native.marriage.Execute_Pregnancy) ~= "function"
        or type(native.buffs.AddBuffImmediately) ~= "function" then
        result.status = "native_unavailable"
        return result
    end
    local argsReady, command, detail = pcall(prepareArguments, native)
    if not argsReady then
        result.status, result.error = "native_unavailable", tostring(command)
        return result
    end

    -- A partial start may be visible only after the native call returns.
    uncertainStarts[targetId] = true
    local applied, applyError = pcall(function()
        native.marriage.Execute_Pregnancy(native.context, command)
        native.buffs:AddBuffImmediately(TEST_SUCCESS, detail, "None")
    end)
    local read, after = pcall(readState, native.bio, native.buffs)
    if read then
        after.native_allowed = result.native_allowed
        result = after
    end
    if read and result.state == TEST_STAGE and result.pregnant and result.test_ready
        and result.father_id == actorId then
        uncertainStarts[targetId] = nil
        result.status = "started"
    else
        result.status = "start_unconfirmed"
        if not applied or not read then result.error = tostring(not applied and applyError or after) end
    end
    return result
end

return NativePregnancy
