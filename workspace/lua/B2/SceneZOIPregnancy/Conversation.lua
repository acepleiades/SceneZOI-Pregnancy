-- SPDX-License-Identifier: GPL-3.0-only
local Conversation = {}

local BEATS = {opening = 1, middle = 2, late = 3}
local MAX_APPROACHES = 3
local FOLLOW_UP_SECONDS = 4

local function nonempty(value)
    return type(value) == "string" and value ~= ""
end

local function validParticipant(id)
    return type(id) == "string" and id:match("^[1-9][0-9]*$") ~= nil
end

local function validContext(context)
    return type(context) == "table" and nonempty(context.instance_id) and nonempty(context.session_id)
        and nonempty(context.scene_id) and validParticipant(context.actor_id) and validParticipant(context.target_id)
        and context.actor_id ~= context.target_id and context.protection == "on" and BEATS[context.beat] ~= nil
        and type(context.active_seconds) == "number" and context.active_seconds >= 0
        and context.active_seconds < math.huge
end

local function bit(value)
    return value == true and 1 or 0
end

local function wholeBetween(value, minimum, maximum)
    if type(value) == "number" and value >= minimum and value <= maximum and value % 1 == 0 then
        return value
    end
    return 0
end

local function commitmentBonus(profile, closeness)
    return bit(profile.committed == true and closeness > 0)
end

function Conversation.closenessMotiveScore(profile)
    local traits = type(profile.traits) == "table" and profile.traits or {}
    local closeness = wholeBetween(profile.closeness, 0, 2)
    return 1 + 2 * bit(traits.Romantic) + bit(traits.Needy) + closeness
        + bit(profile.touched) + commitmentBonus(profile, closeness)
end

local function bestMotive(motives, participant, beat)
    local top, ties = -math.huge, {}
    for _, motive in ipairs(motives) do
        if motive.score > top then
            top, ties = motive.score, {motive.name}
        elseif motive.score == top then
            ties[#ties + 1] = motive.name
        end
    end
    -- A participant's leading motive stays stable on repeated reads of the same beat.
    local seed = BEATS[beat]
    for index = 1, #participant do
        seed = (31 * seed + participant:byte(index)) % 97
    end
    return ties[(seed % #ties) + 1], top
end

local function score(profile, participant, context, proposing)
    if type(profile) ~= "table" or profile.available ~= true then return nil end
    local traits = type(profile.traits) == "table" and profile.traits or {}
    local avoiding, trying = bit(profile.intent == "avoiding"), bit(profile.intent == "trying")
    local closeness = wholeBetween(profile.closeness, 0, 2)
    local late = bit(context.beat == "late")
    local heat = bit(profile.own_high) + late
    local unfamiliar, positive, worried = bit(profile.unfamiliar), bit(profile.positive), bit(profile.worried)
    local riskAverse, perfectionist = bit(traits["Risk-averse"]), bit(traits.Perfectionist)
    local motives = {
        {name = "sensation", score = 1 + 2 * bit(traits.Adventurer) + bit(traits.Flirt) + heat},
        {name = "thrill", score = 1 + 3 * bit(traits.Cooperator) + bit(traits.Adventurer) + heat + unfamiliar - riskAverse},
        {name = "closeness", score = Conversation.closenessMotiveScore(profile)},
    }
    local familyContext = bit(profile.family_context)
    if context.conception_capable == true and (trying == 1 or familyContext == 1) then
        motives[#motives + 1] = {
            name = "conceive_now",
            score = 4 * trying + 3 * familyContext + closeness + positive - 3 * avoiding - unfamiliar
                + commitmentBonus(profile, closeness),
        }
    end
    if late == 1 and (not proposing or profile.own_high == true or traits.Adventurer == true or traits.Cooperator == true) then
        motives[#motives + 1] = {name = "swept_up", score = 1 + 2 * late + heat + bit(traits.Artist) + positive}
    end
    local motive, topMotive = bestMotive(motives, participant, context.beat)
    local jitter = wholeBetween(profile.jitter, -1, 1)
    return {
        motive = motive,
        motives = motives,
        urge = topMotive - riskAverse - perfectionist - worried - avoiding - unfamiliar + late + jitter,
        reply = math.floor(topMotive / 2) + closeness + heat + positive + late + jitter
            - 2 * avoiding - 2 * riskAverse - unfamiliar - worried - perfectionist,
        closeness = closeness,
        avoiding = avoiding == 1,
        worried = worried == 1,
        unfamiliar = unfamiliar == 1,
        risk_averse = riskAverse == 1,
        perfectionist = perfectionist == 1,
        tired = profile.tired == true and late == 0,
    }
end

function Conversation.proposal(profile, participant, context)
    if not validContext(context) or (participant ~= context.actor_id and participant ~= context.target_id) then
        return nil
    end
    local response = score(profile, participant, context, true)
    if response then
        local scores = {}
        for _, candidate in ipairs(response.motives) do scores[candidate.name] = candidate.score end
        return {motive = response.motive, urge = response.urge, tired = response.tired, scores = scores}
    end
end

local function concern(response)
    if response.avoiding then return "avoiding" end
    if response.worried then return "worried" end
    if response.unfamiliar then return "unfamiliar" end
    if response.risk_averse then return "risk_averse" end
    if response.perfectionist then return "perfectionist" end
    if response.closeness >= 1 then return "reassurance" end
    return "uncertain"
end

local function reply(response, priorConcern, appeal)
    if not response then return "hesitate", "unknown_response" end
    local value = response.reply
    if priorConcern == "reassurance" and appeal == "reassure" and response.closeness >= 1 then
        value = value + 1
    elseif priorConcern and appeal ~= "reassure" and (response.worried or response.unfamiliar) then
        value = value - 1
    end

    if value <= 0 then return "no", concern(response), value end
    if response.tired then return "hesitate", "fatigue", value end
    if value < 3 then return "hesitate", concern(response), value end
    return "yes", response.motive, value
end

local function outcome(status, reason, attempts)
    return {status = status, reason = reason, attempt = attempts or 0, may_remove = status == "yes"}
end

function Conversation.reactToRemoval(context, chooserId, _, otherProfile)
    if not validContext(context) then
        return outcome("unavailable", "unverified_scene")
    end
    if chooserId ~= context.actor_id and chooserId ~= context.target_id then
        return outcome("unavailable", "invalid_asker")
    end

    local responderId = chooserId == context.actor_id and context.target_id or context.actor_id
    local responder = score(otherProfile, responderId, context)
    local status, reason, replyScore = reply(responder)
    local result = outcome(status, reason, 1)
    result.asker_id, result.responder_id = chooserId, responderId
    result.responder_motive = responder and responder.motive
    result.reply_score = replyScore
    result.hesitant = status == "yes" and replyScore < 5
    -- The switch already committed OFF. This result only describes the reaction.
    result.may_remove = false
    return result
end

local function pairKey(context)
    return context.actor_id .. ":" .. context.target_id
end

function Conversation.new()
    local model = {}
    local instanceId, sessionId, current
    local conversations = {}

    function model:reset()
        instanceId, sessionId, current, conversations = nil, nil, nil, {}
    end

    function model:cancel(reason)
        if not current then return end
        current.approval, current.pending = nil, nil
        if not current.closed then current.closed = nonempty(reason) and reason or "cancelled" end
    end

    function model:releasePlayerRequest(result)
        if current and current.pending and current.pending.result == result then current.pending = nil end
    end

    function model:allowsRemoval(result, context)
        return result ~= nil and current ~= nil and current.approval == result and validContext(context)
            and instanceId == context.instance_id and sessionId == context.session_id and current.pair == pairKey(context)
            and current.scene_id == context.scene_id and current.beat == BEATS[context.beat]
            and context.active_seconds >= current.last_ask
    end

    local function settleAnswer(context, askerId, responderId, askerMotive, responder, status, reason, replyScore)
        current.count, current.beat = current.count + 1, BEATS[context.beat]
        current.asker_id, current.last_ask = askerId, context.active_seconds
        current.last_concern = status == "hesitate" and reason or nil

        local result = outcome(status, reason, current.count)
        result.asker_id, result.responder_id = askerId, responderId
        result.asker_motive = askerMotive
        result.responder_motive = responder and responder.motive
        result.reply_score = replyScore
        result.hesitant = status == "yes" and replyScore ~= nil and replyScore < 5
        if status == "yes" then
            current.closed, current.approval = "agreement", result
        elseif status == "no" then
            current.closed = "refused"
        elseif current.count == MAX_APPROACHES then
            current.closed = "approaches_exhausted"
        end
        return result
    end

    function model:answerPlayer(context, pending, choice, responderProfile)
        if type(choice) ~= "boolean" or not pending or not current or not current.pending
            or current.pending.result ~= pending or not validContext(context)
            or instanceId ~= context.instance_id or sessionId ~= context.session_id
            or current.pair ~= pairKey(context) or current.scene_id ~= context.scene_id
            or current.pending.beat ~= BEATS[context.beat] or context.active_seconds < current.pending.at then return end

        local responder = score(responderProfile, pending.responder_id, context)
        local status = choice and "yes" or "no"
        local reason = responder and (choice and responder.motive or concern(responder)) or "unknown_response"
        current.pending = nil
        local result = settleAnswer(context, pending.asker_id, pending.responder_id, pending.asker_motive,
            responder, status, reason, responder and responder.reply)
        result.player_answer = true
        result.request_origin, result.answer_origin, result.decision_origin = "autonomy", "player", "player"
        result.scope = pending.scope
        return result
    end

    function model:ask(context, askerId, askerProfile, responderProfile, appeal, answerOrigin)
        if not validContext(context) then
            self:cancel("scene_invalidated")
            return outcome("unavailable", "unverified_scene")
        end
        if context.instance_id ~= instanceId or context.session_id ~= sessionId then
            self:reset()
            instanceId, sessionId = context.instance_id, context.session_id
        end
        if askerId ~= context.actor_id and askerId ~= context.target_id then
            return outcome("unavailable", "invalid_asker")
        end

        local pair = pairKey(context)
        if current and current.pair ~= pair then self:cancel("pair_changed") end
        current = conversations[pair]
        if not current then
            current = {pair = pair, scene_id = context.scene_id, count = 0}
            conversations[pair] = current
        elseif current.scene_id ~= context.scene_id then
            self:cancel("scene_invalidated")
        end
        if current.closed then return outcome("closed", current.closed, current.count) end
        if current.pending then return outcome("awaiting_player", "player_answer_pending", current.count) end

        local beat = BEATS[context.beat]
        if current.count > 0 and (beat <= current.beat or context.active_seconds - current.last_ask < FOLLOW_UP_SECONDS) then
            return outcome("too_soon", "new_beat_required", current.count)
        end

        local responderId = askerId == context.actor_id and context.target_id or context.actor_id
        local proposer = score(askerProfile, askerId, context, true)
        if answerOrigin == "player" then
            local result = outcome("player_reply_required", "player_answer_pending", current.count + 1)
            result.asker_id, result.responder_id = askerId, responderId
            result.asker_motive = proposer and proposer.motive
            current.pending = {result = result, beat = beat, at = context.active_seconds}
            return result
        end
        local responder = score(responderProfile, responderId, context)
        local previousConcern = current.asker_id == askerId and current.last_concern or nil
        local status, reason, replyScore = reply(responder, previousConcern, appeal)
        return settleAnswer(context, askerId, responderId, proposer and proposer.motive,
            responder, status, reason, replyScore)
    end

    return model
end

return Conversation
