-- SPDX-License-Identifier: GPL-3.0-only
local Consequences = require("SceneZOIPregnancy.Consequences")
local Conversation = require("SceneZOIPregnancy.Conversation")

local ASKER, PARTNER = "101", "202"
assert(Consequences.doseReaction({available=true, parenting=true}) == "DoseRegret")
assert(Consequences.doseReaction({available=true, parenting=true, worried=true}) == "DoseMixed")
assert(Consequences.doseReaction({available=true, traits={["Risk-averse"]=true}}) == "DoseRelief")
assert(Consequences.doseReaction({available=true, traits={Adventurer=true}}) == "DoseReflect")
assert(Consequences.doseReaction({available=true}) == nil)
assert(Consequences.doseReaction(nil) == nil)
local requester = {available = true, closeness = 2, traits = {Romantic = true}}
local cautious = {available = true, traits = {["Risk-averse"] = true}, unfamiliar = true}

local function ask(beat, asker, partner)
    return Conversation.new():ask({
        instance_id = "host.1", session_id = "session.1", scene_id = "scene.1",
        actor_id = ASKER, target_id = PARTNER, beat = beat, active_seconds = 0, protection = "on",
    }, ASKER, asker, partner)
end

do
    local latePartner = {
        available = true, closeness = 1, traits = {Romantic = true, Needy = true, ["Risk-averse"] = true},
    }
    local agreement = ask("late", requester, latePartner)
    assert(agreement.status == "yes" and agreement.hesitant)
    local facts = {
        beat = "late", cleanup_succeeded = true, minutes_since_cleanup = 10,
        responder_at_decision = latePartner, responder_now = {available = true, own_high = false},
    }
    assert(Consequences.regret(agreement, facts) == nil)
    facts.removal_committed = true
    facts.minutes_since_cleanup = 9.99
    assert(Consequences.regret(agreement, facts) == nil)
    facts.minutes_since_cleanup = math.huge
    assert(Consequences.regret(agreement, facts) == nil)
    facts.minutes_since_cleanup = 10
    local result = Consequences.regret(agreement, facts)
    assert(result.participant_id == PARTNER and result.reaction == "second_thoughts" and result.score == 5)
    assert(Consequences.relationship(agreement, facts) == nil)

    facts.cleanup_succeeded = false
    assert(Consequences.regret(agreement, facts) == nil)
    facts.cleanup_succeeded = true
    facts.responder_now.available = false
    assert(Consequences.regret(agreement, facts) == nil)
end

do
    local openPartner = {available = true, closeness = 1, traits = {Romantic = true, Needy = true}}
    local agreement = ask("opening", requester, openPartner)
    assert(agreement.status == "yes" and agreement.hesitant)
    local facts = {
        removal_committed = true, cleanup_succeeded = true, minutes_since_cleanup = 30,
        responder_at_decision = openPartner, responder_now = {available = true, own_high = false},
    }
    assert(Consequences.regret(agreement, facts) == nil)
    facts.responder_now.worried = true
    assert(Consequences.regret(agreement, facts).score == 4)
    facts.responder_now.positive = true
    assert(Consequences.regret(agreement, facts) == nil)
    facts.responder_now.positive = false
    local firmAgreement = ask("late", requester, requester)
    assert(firmAgreement.status == "yes" and not firmAgreement.hesitant)
    assert(Consequences.regret(firmAgreement, facts) == nil)
end

do
    local refusal = ask("opening", requester, cautious)
    assert(refusal.status == "no" and refusal.asker_motive == "closeness")
    local facts = {cleanup_succeeded = true, asker_at_decision = requester}
    assert(Consequences.relationship(refusal, facts) == nil)
    facts.refusal_shared = true
    local result = Consequences.relationship(refusal, facts)
    assert(result.actor_id == ASKER and result.target_id == PARTNER and result.stat == "Romance")
    assert(result.reason == "refusal_stung" and result.delta == -2)

    facts.reassurance = {concern_expressed = true, offered = true, accepted = false}
    assert(Consequences.relationship(refusal, facts).delta == -2)
    facts.reassurance.accepted = true
    result = Consequences.relationship(refusal, facts)
    assert(result.reason == "reassured" and result.delta == 2)
    facts.cleanup_succeeded = false
    assert(Consequences.relationship(refusal, facts) == nil)
end

do
    local lightlyAttached = {available = true, closeness = 1, traits = {Romantic = true}}
    local refusal = ask("opening", lightlyAttached, cautious)
    local facts = {cleanup_succeeded = true, refusal_shared = true, asker_at_decision = lightlyAttached}
    assert(refusal.status == "no" and refusal.asker_motive == "closeness")
    assert(Consequences.relationship(refusal, facts) == nil)
    facts.reassurance = {concern_expressed = false, offered = true, accepted = true}
    assert(Consequences.relationship(refusal, facts) == nil)
    facts.reassurance.concern_expressed = true
    local hesitation = ask("opening", lightlyAttached, {available = true, closeness = 1})
    assert(hesitation.status == "hesitate")
    assert(Consequences.relationship(hesitation, facts).delta == 2)
    hesitation.responder_id = ASKER
    assert(Consequences.relationship(hesitation, facts) == nil)
end

do
    local spouse = {available = true, closeness = 1, committed = true, relationship_stat = "Family",
        traits = {Romantic = true}}
    local refusal = ask("opening", spouse, cautious)
    local facts = {cleanup_succeeded = true, refusal_shared = true, asker_at_decision = spouse}
    local effect = Consequences.relationship(refusal, facts)
    assert(effect and effect.stat == "Family" and effect.delta == -2 and effect.reason == "refusal_stung",
        "Relationship fallout uses the same closeness motive and the spouse's Family stat")
    facts.reassurance = {concern_expressed = true, offered = true, accepted = true}
    effect = Consequences.relationship(refusal, facts)
    assert(effect.stat == "Family" and effect.delta == 2 and effect.reason == "reassured")
end
