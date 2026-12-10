-- SPDX-License-Identifier: GPL-3.0-only
local Conversation = require("SceneZOIPregnancy.Conversation")

local ACTOR, TARGET = "101", "202"

local function context(beat, seconds)
    return {
        instance_id = "host.1",
        session_id = "session.1",
        scene_id = "scene.1",
        actor_id = ACTOR,
        target_id = TARGET,
        protection = "on",
        beat = beat or "opening",
        active_seconds = seconds or 0,
        conception_capable = true,
    }
end

local trying = {available = true, intent = "trying", family_context = true, closeness = 2, positive = true}
local adventurous = {
    available = true,
    traits = {Cooperator = true, Adventurer = true},
    closeness = 2,
    own_high = true,
    positive = true,
}
local cautious = {available = true, intent = "avoiding", traits = {["Risk-averse"] = true}}
local needsReassurance = {available = true, closeness = 1}

do
    local calm = {available = true, positive = true}
    assert(Conversation.proposal(calm, ACTOR, context("late", 6)).motive ~= "swept_up",
        "A late stage by itself does not make the speaker impulsive")
    calm.own_high = true
    assert(Conversation.proposal(calm, ACTOR, context("late", 6)).motive == "swept_up")
end

do
    local newParent = {available = true, family_context = true, closeness = 2}
    local scene = context()
    local proposal = Conversation.proposal(newParent, ACTOR, scene)
    assert(proposal.motive == "conceive_now" and proposal.urge >= 5)
    newParent.traits = {Adventurer = true, Cooperator = true}
    newParent.own_high = true
    assert(Conversation.proposal(newParent, ACTOR, scene).motive == "thrill")
    scene.conception_capable = false
    assert(Conversation.proposal(newParent, ACTOR, scene).motive ~= "conceive_now")
end

do
    local scene = context()
    local partner = {available = true, closeness = 1, traits = {Romantic = true}}
    assert(Conversation.proposal(partner, ACTOR, scene).urge == 4)
    partner.committed = true
    local close = Conversation.proposal(partner, ACTOR, scene)
    assert(close.motive == "closeness" and close.urge == 5)
    partner.closeness = 0
    assert(Conversation.proposal(partner, ACTOR, scene).urge == 3, "Commitment needs a close relationship to add to the motive")

    local prospectiveParent = {available = true, family_context = true, closeness = 2}
    assert(Conversation.proposal(prospectiveParent, ACTOR, scene).urge == 5)
    prospectiveParent.committed = true
    local wantsChild = Conversation.proposal(prospectiveParent, ACTOR, scene)
    assert(wantsChild.motive == "conceive_now" and wantsChild.urge == 6)
    prospectiveParent.family_context = false
    assert(Conversation.proposal(prospectiveParent, ACTOR, scene).motive == "closeness",
        "Marriage alone never creates a wish for a child")
end

do
    local scene = context()
    local turnedOff = Conversation.reactToRemoval(scene, ACTOR, trying, adventurous)
    assert(turnedOff.status == "yes" and turnedOff.asker_id == ACTOR and turnedOff.responder_id == TARGET)
    assert(turnedOff.asker_motive == nil and turnedOff.responder_motive == "thrill" and not turnedOff.may_remove)
    turnedOff = Conversation.reactToRemoval(scene, TARGET, trying, cautious)
    assert(turnedOff.status == "no" and turnedOff.responder_id == ACTOR and turnedOff.reason == "avoiding")
    turnedOff = Conversation.reactToRemoval(scene, ACTOR, trying, nil)
    assert(turnedOff.status == "hesitate" and turnedOff.reason == "unknown_response" and not turnedOff.may_remove)
    assert(Conversation.reactToRemoval(scene, "303", trying, adventurous).status == "unavailable")
end

do
    local model = Conversation.new()
    local scene = context()
    local result = model:ask(scene, ACTOR, trying, adventurous)
    assert(result.asker_id == ACTOR and result.responder_id == TARGET and result.attempt == 1)
    assert(result.status == "yes" and result.reason == "thrill" and result.may_remove and not result.hesitant)
    assert(result.asker_motive == "conceive_now" and result.responder_motive == "thrill" and result.reply_score == 7)
    assert(model:allowsRemoval(result, scene))
    assert(not model:allowsRemoval({status = "yes", may_remove = true}, scene))
    assert(not model:allowsRemoval(result, context("middle", 4)))
    assert(model:ask(scene, ACTOR, trying, cautious).reason == "agreement")
end

do
    local model, scene = Conversation.new(), context()
    local pending = model:ask(scene, ACTOR, trying, cautious, nil, "player")
    pending.scope = {controlled_id = TARGET}
    assert(not model:answerPlayer(scene, pending, "yes", cautious))
    assert(not model:answerPlayer(context("middle", 4), pending, true, cautious))
    local stale = context()
    stale.session_id = "session.2"
    assert(not model:answerPlayer(stale, pending, true, cautious))
    local accepted = assert(model:answerPlayer(scene, pending, true, cautious))
    assert(accepted.status == "yes" and accepted.hesitant and accepted.may_remove)
    assert(accepted.asker_motive == "conceive_now" and accepted.reply_score <= 0)
    assert(accepted.request_origin == "autonomy" and accepted.answer_origin == "player"
        and accepted.decision_origin == "player" and accepted.player_answer and accepted.scope == pending.scope)
    assert(model:allowsRemoval(accepted, scene) and not model:answerPlayer(scene, pending, false, cautious))
end

do
    local model, scene = Conversation.new(), context()
    local dismissed = model:ask(scene, ACTOR, trying, adventurous, nil, "player")
    model:releasePlayerRequest(dismissed)
    local pending = model:ask(scene, ACTOR, trying, adventurous, nil, "player")
    assert(not model:answerPlayer(scene, dismissed, true, adventurous))
    local refused = assert(model:answerPlayer(scene, pending, false, adventurous))
    assert(refused.status == "no" and not refused.hesitant and not refused.may_remove and refused.reply_score == 7)
    assert(not model:allowsRemoval(refused, scene))
    assert(model:ask(context("middle", 4), ACTOR, trying, adventurous).reason == "refused")
end

do
    local model = Conversation.new()
    local scene = context()
    scene.conception_capable = false
    local result = model:ask(scene, TARGET, trying, cautious)
    assert(result.asker_id == TARGET and result.responder_id == ACTOR)
    assert(result.asker_motive ~= "conceive_now" and result.status == "no" and result.reason == "avoiding")
    assert(not result.may_remove and not model:allowsRemoval(result, scene))
    local followUp = model:ask(context("middle", 4), ACTOR, trying, adventurous, "reassure")
    assert(followUp.status == "closed" and followUp.reason == "refused" and followUp.attempt == 1)
end

do
    local model = Conversation.new()
    local scene = context()
    local sensations = {available = true, traits = {Adventurer = true, Flirt = true}}
    local result = model:ask(scene, TARGET, sensations, needsReassurance)
    assert(result.asker_motive == "sensation" and result.status == "hesitate" and result.reason == "reassurance")
    assert(result.reply_score == 2 and not result.may_remove and not model:allowsRemoval(result, scene))
    assert(model:ask(context("opening", 10), TARGET, sensations, adventurous).status == "too_soon")
    assert(model:ask(context("middle", 3.99), TARGET, sensations, adventurous).status == "too_soon")

    local later = context("middle", 4)
    local answer = model:ask(later, TARGET, sensations, needsReassurance, "reassure")
    assert(answer.status == "yes" and answer.hesitant and answer.reply_score == 3 and answer.attempt == 2)
    assert(model:allowsRemoval(answer, later))
    model:cancel("manual_protection_changed")
    assert(not model:allowsRemoval(answer, later))
end

do
    local model = Conversation.new()
    for index, beat in ipairs({"opening", "middle", "late"}) do
        local asker = index == 2 and TARGET or ACTOR
        local result = model:ask(context(beat, (index - 1) * 4), asker, trying, nil)
        assert(result.status == "hesitate" and result.reason == "unknown_response" and result.attempt == index)
        assert(not result.may_remove)
    end
    local capped = model:ask(context("late", 99), ACTOR, trying, adventurous)
    assert(capped.status == "closed" and capped.reason == "approaches_exhausted" and capped.attempt == 3)
end

do
    local model = Conversation.new()
    local scene = context()
    assert(model:ask(scene, "303", trying, adventurous).status == "unavailable")
    local result = model:ask(scene, ACTOR, trying, adventurous)
    assert(result.attempt == 1 and result.status == "yes")
    local off = context()
    off.protection = "off"
    assert(model:ask(off, ACTOR, trying, adventurous).status == "unavailable")
    assert(not model:allowsRemoval(result, scene))

    local nextSession = context()
    nextSession.session_id = "session.2"
    assert(model:ask(nextSession, ACTOR, trying, needsReassurance).status == "hesitate")
    local nextScene = context("middle", 4)
    nextScene.session_id, nextScene.scene_id = "session.2", "scene.2"
    local invalidated = model:ask(nextScene, ACTOR, trying, adventurous)
    assert(invalidated.status == "closed" and invalidated.reason == "scene_invalidated")
    model:reset()
    assert(model:ask(nextScene, ACTOR, trying, adventurous).status == "yes")
end

do
    local model = Conversation.new()
    local tired = {available = true, traits = {Artist = true}, closeness = 2, tired = true, positive = true}
    local first = model:ask(context(), ACTOR, trying, tired)
    assert(first.status == "hesitate" and first.reason == "fatigue")
    local later = model:ask(context("late", 4), ACTOR, trying, tired)
    assert(later.status == "yes" and later.responder_motive == "swept_up")

    model:reset()
    local invalid = context("opening", math.huge)
    assert(model:ask(invalid, ACTOR, trying, adventurous).status == "unavailable")
    local valid = model:ask(context(), ACTOR, {}, {available = false, closeness = 2, intent = "trying"})
    assert(valid.status == "hesitate" and valid.asker_motive == nil and valid.responder_motive == nil)
end
