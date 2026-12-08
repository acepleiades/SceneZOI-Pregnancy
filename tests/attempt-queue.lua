-- SPDX-License-Identifier: GPL-3.0-only
local AttemptQueue = require("SceneZOIPregnancy.AttemptQueue")
local Json = require("SceneZOIAddon.Json")

local HOST, SESSION = "host.1", "session.1"
local ACTOR, TARGET = "101", "202"

local function finishEvent()
    return {
        name = "session_ended",
        phase = "ended",
        session_id = SESSION,
        event_index = 9,
        result_facts = {
            cleanup_complete = true,
            cleanup_code = "ok",
            stop_reason = "ok",
            stop_origin = {source = "framework"},
        },
    }
end

local function candidate()
    return {
        status = "unprotected_candidate",
        instance_id = HOST,
        session_id = SESSION,
        actor_id = ACTOR,
        target_id = TARGET,
        completion_index = 1,
    }, {
        name = "task_completed",
        session_id = SESSION,
        participant_id = ACTOR,
        event_index = 3,
    }
end

local function fixture(allowWrite)
    local calls = {inspections = 0, rolls = 0, starts = {}, reports = {}}
    local options = {
        inspect = function(_, _, origin)
            assert(origin == "player")
            calls.inspections = calls.inspections + 1
            return {status = calls.eligibility or "eligible"}
        end,
        roll = function()
            calls.rolls = calls.rolls + 1
            if calls.draw then return calls.draw() end
            return 0.05
        end,
        report = function(kind, result)
            calls.reports[#calls.reports + 1] = {kind = kind, result = result}
        end,
    }
    if allowWrite then
        options.begin = function(actor, target, origin, attempt)
            assert(origin == "player" and actor == attempt.actor_id and target == attempt.target_id)
            calls.starts[#calls.starts + 1] = attempt
            if calls.failStart then error("injected native failure") end
            return {status = "started"}
        end
    end
    return AttemptQueue.new(options), calls
end

local function reported(calls, kind, status)
    local record = assert(calls.reports[#calls.reports], "expected a report")
    assert(record.kind == kind, record.kind)
    assert(record.result.status == status, record.result.status)
    return record.result
end

do
    local queue, calls = fixture(false)
    queue:observe(candidate())
    queue:observe(candidate())
    local evaluated = reported(calls, "attempt_evaluated", "pending_cleanup")
    assert(evaluated.draw == 0.05 and evaluated.event_index == 3)
    assert(calls.inspections == 1 and calls.rolls == 1 and #calls.reports == 1 and #calls.starts == 0)

    queue:finish(finishEvent(), HOST)
    local result = reported(calls, "attempt_resolved", "would_start")
    assert(result.actor_id == ACTOR and result.target_id == TARGET and result.completion_index == 1)
    assert(result.session_id == SESSION and result.instance_id == HOST)
    queue:finish(finishEvent(), HOST)
    queue:observe(candidate())
    assert(calls.inspections == 2 and calls.rolls == 1 and #calls.reports == 2 and #calls.starts == 0)
end

do
    local queue, calls = fixture(true)
    for _, status in ipairs({"protected", "unknown_protection", "unreviewed_finish"}) do
        local decision, event = candidate()
        decision.status = status
        queue:observe(decision, event)
    end

    local function invalid(change)
        local decision, event = candidate()
        change(decision, event)
        queue:observe(decision, event)
    end
    invalid(function(decision) decision.actor_id = "invalid" end)
    invalid(function(decision) decision.target_id = decision.actor_id end)
    invalid(function(decision) decision.completion_index = 1.5 end)
    invalid(function(decision) decision.instance_id = "" end)
    invalid(function(_, event) event.event_index = nil end)
    invalid(function(_, event) event.name = "node_entered" end)
    invalid(function(_, event) event.instance_id = "another.host" end)
    invalid(function(_, event) event.participant_id = TARGET end)
    assert(calls.inspections == 0 and calls.rolls == 0 and #calls.reports == 0)

    local decision, event = candidate()
    event.addon_id = "other.addon"
    queue:observe(decision, event)
    reported(calls, "attempt_evaluated", "origin_unverified")
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    assert(calls.inspections == 0 and calls.rolls == 0 and #calls.reports == 1 and #calls.starts == 0)
end

do
    local queue, calls = fixture(true)
    calls.eligibility = "already_pregnant"
    queue:observe(candidate())
    assert(reported(calls, "attempt_evaluated", "eligibility_rejected").eligibility.status == "already_pregnant")
    calls.eligibility = nil
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    assert(calls.rolls == 0 and #calls.starts == 0 and #calls.reports == 1)
end

do
    local queue, calls = fixture(true)
    calls.draw = function() return 0.10 end
    queue:observe(candidate())
    assert(reported(calls, "attempt_evaluated", "roll_missed").draw == 0.10)
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    assert(calls.inspections == 1 and calls.rolls == 1 and #calls.starts == 0 and #calls.reports == 1)
end

for _, draw in ipairs({false, -0.1, 1, math.huge, 0 / 0}) do
    local queue, calls = fixture(true)
    calls.draw = function() return draw end
    queue:observe(candidate())
    assert(reported(calls, "attempt_evaluated", "invalid_draw").draw == nil)
    queue:finish(finishEvent(), HOST)
    assert(#calls.starts == 0)
end

do
    local function reject(change)
        local queue, calls = fixture(true)
        queue:observe(candidate())
        local ending = finishEvent()
        change(ending)
        queue:finish(ending, HOST)
        reported(calls, "attempt_resolved", "cleanup_rejected")
        queue:finish(finishEvent(), HOST)
        queue:observe(candidate())
        assert(calls.inspections == 1 and #calls.reports == 2 and #calls.starts == 0)
    end
    reject(function(ending) ending.phase = "exiting" end)
    reject(function(ending) ending.addon_id = "other.addon" end)
    reject(function(ending) ending.result_facts = nil end)
    reject(function(ending) ending.result_facts.cleanup_complete = 1 end)
    reject(function(ending) ending.result_facts.stop_reason = "runtime_error" end)
    reject(function(ending) ending.result_facts.cleanup_code = "restore_timeout" end)
    reject(function(ending) ending.result_facts.stop_origin = {source = "user"} end)
    reject(function(ending) ending.event_index = 2 end)
    reject(function(ending) ending.event_index = 3 end)
    reject(function(ending) ending.event_index = nil end)
end

do
    local queue, calls = fixture(true)
    queue:observe(candidate())
    queue:finish(finishEvent(), "other.host")
    local wrongSession = finishEvent()
    wrongSession.session_id = "session.2"
    queue:finish(wrongSession, HOST)
    local nonTerminal = finishEvent()
    nonTerminal.name = "session_ending"
    queue:finish(nonTerminal, HOST)
    assert(#calls.starts == 0 and #calls.reports == 1)

    queue:reset()
    queue:finish(finishEvent(), HOST)
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    assert(calls.rolls == 1 and calls.inspections == 1)
    assert(#calls.starts == 0 and #calls.reports == 1)
end

do
    local queue, calls = fixture(true)
    queue:observe(candidate())
    calls.eligibility = "participant_unavailable"
    queue:finish(finishEvent(), HOST)
    local result = reported(calls, "attempt_resolved", "eligibility_rejected")
    assert(result.eligibility.status == "participant_unavailable" and #calls.starts == 0)
end

do
    local queue, calls = fixture(true)
    queue:observe(candidate())
    local later, laterEvent = candidate()
    later.completion_index, laterEvent.event_index = 2, 4
    queue:observe(later, laterEvent)
    local second, secondEvent = candidate()
    second.target_id, secondEvent.event_index = "303", 5
    queue:observe(second, secondEvent)
    assert(#calls.starts == 0 and calls.inspections == 3)

    queue:finish(finishEvent(), HOST)
    assert(#calls.starts == 2 and calls.inspections == 5)
    assert(calls.starts[1].target_id == TARGET and calls.starts[1].completion_index == 1)
    assert(calls.starts[2].target_id == "303")
    assert(calls.reports[4].result.status == "started" and calls.reports[4].result.handoff.status == "started")
    assert(calls.reports[5].result.status == "superseded")
    reported(calls, "attempt_resolved", "started")
end

do
    local queue, calls = fixture(true)
    calls.failStart = true
    queue:observe(candidate())
    local later, laterEvent = candidate()
    later.completion_index, laterEvent.event_index = 2, 4
    queue:observe(later, laterEvent)
    queue:finish(finishEvent(), HOST)
    queue:finish(finishEvent(), HOST)
    assert(#calls.starts == 1 and calls.reports[3].result.status == "start_unconfirmed")
    reported(calls, "attempt_resolved", "superseded")
end

do
    local queue, firstRun = fixture(true)
    queue:observe(candidate())
    local beforeExit = Json.encode(queue:snapshot())
    queue:finish(finishEvent(), HOST)
    assert(firstRun.rolls == 1 and #firstRun.starts == 1)
    local afterExit = Json.encode(queue:snapshot())

    for _, branch in ipairs({beforeExit, afterExit, beforeExit}) do
        local loaded, calls = fixture(true)
        assert(loaded:restore(Json.decode(branch)))
        loaded:observe(candidate())
        loaded:finish(finishEvent(), HOST)
        assert(calls.rolls == 0 and calls.inspections == 0 and #calls.starts == 0)
    end

    local loaded, calls = fixture(true)
    assert(not loaded:restore(nil))
    loaded:observe(candidate())
    loaded:finish(finishEvent(), HOST)
    reported(calls, "attempt_evaluated", "journal_unavailable")
    assert(calls.rolls == 0 and calls.inspections == 0 and #calls.starts == 0)
end

print("Pregnancy attempt queue tests passed")
