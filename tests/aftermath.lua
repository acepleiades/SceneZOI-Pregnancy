-- SPDX-License-Identifier: GPL-3.0-only
local Aftermath = require("SceneZOIPregnancy.Aftermath")

local host, actor, target = "host.1", "101", "202"
local context = {instance_id = host, session_id = "session.1", origin = "manual_picker", beat = "middle",
    actor_id = actor, target_id = target}
local ending = {
    session_id = context.session_id, phase = "ended",
    start_origin = {source = "manual_picker", operation = "start", background = false, planned = false, initiator_id = actor},
    result_facts = {cleanup_complete = true, cleanup_code = "ok", stop_reason = "ok", stop_origin = {source = "framework"}},
}

local now, effects, memories = 0, {}, {}
local test = Aftermath.new({
    minutes = function() return now end,
    profile = function(who, other)
        assert(who == target and other == actor)
        return {available = true, worried = true, own_high = false}
    end,
    mood = function(effect, other)
        assert(effect.participant_id == target and other == actor)
        return {status = "applied"}
    end,
    relationship = function(effect)
        assert(effect.actor_id == actor and effect.target_id == target)
        return {status = "applied"}
    end,
    remember = function(who, other, kind)
        memories[#memories + 1] = {owner = who, other = other, kind = kind}
    end,
    report = function(kind, row)
        assert(row.native.status == "applied")
        effects[#effects + 1] = {kind, row.effect}
    end,
})
local yes = {status = "yes", hesitant = true, asker_id = actor, responder_id = target}
local no = {status = "no", asker_id = actor, responder_id = target, asker_motive = "closeness"}
local asker = {available = true, traits = {Romantic = true}, closeness = 2}
local responder = {available = true, own_high = true}

test:exchanged(context, yes, asker, responder)
test:finish(ending, host)
now = 20
test:tick()
assert(#effects == 0, "agreement without confirmed removal has no regret")
assert(#memories == 0, "A discussion without committed removal has no shared decision to record")

test:exchanged(context, yes, asker, responder)
test:confirmed(context, yes)
test:finish(ending, host)
test:finish(ending, host)
now = 29
test:tick()
assert(#effects == 0)
now = 30
test:tick()
test:tick()
assert(#effects == 1 and effects[1][1] == "protection_regret" and effects[1][2].reaction == "second_thoughts")
assert(#memories == 3 and memories[1].kind == "neutral_agreement_asker"
    and memories[2].kind == "neutral_agreement_responder")
assert(memories[1].owner == actor and memories[2].owner == target)
assert(memories[3].owner == target and memories[3].kind == "regret")

test:exchanged(context, yes, asker, responder)
test:confirmed(context, yes)
test:finish(ending, host)
test:reset()
now = 50
test:tick()
assert(#effects == 1, "a new world must not inherit earlier delayed reactions")

test:exchanged(context, no, asker, responder)
test:finish(ending, "other.host")
assert(#effects == 1)
test:finish(ending, host)
test:finish(ending, host)
assert(#effects == 2 and effects[2][1] == "protection_relationship" and effects[2][2].delta == -2)

local manual = {status = "hesitate", asker_id = actor, responder_id = target, decision_origin = "player"}
test:exchanged(context, manual, asker, responder)
assert(not test:restorationReply(context, actor), "A distant partner does not treat the switch as a shared reassurance")
test:exchanged(context, manual, asker, {available = true, closeness = 1})
assert(not test:restorationReply(context, target), "Another player choice cannot promise how the original decision-maker feels")
local speaker, finishReply = test:restorationReply(context, actor)
assert(speaker == target)
finishReply(false)
assert(#effects == 2, "Interrupted dialogue does not settle a reassurance")
finishReply(true)
test:finish(ending, host)
assert(#effects == 3 and effects[3][2].delta == 2)

test:exchanged(context, no, asker, responder)
ending.result_facts.stop_reason = "saving"
test:finish(ending, host)
assert(#effects == 3, "interrupted cleanup must not settle the exchange")

local planned = {status = "yes", asker_id = actor, responder_id = target, asker_motive = "conceive_now"}
ending.result_facts.stop_reason = "ok"
test:exchanged(context, planned, asker, responder, {motive="conceive_now", mutualConception=true})
test:confirmed(context, planned)
test:finish(ending, host)
assert(memories[#memories - 1].kind == "mutual_conception" and memories[#memories].kind == "mutual_conception")

test:exchanged(context, no, asker, responder, {endEncounter=actor})
ending.result_facts = {cleanup_complete=true, cleanup_code="addon_requested", stop_reason="addon_requested",
    stop_origin={addon_id="scenezoi.pregnancy", reason="protection_disagreement"}}
test:finish(ending, host)
assert(memories[#memories - 1].kind == "walkout_self" and memories[#memories].kind == "walkout_partner")

local third = "303"
local secondContext = {instance_id=host,session_id=context.session_id,origin="manual_picker",actor_id=actor,target_id=third}
local secondDecision = {status="yes",asker_id=third,responder_id=actor,decision_origin="player"}
test:exchanged(context, planned, asker, responder, {mutualConception=true})
test:confirmed(context, planned)
test:exchanged(secondContext, secondDecision, responder, asker, {})
test:confirmed(secondContext, secondDecision)
local before = #memories
ending.result_facts = {cleanup_complete=true,cleanup_code="ok",stop_reason="ok",stop_origin={source="framework"}}
test:finish(ending,host)
local recipients = {}
for i=before+1,#memories do
    local m=memories[i]
    recipients[m.owner..":"..m.other]=m.kind
end
assert(#memories==before+4)
assert(recipients[actor..":"..target]=="mutual_conception" and recipients[target..":"..actor]=="mutual_conception")
assert(recipients[third..":"..actor]=="manual_agreement_asker" and recipients[actor..":"..third]=="manual_agreement_responder")
