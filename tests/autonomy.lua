-- SPDX-License-Identifier: GPL-3.0-only
local Autonomy = require("SceneZOIPregnancy.Autonomy")
local Conversation = require("SceneZOIPregnancy.Conversation")

local ACTOR, TARGET, OTHER = "101", "202", "303"

local function context(beat, seconds)
    return {
        instance_id = "host.1", session_id = "session.1", scene_id = "reviewed.coital",
        actor_id = ACTOR, target_id = TARGET, protection = "on", conception_capable = true,
        origin = "manual_picker", beat = beat or "opening", active_seconds = seconds or 0,
    }
end

local function native(controlled)
    return {controlled_id = controlled, participants = {
        [ACTOR] = {autonomy_enabled = true, allow_pregnancy = true},
        [TARGET] = {autonomy_enabled = true, allow_pregnancy = true},
    }}
end

local bold = {available = true, traits = {Cooperator = true, Adventurer = true}, closeness = 2, own_high = true}
local close = {available = true, traits = {Romantic = true, Needy = true}, closeness = 2, touched = true}
local neutral = {available = true, closeness = 1}

do
    local facts = native(ACTOR)
    assert(not Autonomy.canDecide("off", facts, ACTOR) and not Autonomy.canDecide("off", facts, TARGET))
    assert(Autonomy.canDecide("off", facts, TARGET, true) and not Autonomy.canDecide("off", facts, ACTOR, true))
    assert(not Autonomy.canDecide("npc_only", facts, ACTOR) and Autonomy.canDecide("npc_only", facts, TARGET))
    assert(Autonomy.canDecide("full", facts, ACTOR) and Autonomy.canDecide("full", facts, TARGET))
    assert(not Autonomy.canDecide("unknown", facts, TARGET, true))
    facts.participants[TARGET].autonomy_enabled = false
    assert(not Autonomy.canDecide("full", facts, TARGET) and not Autonomy.canDecide("off", facts, TARGET, true))
    assert(not Autonomy.canDecide("full", native(nil), ACTOR) and Autonomy.canDecide("npc_only", native(false), ACTOR))
end

do
    local model, scene, facts = Conversation.new(), context(), native(OTHER)
    local profiles = {[ACTOR] = bold, [TARGET] = close}
    assert(Autonomy.choose(scene, "off", facts, profiles) == nil)
    local choice = Autonomy.choose(scene, "npc_only", facts, profiles)
    assert(choice.asker_id == TARGET and choice.responder_id == ACTOR and choice.motive == "closeness")
    assert(choice.score == 7 and choice.answer_origin == "autonomy")
    assert(Autonomy.choose(scene, "npc_only", facts, profiles).asker_id == choice.asker_id)
    local reply = Autonomy.ask(model, scene, "npc_only", facts, profiles)
    assert(reply.status == "yes" and reply.attempt == 1 and reply.request_origin == "autonomy")
    assert(reply.answer_origin == "autonomy" and reply.decision_origin == "autonomy")
    assert(Autonomy.allowsRemoval(model, reply, scene, "npc_only", facts))
    assert(not Autonomy.allowsRemoval(model, reply, scene, "full", facts))
    facts.participants[ACTOR].allow_pregnancy = false
    assert(not Autonomy.allowsRemoval(model, reply, scene, "npc_only", facts))
    facts.participants[ACTOR].allow_pregnancy = true
    facts.participants[TARGET].allow_pregnancy = nil
    assert(not Autonomy.allowsRemoval(model, reply, scene, "npc_only", facts))
    facts.participants[TARGET].allow_pregnancy = true
    facts.participants[ACTOR].autonomy_enabled = false
    assert(not Autonomy.allowsRemoval(model, reply, scene, "npc_only", facts))
    facts.participants[ACTOR].autonomy_enabled = true
    facts.manual_override = true
    assert(not Autonomy.allowsRemoval(model, reply, scene, "npc_only", facts))
    assert(not Autonomy.choose(scene, "npc_only", facts, profiles))
    facts.manual_override = false
    facts.controlled_id = "404"
    assert(not Autonomy.allowsRemoval(model, reply, scene, "npc_only", facts))
end

do
    local model, scene, facts = Conversation.new(), context(), native(TARGET)
    local profiles = {[ACTOR] = bold, [TARGET] = close}
    local proposal = Autonomy.ask(model, scene, "npc_only", facts, profiles)
    assert(proposal.status == "player_reply_required" and proposal.attempt == 1)
    assert(proposal.asker_id == ACTOR and proposal.responder_id == TARGET and proposal.answer_origin == "player")
    assert(not Autonomy.ask(model, scene, "npc_only", facts, profiles), "the same beat cannot reserve multiple prompts")
    assert(not Autonomy.playerReply(proposal, scene, "npc_only", facts, ACTOR, true))
    assert(not Autonomy.playerReply(proposal, scene, "full", facts, TARGET, true))
    assert(not Autonomy.playerReply(proposal, context("middle", 4), "npc_only", facts, TARGET, true))
    local replied = Autonomy.playerReply(proposal, scene, "npc_only", facts, TARGET, true)
    assert(replied.status == "yes" and replied.may_remove and replied.decision_origin == "player")
    assert(replied.request_origin == "autonomy" and replied.answer_origin == "player")
    local declined = Autonomy.playerReply(proposal, scene, "npc_only", facts, TARGET, false)
    assert(declined.status == "no" and not declined.may_remove)
    facts.participants[TARGET].allow_pregnancy = false
    local blocked, reason = Autonomy.playerReply(proposal, scene, "npc_only", facts, TARGET, true)
    assert(blocked == nil and reason == "autonomy_blocked")
    assert(Autonomy.playerReply(proposal, scene, "npc_only", facts, TARGET, false).status == "no")
    facts.participants[TARGET].allow_pregnancy = true
    facts.participants[ACTOR].autonomy_enabled = false
    assert(not Autonomy.playerReply(proposal, scene, "npc_only", facts, TARGET, true))
    facts.participants[ACTOR].autonomy_enabled = true
    facts.controlled_id = ACTOR
    assert(not Autonomy.playerReply(proposal, scene, "npc_only", facts, TARGET, true))
    facts.controlled_id = TARGET
    model:cancel("refused")
    assert(not Autonomy.ask(model, context("middle", 4), "npc_only", facts, profiles))

    model:reset()
    local automatic = Autonomy.ask(model, scene, "full", facts, profiles)
    assert(automatic.asker_id == TARGET and automatic.status == "yes" and automatic.answer_origin == "autonomy")
    assert(Autonomy.allowsRemoval(model, automatic, scene, "full", facts))
end

do
    local model, facts = Conversation.new(), native(OTHER)
    local profiles = {[ACTOR] = bold, [TARGET] = neutral}
    local first = Autonomy.ask(model, context(), "npc_only", facts, profiles)
    assert(first.status == "hesitate" and first.attempt == 1)
    assert(not Autonomy.ask(model, context("opening", 40), "npc_only", facts, profiles))
    assert(not Autonomy.ask(model, context("middle", 3.99), "npc_only", facts, profiles))
    local second = Autonomy.ask(model, context("middle", 4), "npc_only", facts, profiles)
    assert(second.status == "hesitate" and second.attempt == 2)
    profiles[TARGET] = {available = true, closeness = 1, worried = true, traits = {["Risk-averse"] = true}}
    local third = Autonomy.ask(model, context("late", 8), "npc_only", facts, profiles)
    assert(third.status == "hesitate" and third.attempt == 3)
    assert(not Autonomy.ask(model, context("late", 120), "npc_only", facts, profiles))
end

do
    local model, scene, facts = Conversation.new(), context(), native(OTHER)
    local cautious = {available = true, traits = {["Risk-averse"] = true}, unfamiliar = true}
    local profiles = {[ACTOR] = bold, [TARGET] = cautious}
    assert(model:ask(scene, ACTOR, bold, cautious).status == "no")
    assert(not Autonomy.ask(model, context("late", 10), "full", facts, {[ACTOR] = bold, [TARGET] = close}))
    facts.participants[TARGET].autonomy_enabled = false
    assert(not Autonomy.choose(scene, "full", facts, profiles), "an unpossessed respondent has no verified native permission")
    facts.participants[TARGET].autonomy_enabled = true
    profiles[ACTOR] = {available = true, traits = {Cooperator = true, Adventurer = true}, tired = true}
    assert(not Autonomy.choose(scene, "full", facts, profiles))
    assert(Autonomy.choose(context("late", 10), "full", facts, profiles).asker_id == ACTOR)
end
