-- SPDX-License-Identifier: GPL-3.0-only
local Conversation = require("SceneZOIPregnancy.Conversation")

local Autonomy = {}
local ASK_THRESHOLD = 5

local function participantId(value)
    return type(value) == "string" and value:match("^[1-9][0-9]*$") ~= nil
end

local function verifiedControl(facts)
    return type(facts) == "table" and (facts.controlled_id == false or participantId(facts.controlled_id))
end

local function autonomousOptions(facts, participant)
    if not verifiedControl(facts) or not participantId(participant) or facts.manual_override == true then return end
    local participants = facts.participants
    local options = type(participants) == "table" and participants[participant]
    if type(options) == "table" and options.autonomy_enabled == true then return options end
end

function Autonomy.canDecide(facts, participant)
    local options = autonomousOptions(facts, participant)
    return options ~= nil and options.allow_pregnancy == true
end

function Autonomy.canLeave(facts, participant)
    local options = autonomousOptions(facts, participant)
    return options ~= nil and (facts.controlled_id ~= participant or options.allow_pregnancy == true)
end

local function captureScope(context, facts)
    return {
        instance_id = context.instance_id, session_id = context.session_id, scene_id = context.scene_id,
        actor_id = context.actor_id, target_id = context.target_id, beat = context.beat,
        active_seconds = context.active_seconds, encounter_origin = context.origin,
        controlled_id = facts.controlled_id,
    }
end

local function currentScope(scope, context, facts)
    return type(scope) == "table" and type(context) == "table" and verifiedControl(facts)
        and facts.controlled_id == scope.controlled_id and facts.manual_override ~= true
        and context.instance_id == scope.instance_id and context.session_id == scope.session_id
        and context.scene_id == scope.scene_id and context.actor_id == scope.actor_id and context.target_id == scope.target_id
        and context.beat == scope.beat and context.origin == scope.encounter_origin and context.protection == "on"
        and type(context.active_seconds) == "number" and type(scope.active_seconds) == "number"
        and context.active_seconds >= scope.active_seconds and context.active_seconds < math.huge
end

function Autonomy.answerOrigin(facts, asker, responder)
    if not Autonomy.canDecide(facts, asker) then return end
    if Autonomy.canDecide(facts, responder) then return "autonomy" end
    if facts.controlled_id == responder then return "player" end
end

local function chooseAsker(context, facts, profiles, asker, responder)
    local answerOrigin = Autonomy.answerOrigin(facts, asker, responder)
    if not answerOrigin then return end
    local proposal = Conversation.proposal(profiles[asker], asker, context)
    if not proposal or proposal.urge < ASK_THRESHOLD or proposal.tired then return nil end
    if answerOrigin == "autonomy" and (type(profiles[responder]) ~= "table" or profiles[responder].available ~= true) then return end
    return {
        asker_id = asker, responder_id = responder, motive = proposal.motive, score = proposal.urge,
        request_origin = "autonomy", answer_origin = answerOrigin,
        scope = captureScope(context, facts),
    }
end

function Autonomy.choose(context, facts, profiles)
    if type(context) ~= "table" or type(profiles) ~= "table" then return nil end
    local actor, target = context.actor_id, context.target_id
    if not participantId(actor) or not participantId(target) or actor == target then return nil end
    local first = chooseAsker(context, facts, profiles, actor, target)
    local second = chooseAsker(context, facts, profiles, target, actor)
    if not first then return second end
    if second and (second.score > first.score or (second.score == first.score and second.asker_id < first.asker_id)) then
        return second
    end
    return first
end

function Autonomy.ask(model, context, facts, profiles, appeal)
    local proposal = Autonomy.choose(context, facts, profiles)
    if not proposal then return nil end

    local responder
    if proposal.answer_origin == "autonomy" then responder = profiles[proposal.responder_id] end
    local reply = model:ask(context, proposal.asker_id, profiles[proposal.asker_id], responder, appeal,
        proposal.answer_origin)
    reply.scope, reply.request_origin = proposal.scope, "autonomy"
    if reply.status == "player_reply_required" then
        reply.motive, reply.answer_origin = proposal.motive, "player"
        return reply
    end
    if reply.status ~= "yes" and reply.status ~= "no" and reply.status ~= "hesitate" then return nil end
    reply.answer_origin, reply.decision_origin = "autonomy", "autonomy"
    return reply
end

function Autonomy.allowsRemoval(model, result, context, facts)
    return type(result) == "table" and result.status == "yes" and result.request_origin == "autonomy"
        and result.answer_origin == "autonomy" and currentScope(result.scope, context, facts)
        and Autonomy.canDecide(facts, result.asker_id) and Autonomy.canDecide(facts, result.responder_id)
        and model:allowsRemoval(result, context)
end

return Autonomy
