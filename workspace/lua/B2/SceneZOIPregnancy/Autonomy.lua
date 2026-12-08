-- SPDX-License-Identifier: GPL-3.0-only
local Conversation = require("SceneZOIPregnancy.Conversation")

local Autonomy = {}
local MODES = {off = true, npc_only = true, full = true}
local ASK_THRESHOLD = 5

local function participantId(value)
    return type(value) == "string" and value:match("^[1-9][0-9]*$") ~= nil
end

local function verifiedControl(facts)
    return type(facts) == "table" and (facts.controlled_id == false or participantId(facts.controlled_id))
end

local function nativeOptions(facts, participant)
    local participants = facts.participants
    local options = type(participants) == "table" and participants[participant]
    return type(options) == "table" and options or nil
end

function Autonomy.canDecide(mode, facts, participant, manualReply)
    if not MODES[mode] or not verifiedControl(facts) or not participantId(participant) then return false end
    local options = nativeOptions(facts, participant)
    if not options or options.autonomy_enabled ~= true then return false end
    if manualReply == true then return facts.controlled_id ~= participant end
    if mode == "off" or facts.manual_override == true then return false end
    return mode == "full" or facts.controlled_id ~= participant
end

local function captureScope(context, mode, facts)
    return {
        instance_id = context.instance_id, session_id = context.session_id, scene_id = context.scene_id,
        actor_id = context.actor_id, target_id = context.target_id, beat = context.beat,
        active_seconds = context.active_seconds, encounter_origin = context.origin,
        mode = mode, controlled_id = facts.controlled_id,
    }
end

local function currentScope(scope, context, mode, facts)
    return type(scope) == "table" and type(context) == "table" and verifiedControl(facts) and MODES[mode] == true
        and mode == scope.mode and facts.controlled_id == scope.controlled_id and facts.manual_override ~= true
        and context.instance_id == scope.instance_id and context.session_id == scope.session_id
        and context.scene_id == scope.scene_id and context.actor_id == scope.actor_id and context.target_id == scope.target_id
        and context.beat == scope.beat and context.origin == scope.encounter_origin and context.protection == "on"
        and type(context.active_seconds) == "number" and type(scope.active_seconds) == "number"
        and context.active_seconds >= scope.active_seconds and context.active_seconds < math.huge
end

local function bothAllowPregnancy(facts, actor, target)
    local first, second = nativeOptions(facts, actor), nativeOptions(facts, target)
    return first ~= nil and second ~= nil and first.allow_pregnancy == true and second.allow_pregnancy == true
end

local function chooseAsker(context, mode, facts, profiles, asker, responder)
    if not Autonomy.canDecide(mode, facts, asker) then return nil end
    local proposal = Conversation.proposal(profiles[asker], asker, context)
    if not proposal or proposal.urge < ASK_THRESHOLD or proposal.tired then return nil end

    local answerOrigin
    if Autonomy.canDecide(mode, facts, responder) then
        if type(profiles[responder]) ~= "table" or profiles[responder].available ~= true then return nil end
        answerOrigin = "autonomy"
    elseif facts.controlled_id == responder then
        answerOrigin = "player"
    else
        return nil
    end
    return {
        asker_id = asker, responder_id = responder, motive = proposal.motive, score = proposal.urge,
        request_origin = "autonomy", answer_origin = answerOrigin,
        scope = captureScope(context, mode, facts),
    }
end

function Autonomy.choose(context, mode, facts, profiles)
    if type(context) ~= "table" or type(profiles) ~= "table" then return nil end
    local actor, target = context.actor_id, context.target_id
    if not participantId(actor) or not participantId(target) or actor == target then return nil end
    local first = chooseAsker(context, mode, facts, profiles, actor, target)
    local second = chooseAsker(context, mode, facts, profiles, target, actor)
    if not first then return second end
    if second and (second.score > first.score or (second.score == first.score and second.asker_id < first.asker_id)) then
        return second
    end
    return first
end

function Autonomy.ask(model, context, mode, facts, profiles, appeal)
    local proposal = Autonomy.choose(context, mode, facts, profiles)
    if not proposal then return nil end

    local responder
    if proposal.answer_origin == "autonomy" then responder = profiles[proposal.responder_id] end
    local reply = model:ask(context, proposal.asker_id, profiles[proposal.asker_id], responder, appeal)
    if reply.status ~= "yes" and reply.status ~= "no" and reply.status ~= "hesitate" then return nil end
    if proposal.answer_origin == "player" then
        -- Reserve an approach in the same conversation without scoring an answer for the player.
        proposal.status, proposal.attempt = "player_reply_required", reply.attempt
        return proposal
    end
    reply.scope, reply.request_origin = proposal.scope, "autonomy"
    reply.answer_origin, reply.decision_origin = "autonomy", "autonomy"
    return reply
end

function Autonomy.allowsRemoval(model, result, context, mode, facts)
    return type(result) == "table" and result.status == "yes" and result.request_origin == "autonomy"
        and result.answer_origin == "autonomy" and currentScope(result.scope, context, mode, facts)
        and Autonomy.canDecide(mode, facts, result.asker_id) and Autonomy.canDecide(mode, facts, result.responder_id)
        and bothAllowPregnancy(facts, context.actor_id, context.target_id) and model:allowsRemoval(result, context)
end

function Autonomy.playerReply(proposal, context, mode, facts, player, accepted)
    if type(proposal) ~= "table" or proposal.status ~= "player_reply_required" or proposal.answer_origin ~= "player"
        or proposal.request_origin ~= "autonomy" or type(accepted) ~= "boolean"
        or not currentScope(proposal.scope, context, mode, facts)
        or player ~= proposal.responder_id or facts.controlled_id ~= player then
        return nil, "proposal_invalidated"
    end
    if accepted and (not Autonomy.canDecide(mode, facts, proposal.asker_id)
        or not bothAllowPregnancy(facts, context.actor_id, context.target_id)) then
        return nil, "autonomy_blocked"
    end
    return {
        status = accepted and "yes" or "no", may_remove = accepted, attempt = proposal.attempt,
        asker_id = proposal.asker_id, responder_id = proposal.responder_id, asker_motive = proposal.motive,
        request_origin = "autonomy", answer_origin = "player", decision_origin = "player",
    }
end

return Autonomy
