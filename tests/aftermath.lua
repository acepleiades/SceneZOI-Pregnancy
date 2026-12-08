-- SPDX-License-Identifier: GPL-3.0-only
local Aftermath = require("SceneZOIPregnancy.Aftermath")

local host, actor, target = "host.1", "101", "202"
local context = {instance_id = host, session_id = "session.1", origin = "manual_picker", beat = "middle"}
local ending = {
    session_id = context.session_id, phase = "ended",
    start_origin = {source = "manual_picker", operation = "start", background = false, planned = false, initiator_id = actor},
    result_facts = {cleanup_complete = true, cleanup_code = "ok", stop_reason = "ok", stop_origin = {source = "framework"}},
}

local now, effects = 0, {}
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

test:exchanged(context, no, asker, responder)
test:reassured(context, no, true)
test:finish(ending, host)
assert(#effects == 3 and effects[3][2].delta == 2)

test:exchanged(context, no, asker, responder)
ending.result_facts.stop_reason = "saving"
test:finish(ending, host)
assert(#effects == 3, "interrupted cleanup must not settle the exchange")
