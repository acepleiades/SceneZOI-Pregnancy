-- SPDX-License-Identifier: GPL-3.0-only
local AttemptQueue = require("SceneZOIPregnancy.AttemptQueue")
local Json = require("SceneZOIAddon.Json")

local HOST, SESSION = "host.1", "session.1"
local ACTOR, TARGET = "101", "202"
local MANUAL = {source = "manual_picker", operation = "start", background = false, planned = false, initiator_id = ACTOR}

local function finishEvent()
    return {
        name = "session_ended",
        phase = "ended",
        start_origin = MANUAL,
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
        start_origin = MANUAL,
        session_id = SESSION,
        participant_id = ACTOR,
        event_index = 3,
    }
end

local function fixture(allowWrite, authorize, onJournalChanged)
    local calls = {inspections = 0, rolls = 0, starts = {}, reports = {}, authorizations = 0}
    local options = {
        onJournalChanged = onJournalChanged,
        inspect = function(_, _, origin, attempt, beforeCleanup)
            assert(origin == (calls.nativeOrigin or "player"))
            if calls.inspectAttempt then calls.inspectAttempt(attempt, beforeCleanup) end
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
            assert(origin == (calls.nativeOrigin or "player") and actor == attempt.actor_id and target == attempt.target_id)
            calls.starts[#calls.starts + 1] = attempt
            if calls.failStart then error("injected native failure") end
            return {status = "started"}
        end
    end
    if authorize then
        options.authorizeHandoff = function(attempt, snapshot, complete)
            calls.authorizations = calls.authorizations + 1
            return authorize(calls, attempt, snapshot, complete)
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

local function planned(event, origin)
    event.addon_id = "hzoi.gameplay"
    event.start_origin = {source = "addon", operation = "start_autonomous_scene", background = true,
        planned = true, initiator_id = ACTOR}
    event.addon_context = {["hzoi.gameplay"] = {version = 1, invitation_origin = origin, initiator_id = ACTOR}}
    return event
end

for _, invite in ipairs({"npc", "player"}) do
    local queue, calls = fixture(true)
    calls.nativeOrigin = "autonomy"
    local decision, event = candidate()
    decision.status = "autonomous_unprotected"
    local phases = {}
    calls.inspectAttempt = function(attempt, beforeCleanup)
        assert(attempt.automated[1] == TARGET)
        phases[#phases + 1] = beforeCleanup and "exposure" or "cleanup"
    end
    queue:observe(decision, planned(event, invite), {TARGET})
    assert(reported(calls, "attempt_evaluated", "pending_cleanup").native_origin == "autonomy")
    queue:finish(planned(finishEvent(), invite), HOST)
    assert(reported(calls, "attempt_resolved", "started").origin == "hzoi_" .. invite)
    assert(table.concat(phases, ",") == "exposure,cleanup" and #calls.starts == 1)
end

do
    local queue, calls = fixture(true)
    local decision, event = candidate()
    decision.status = "autonomous_unprotected"
    queue:observe(decision, planned(event, "npc"))
    reported(calls, "attempt_evaluated", "origin_unverified")
    assert(calls.inspections == 0 and calls.rolls == 0 and #calls.starts == 0)
end

do
    local queue, calls = fixture(true)
    local decision, event = candidate()
    decision.status = "player_approved_unprotected"
    queue:observe(decision, planned(event, "npc"))
    assert(reported(calls, "attempt_evaluated", "pending_cleanup").native_origin == "player")
    queue:finish(planned(finishEvent(), "npc"), HOST)
    assert(reported(calls, "attempt_resolved", "started").origin == "hzoi_npc")
    assert(#calls.starts == 1 and calls.starts[1].automated == nil)
end

do
    local queue, calls = fixture(false)
    local decision, start = candidate()
    queue:observe(decision, planned(start, "player"))
    reported(calls, "attempt_evaluated", "pending_cleanup")
    queue:finish(planned(finishEvent(), "player"), HOST)
    reported(calls, "attempt_resolved", "would_start")
end

do
    local queue, calls = fixture(true)
    local decision, event = candidate()
    decision.status = "auto_rule_unprotected"
    decision.auto_rule_owner, decision.auto_rule_id = "effects", "reckless"
    calls.nativeOrigin = "autonomy"
    calls.eligibility = "autonomy_disabled"
    queue:observe(decision, planned(event, "npc"))
    assert(reported(calls, "attempt_evaluated", "eligibility_rejected").eligibility.status == "autonomy_disabled")
    assert(calls.rolls == 0 and #calls.starts == 0)
end

for _, invalidate in ipairs({
    function(d) d.auto_rule_owner = nil end,
    function(d) d.auto_rule_id = "" end,
    function(_, event) event.addon_id = "other.addon" end,
}) do
    local queue, calls = fixture(true)
    local decision, event = candidate()
    decision.status = "auto_rule_unprotected"
    decision.auto_rule_owner, decision.auto_rule_id = "effects", "reckless"
    invalidate(decision, planned(event, "npc"))
    queue:observe(decision, event)
    reported(calls, "attempt_evaluated", "origin_unverified")
    assert(calls.inspections == 0 and calls.rolls == 0)
end

for _, invalidate in ipairs({
    function(event) planned(event, "npc") end,
    function(event) planned(event, "player").addon_id = "other.addon" end,
    function(event) planned(event, "player").addon_context["hzoi.gameplay"].initiator_id = TARGET end,
    function(event) planned(event, "player").addon_context = nil end,
}) do
    local changes = 0
    local queue, calls = fixture(true, nil, function() changes = changes + 1 end)
    local decision, event = candidate()
    invalidate(event)
    queue:observe(decision, event)
    reported(calls, "attempt_evaluated", "origin_unverified")
    queue:observe(decision, event)
    assert(calls.inspections == 0 and calls.rolls == 0 and #calls.reports == 1)
    assert(changes == 0 and #queue:snapshot().records == 0, "Unverified origins emit only a diagnostic")
end

do
    local queue, calls = fixture(true)
    local decision, event = candidate()
    queue:observe(decision, planned(event, "player"))
    queue:finish(finishEvent(), HOST)
    reported(calls, "attempt_resolved", "cleanup_rejected")
    assert(#calls.starts == 0)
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
    for _, status in ipairs({"protected", "unknown_protection", "unreviewed_finish", "infertile_pair"}) do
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
    for _, case in ipairs({
        {addon = "scenezoi.pregnancy", reason = "protection_disagreement", cleanup = "addon_requested", allowed = true},
        {addon = "wrong.addon", reason = "protection_disagreement", cleanup = "addon_requested"},
        {addon = "scenezoi.pregnancy", reason = "other", cleanup = "addon_requested"},
        {addon = "scenezoi.pregnancy", reason = "protection_disagreement", cleanup = "restore_timeout"},
    }) do
        local queue, calls = fixture(true)
        queue:observe(candidate())
        local ending = finishEvent()
        ending.result_facts.stop_reason = "addon_requested"
        ending.result_facts.cleanup_code = case.cleanup
        ending.result_facts.stop_origin = {addon_id = case.addon, client_id = "verified", reason = case.reason}
        queue:finish(ending, HOST)
        reported(calls, "attempt_resolved", case.allowed and "started" or "cleanup_rejected")
        assert(#calls.starts == (case.allowed and 1 or 0))
    end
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

do
    local full = {version = 1, records = Json.array({})}
    for index = 1, 128 do
        local row = candidate()
        row.status, row.completion_index, row.event_index, row.draw = "roll_missed", index + 1, 3, 0.8
        full.records[index] = row
    end
    local queue, calls = fixture(true)
    assert(queue:restore(full))
    queue:observe(candidate())
    reported(calls, "attempt_evaluated", "journal_full")
    assert(calls.inspections == 0 and calls.rolls == 0)
    assert(Json.encode(queue:snapshot()) == Json.encode(full))

    queue:reset()
    local nextHost = candidate()
    nextHost.instance_id = "host.next"
    local _, event = candidate()
    event.instance_id = nextHost.instance_id
    queue:observe(nextHost, event)
    reported(calls, "attempt_evaluated", "pending_cleanup")
    assert(queue:snapshot().records[1].completion_index == 3, "The oldest obsolete receipt was reclaimed")
    queue:observe(candidate())
    assert(calls.rolls == 1 and #calls.reports == 2, "An old host cannot replay after capacity reclamation")
end

do
    local claimed
    local queue, calls = fixture(true, function(activity, attempt, snapshot)
        assert(activity.inspections == 2 and #activity.starts == 0)
        assert(attempt.actor_id == ACTOR and attempt.target_id == TARGET and attempt.event_index == 3)
        assert(attempt.status == "handoff_claimed" and attempt.draw == 0.05)
        assert(#snapshot.records == 1 and snapshot.records[1].status == "handoff_claimed")
        claimed = Json.encode(snapshot)
        attempt.actor_id = "303"
        snapshot.records[1].status = "bad_snapshot"
        return true
    end)
    queue:observe(candidate())
    assert(calls.authorizations == 0 and #calls.starts == 0)
    queue:finish(finishEvent(), HOST)
    assert(calls.authorizations == 1 and #calls.starts == 1 and calls.starts[1].actor_id == ACTOR)
    reported(calls, "attempt_resolved", "started")
    assert(queue:snapshot().records[1].status == "started")

    assert(queue:restore(Json.decode(claimed)))
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    assert(calls.authorizations == 1 and #calls.starts == 1 and calls.rolls == 1)
end

for _, authorize in ipairs({
    function() return false end,
    function() error("injected authorization fault") end,
    function() return {confirmed = true} end,
}) do
    local queue, calls = fixture(true, authorize)
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    reported(calls, "attempt_resolved", "journal_unconfirmed")
    assert(queue:snapshot().records[1].status == "journal_unconfirmed")
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    assert(queue:restore(queue:snapshot()))
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    assert(calls.authorizations == 1 and #calls.starts == 0 and calls.rolls == 1)
end

do
    local queue, calls
    queue, calls = fixture(true, function(_, _, snapshot)
        assert(queue:restore(snapshot))
        return true
    end)
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    reported(calls, "attempt_resolved", "journal_unconfirmed")
    assert(calls.authorizations == 1 and #calls.starts == 0)
end

do
    local queue, calls = fixture(false, function() return true end)
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    reported(calls, "attempt_resolved", "would_start")
    assert(calls.authorizations == 0 and #calls.starts == 0)
end

do
    local queue
    local statuses = {}
    queue = fixture(true, function() return true end, function()
        statuses[#statuses + 1] = queue:snapshot().records[1].status
    end)
    queue:observe(candidate())
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    queue:finish(finishEvent(), HOST)
    assert(table.concat(statuses, ",") == "pending_cleanup,handoff_claimed,started")

    queue:reset()
    assert(queue:restore(queue:snapshot()))
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    assert(#statuses == 3)
end

local function deferredFixture()
    return fixture(true, function(calls, _, snapshot, complete)
        calls.complete = complete
        calls.claimedSnapshot = snapshot
        return "pending"
    end)
end

do
    local queue, calls = deferredFixture()
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    assert(calls.authorizations == 1 and calls.inspections == 2 and #calls.starts == 0)
    assert(queue:snapshot().records[1].status == "handoff_claimed")
    calls.complete(true)
    calls.complete(true)
    calls.complete(false)
    assert(calls.inspections == 3 and #calls.starts == 1 and #calls.reports == 3)
    reported(calls, "attempt_resolved", "started")
end

do
    local queue, calls = deferredFixture()
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    calls.complete(false)
    calls.complete(true)
    assert(calls.inspections == 2 and #calls.starts == 0)
    reported(calls, "attempt_resolved", "journal_unconfirmed")
end

do
    local queue, calls = deferredFixture()
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    calls.eligibility = "already_pregnant"
    calls.complete(true)
    assert(calls.inspections == 3 and #calls.starts == 0)
    local result = reported(calls, "attempt_resolved", "eligibility_rejected")
    assert(result.eligibility.status == "already_pregnant")
end

do
    local queue, calls = deferredFixture()
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    local pending, pendingEvent = candidate()
    pending.session_id, pendingEvent.session_id = "pending.session", "pending.session"
    queue:observe(pending, pendingEvent)

    queue:interruptForSave()
    queue:interruptForSave()
    calls.complete(true)
    assert(calls.inspections == 3 and #calls.starts == 0 and #calls.reports == 5)
    for _, row in ipairs(queue:snapshot().records) do
        assert(row.status == "save_interrupted" and row.draw == 0.05)
    end
    reported(calls, "attempt_resolved", "save_interrupted")
    pending.completion_index, pendingEvent.event_index = 2, 5
    queue:observe(pending, pendingEvent)
    local pendingEnd = finishEvent()
    pendingEnd.session_id = pending.session_id
    queue:finish(pendingEnd, HOST)
    assert(calls.rolls == 2 and #calls.starts == 0 and #calls.reports == 5)
end

for _, reset in ipairs({
    function(queue) queue:reset() end,
    function(queue, snapshot) assert(queue:restore(snapshot)) end,
}) do
    local queue, calls = deferredFixture()
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    reset(queue, calls.claimedSnapshot)
    calls.complete(true)
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    assert(calls.authorizations == 1 and calls.inspections == 2 and calls.rolls == 1 and #calls.starts == 0)
end

do
    local queue, calls = fixture(true, function(_, _, _, complete)
        complete(true)
        complete(false)
        return "pending"
    end)
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    assert(calls.inspections == 3 and #calls.starts == 1)
end

do
    local queue, calls = fixture(true, function(_, _, _, complete)
        complete(true)
        error("registration failed after the inline acknowledgement")
    end)
    queue:observe(candidate())
    queue:finish(finishEvent(), HOST)
    reported(calls, "attempt_resolved", "journal_unconfirmed")
    assert(calls.inspections == 2 and #calls.starts == 0)
end

print("Pregnancy attempt queue tests passed")
