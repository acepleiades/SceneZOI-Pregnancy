-- SPDX-License-Identifier: GPL-3.0-only
local Observer = require("SceneZOIPregnancy.Observer")
local AttemptQueue = require("SceneZOIPregnancy.AttemptQueue")

local HOST = "test.host"
local ACTOR, TARGET, PERFORMER = "101", "202", "303"
local POLICY = "barrier_protection.external"

local function event()
    return {
        name = "task_completed",
        phase = "playing",
        node_id = "hzoi.standing_rear",
        node_kind = "loop",
        scene_identity = {owner = "hzoi", fingerprint = "fnv1a64:f4c5b6159b98f2e0"},
        session_id = "session.1",
        participant_id = ACTOR,
        task = { id = "excitement", completed = true, completion_index = 1, completion_event = "orgasm" },
        participants = {
            { role = "actor", id = ACTOR },
            { role = "target", id = TARGET },
            { role = "performer", id = PERFORMER },
        },
        actions = {
            { type = "vaginal_sex", actor = "actor", target = "target", performer = "performer" },
        },
        participant_policies = {
            [POLICY] = {
                participants = { [ACTOR] = { on = false }, [TARGET] = { on = true } },
            },
        },
    }
end

local function capture()
    local reports = {}
    local observer = Observer.new(function(report)
        reports[#reports + 1] = report
    end)
    return observer, reports
end

local function status(snapshot, expected)
    local observer, reports = capture()
    observer:observe(snapshot, HOST)
    assert(#reports == 1, "expected one finish report for " .. expected)
    assert(reports[1].status == expected, "expected " .. expected .. ", got " .. tostring(reports[1].status))
    return reports[1]
end

local function noReport(snapshot, case)
    local observer, reports = capture()
    observer:observe(snapshot, HOST)
    assert(#reports == 0, "unexpected finish report for " .. case)
end

do
    local snapshot = event()
    snapshot.node_id = "example.group"
    local action = snapshot.actions[1]
    action.addon_data = {["scenezoi.pregnancy"]={version=1,finish="internal"}}
    snapshot.actions[2] = {type="anal_sex",actor="performer",target="target"}
    local result = status(snapshot, "unprotected_candidate")
    assert(result.actor_id == ACTOR and result.target_id == TARGET)
    snapshot.task.completion_event = "other"
    status(snapshot, "unreviewed_finish")
    snapshot.task.completion_event = "orgasm"
    action.addon_data["scenezoi.pregnancy"].version = 2
    status(snapshot, "unreviewed_finish")
    action.addon_data["scenezoi.pregnancy"].version = 1
    snapshot.actions[2].actor = "actor"
    status(snapshot, "unreviewed_finish")
    snapshot.actions[2] = {type="vaginal_sex",actor="actor",target="performer"}
    status(snapshot, "ambiguous_finish")
end

do
    local snapshot = event()
    local report = status(snapshot, "unprotected_candidate")
    assert(report.instance_id == HOST and report.session_id == snapshot.session_id)
    assert(report.node_id == snapshot.node_id and report.completion_index == snapshot.task.completion_index)
    assert(report.actor_id == ACTOR and report.target_id == TARGET)
end

do
    local snapshot = event()
    local wearer = snapshot.participant_policies[POLICY].participants[ACTOR]
    wearer.auto = false
    wearer.scope = {action="vaginal_sex",other_id=TARGET}
    status(snapshot,"autonomous_unprotected")
    wearer.auto = true
    status(snapshot,"unprotected_candidate")
end

do
    local snapshot = event()
    local policy = snapshot.participant_policies[POLICY].participants
    policy[ACTOR] = { on = true, visual_status = "skeleton_mismatch" }
    policy[TARGET] = { on = false }
    local report = status(snapshot, "protected")
    assert(report.visual_status == "skeleton_mismatch")
end

do
    local snapshot = event()
    snapshot.participant_policies = nil
    status(snapshot, "unknown_protection")

    snapshot = event()
    snapshot.participant_policies[POLICY].participants[ACTOR] = nil
    status(snapshot, "unknown_protection")

    snapshot = event()
    snapshot.participant_policies[POLICY].participants[ACTOR].on = "false"
    status(snapshot, "unknown_protection")
end

do
    local snapshot = event()
    snapshot.node_id = "hzoi.unreviewed_loop"
    status(snapshot, "unreviewed_finish")

    snapshot = event()
    snapshot.scene_identity = nil
    status(snapshot, "unverified_scene")

    snapshot = event()
    snapshot.scene_identity.fingerprint = "fnv1a64:0000000000000000"
    status(snapshot, "unverified_scene")

    snapshot = event()
    snapshot.task.completion_event = "other"
    status(snapshot, "unreviewed_finish")

    snapshot.task.completion_event = nil
    status(snapshot, "unreviewed_finish")

    snapshot.task.completion_event = false
    status(snapshot, "unreviewed_finish")
end

do
    local snapshot = event()
    snapshot.actions[1].type = "handjob"
    noReport(snapshot, "non-coital action")

    snapshot = event()
    snapshot.participant_id = PERFORMER
    noReport(snapshot, "performer-only completion")

    snapshot.participant_id = TARGET
    noReport(snapshot, "target completion")

    snapshot.participant_id = "invalid"
    noReport(snapshot, "invalid participant ID")

    snapshot = event()
    snapshot.actions[1].target = "actor"
    noReport(snapshot, "self-directed action")

    snapshot = event()
    snapshot.node_kind = "transition"
    noReport(snapshot, "transition node")

    snapshot.node_kind = "loop"
    snapshot.phase = "preparing"
    noReport(snapshot, "preparing phase")

    snapshot = event()
    snapshot.name = "node_entered"
    noReport(snapshot, "node entry")

    snapshot.name = "task_completed"
    snapshot.task.id = "custom"
    noReport(snapshot, "other task")

    snapshot.task.id = "excitement"
    snapshot.task.completed = false
    noReport(snapshot, "incomplete task")

    snapshot.task.completed = true
    for _, index in ipairs({ 0, -1, 1.5, "1", math.huge }) do
        snapshot.task.completion_index = index
        noReport(snapshot, "invalid completion index " .. tostring(index))
    end
    snapshot.task.completion_index = nil
    noReport(snapshot, "missing completion index")
end

do
    local observer, reports = capture()
    local snapshot = event()
    snapshot.actions[2] = {
        type = "vaginal_sex", actor = "actor", target = "target", performer = "target",
    }
    observer:observe(snapshot, HOST)
    assert(#reports == 1, "duplicate action for the same pair reported twice")

    snapshot.participant_policies[POLICY].participants[ACTOR].on = true
    observer:observe(snapshot, HOST)
    assert(#reports == 1 and reports[1].status == "unprotected_candidate", "duplicate event replaced first decision")

    snapshot.actions[2].target = "performer"
    observer:observe(snapshot, HOST)
    assert(#reports == 1, "a replay assigned a different recipient to an observed completion")

    snapshot.task.completion_index = 2
    observer:observe(snapshot, HOST)
    assert(#reports == 2 and reports[2].status == "ambiguous_finish" and reports[2].target_id == nil,
        "a single ambiguous finish must never name a pregnancy recipient")

    snapshot.actions[2] = nil
    observer:observe(snapshot, HOST)
    assert(#reports == 2, "a replay reopened an ambiguous finish")

    snapshot.task.completion_index = 4
    observer:observe(snapshot, HOST)
    assert(#reports == 3 and reports[3].completion_index == 4, "new cumulative completion was ignored")

    snapshot.task.completion_index = 3
    observer:observe(snapshot, HOST)
    assert(#reports == 3, "out-of-order completion was counted after a later completion")

    snapshot.session_id = "session.2"
    observer:observe(snapshot, HOST)
    assert(#reports == 4 and reports[4].session_id == "session.2", "new session was ignored")

    observer:observe(snapshot, "test.other_host")
    assert(#reports == 5 and reports[5].instance_id == "test.other_host", "new host instance was ignored")
end

do
    local observer, reports = capture()
    local snapshot = event()
    snapshot.actions[1].type = "handjob"
    snapshot.task.completion_index = 2
    observer:observe(snapshot, HOST)
    snapshot.actions[1].type = "vaginal_sex"
    snapshot.task.completion_index = 1
    observer:observe(snapshot, HOST)
    snapshot.task.completion_index = 2
    observer:observe(snapshot, HOST)
    assert(#reports == 0, "a stale completion changed a prior non-coital event into a coital finish")
    snapshot.task.completion_index = 3
    observer:observe(snapshot, HOST)
    assert(#reports == 1 and reports[1].status == "unprotected_candidate")
end

for _, firstProtected in ipairs({true, false}) do
    local starts, reports, rolls = {}, {}, 0
    local queue = AttemptQueue.new({
        inspect = function(actor, recipient, origin)
            assert((actor == ACTOR or actor == PERFORMER) and recipient == TARGET and origin == "player")
            return {status = "eligible"}
        end,
        roll = function() rolls = rolls + 1; return 0.05 end,
        begin = function(actor, recipient)
            starts[#starts + 1] = {actor, recipient}
            return {status = "started"}
        end,
        report = function(_, outcome) reports[#reports + 1] = outcome end,
    })
    local observer = Observer.new(function(outcome, snapshot) queue:observe(outcome, snapshot) end)
    local snapshot = event()
    snapshot.event_index = 2
    snapshot.start_origin = {source = "manual_picker", operation = "start", initiator_id = ACTOR,
        background = false, planned = false}
    snapshot.actions[2] = {type = "vaginal_sex", actor = "performer", target = "target", performer = "target"}
    local policies = snapshot.participant_policies[POLICY].participants
    policies[ACTOR] = {on = firstProtected, visual_status = "skeleton_mismatch"}
    policies[PERFORMER] = {on = false}

    observer:observe(snapshot, HOST)
    snapshot.participant_id, snapshot.event_index = PERFORMER, 3
    observer:observe(snapshot, HOST)
    observer:observe(snapshot, HOST)
    assert(rolls == (firstProtected and 1 or 2) and #starts == 0)
    queue:finish({
        name = "session_ended", phase = "ended", start_origin = snapshot.start_origin,
        session_id = snapshot.session_id, event_index = 4,
        result_facts = {
            cleanup_complete = true, cleanup_code = "ok", stop_reason = "ok", stop_origin = {source = "framework"},
        },
    }, HOST)
    assert(#starts == 1 and starts[1][1] == (firstProtected and PERFORMER or ACTOR) and starts[1][2] == TARGET)
    assert(reports[#reports].status == (firstProtected and "started" or "superseded"))
end

print("Pregnancy observer tests passed")
