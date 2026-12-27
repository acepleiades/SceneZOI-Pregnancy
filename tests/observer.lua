-- SPDX-License-Identifier: GPL-3.0-only
local Observer = require("SceneZOIPregnancy.Observer")
local AttemptQueue = require("SceneZOIPregnancy.AttemptQueue")
local Journal = require("SceneZOIPregnancy.Journal")

local HOST = "test.host"
local ACTOR, TARGET, PERFORMER = "101", "202", "303"
local POLICY = "barrier_protection.external"

local function event()
    return {
        name = "task_completed",
        phase = "playing",
        node_id = "hzoi.bed_queen_female_mounted_sex_kissing",
        node_kind = "loop",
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
    snapshot.actions[2] = {type="anal_sex",actor="performer",target="target"}
    local result = status(snapshot, "unprotected_candidate")
    assert(result.actor_id == ACTOR and result.target_id == TARGET)
    snapshot.actions[2].actor = "actor"
    assert(status(snapshot, "ambiguous_finish").target_id == nil)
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
    local reports = {}
    local observer = Observer.new(function(result) reports[#reports+1] = result end, function(_, _, actor, target)
        assert(actor == ACTOR and target == TARGET)
        return nil, true
    end)
    observer:observe(snapshot, HOST)
    assert(reports[1].status == "player_approved_unprotected")
    wearer.on = true
    snapshot.task.completion_index = 2
    observer:observe(snapshot, HOST)
    assert(reports[2].status == "protected", "A previous prompt cannot outrank current protection")
    wearer.on = false
    wearer.auto = true
    status(snapshot,"unprotected_candidate")
end

local function pairAgreement(partner)
    return {
        on = false, auto = false,
        pair_scopes = {[partner] = {
            mode = "off", change = {addon_id = "scenezoi.pregnancy", request_id = "client.1.2"},
        }},
        active_pair_scopes = {[partner] = true},
    }
end

local function playerChoice(wearer, partner, chooser)
    return {
        on = false, auto = false,
        pair_scopes = {[partner] = {
            mode = "off", player_change = {id = 1, toggle = "enabled", mode = "off",
                participant_id = chooser or wearer, scope = {other_id = partner}},
        }},
        active_pair_scopes = {[partner] = true},
    }
end

do
    local snapshot = event()
    local people = snapshot.participant_policies[POLICY].participants
    people[ACTOR] = pairAgreement(PERFORMER)
    status(snapshot, "unknown_protection")
    people[ACTOR] = pairAgreement(TARGET)
    people[ACTOR].active_pair_scopes = nil
    status(snapshot, "unknown_protection")
    people[ACTOR].auto = true
    status(snapshot, "unprotected_candidate")
    people[ACTOR] = pairAgreement(TARGET)
    people[ACTOR].pair_scopes[TARGET].change.request_id = nil
    status(snapshot, "unknown_protection")
    people[ACTOR].pair_scopes = false
    status(snapshot, "unknown_protection")
    people[ACTOR] = pairAgreement(TARGET)
    people[ACTOR].on = true
    status(snapshot, "protected")
    people[ACTOR] = {on = false, auto = false, scope = {action = "vaginal_sex", other_id = PERFORMER}}
    status(snapshot, "unknown_protection")
end

do
    local snapshot = event()
    local participants = snapshot.participant_policies[POLICY].participants
    local first = playerChoice(ACTOR, TARGET)
    participants[ACTOR] = first
    assert(status(snapshot, "player_approved_unprotected").target_id == TARGET)
    first.pair_scopes[TARGET].player_change.participant_id = TARGET
    status(snapshot, "player_approved_unprotected")

    -- A second partner does not acquire the first partner's approval,
    -- including when the wearer has an independent choice with each.
    snapshot.actions[1].target = "performer"
    status(snapshot, "unknown_protection")
    local second = playerChoice(ACTOR, PERFORMER)
    first.pair_scopes[PERFORMER] = second.pair_scopes[PERFORMER]
    status(snapshot, "unknown_protection")
    first.active_pair_scopes = second.active_pair_scopes
    assert(status(snapshot, "player_approved_unprotected").target_id == PERFORMER)
    snapshot.actions[1].target = "target"
    status(snapshot, "unknown_protection")
    first.active_pair_scopes = {[TARGET] = true}
    status(snapshot, "player_approved_unprotected")
    first.on = true
    status(snapshot, "protected")
end

for _, invalid in ipairs({
    {participant_id = PERFORMER},
    {toggle = "auto"},
    {mode = "on"},
    {scope = {other_id = PERFORMER}},
    {scope = {other_id = TARGET, action = "fellatio"}},
    {id = "not-a-native-receipt"},
}) do
    local snapshot = event()
    local wearer = playerChoice(ACTOR, TARGET)
    snapshot.participant_policies[POLICY].participants[ACTOR] = wearer
    local receipt = wearer.pair_scopes[TARGET].player_change
    for key, value in pairs(invalid) do receipt[key] = value end
    status(snapshot, "unknown_protection")
end

do
    local snapshot = event()
    local policy = snapshot.participant_policies[POLICY]
    policy.auto_rules = true
    local rule = {on=false, addon_id="effects", rule_id="reckless"}
    local row = {on=false, auto=true, auto_by_partner={[PERFORMER]={vaginal_sex=rule},
        [TARGET]={fellatio=rule}}}
    policy.participants[ACTOR] = row
    status(snapshot, "unprotected_candidate")
    row.auto_by_partner[TARGET].vaginal_sex = rule
    local report = status(snapshot, "auto_rule_unprotected")
    assert(report.auto_rule_owner == rule.addon_id and report.auto_rule_id == rule.rule_id)
    rule.rule_id = nil
    status(snapshot, "unknown_protection")
    rule.rule_id, rule.on = "sti", true
    status(snapshot, "unknown_protection")
    row.on = true
    status(snapshot, "protected")
    rule.flags = {["scenezoi.pregnancy.infertile"]=true}
    status(snapshot, "infertile_pair")
    policy.participants[ACTOR] = playerChoice(ACTOR, TARGET)
    policy.participants[ACTOR].auto_by_partner = row.auto_by_partner
    status(snapshot, "infertile_pair")
    row.auto_by_partner[TARGET] = nil
    status(snapshot, "player_approved_unprotected")
end

for _, case in ipairs({
    {invitation = "npc", authority = "autonomy", status = "auto_rule_unprotected", rule = true},
    {invitation = "player", authority = "player", status = "auto_rule_unprotected", rule = true},
    {invitation = "npc", authority = "autonomy", status = "autonomous_unprotected"},
    {invitation = "npc", authority = "player", status = "player_approved_unprotected"},
    {invitation = "npc", authority = "player", status = "player_approved_unprotected", direct = true},
    {invitation = "player", authority = "autonomy", status = "autonomous_unprotected"},
    {invitation = "npc", status = "autonomous_unprotected"},
    {invitation = "player", status = "autonomous_unprotected"},
}) do
    local snapshot = event()
    snapshot.addon_id, snapshot.event_index = "hzoi.gameplay", 2
    snapshot.start_origin = {source = "addon", operation = "start_autonomous_scene", initiator_id = ACTOR,
        background = true, planned = true}
    snapshot.addon_context = {["hzoi.gameplay"] = {version = 1, initiator_id = ACTOR, invitation_origin = case.invitation}}
    snapshot.participant_policies[POLICY].participants[ACTOR] = case.direct
        and playerChoice(ACTOR, TARGET) or pairAgreement(TARGET)
    if case.rule then
        snapshot.participant_policies[POLICY].auto_rules = true
        snapshot.participant_policies[POLICY].participants[ACTOR] = {on=false, auto=true,
            auto_by_partner={[TARGET]={vaginal_sex={on=false, addon_id="effects", rule_id="reckless"}}}}
    end
    snapshot.focused = false
    local checks, draws, starts, reports = 0, 0, 0, {}
    local now = 630000000000000000
    local queue = AttemptQueue.new({
        inspect = function(actor, target, origin)
            assert(actor == ACTOR and target == TARGET and origin == case.authority)
            return {status = "eligible"}
        end,
        roll = function() draws = draws + 1; return 0.05 end,
        nowTicks = function() return now end,
        mayOpenWindow = function() return true end,
        journalReady = function() return true end,
        receiverState = function() return "available" end,
        doseReceipts = {has = function() return false end},
        begin = function(actor, target, origin, attempt)
            assert(actor == ACTOR and target == TARGET and origin == case.authority)
            if origin == "autonomy" then
                assert(#attempt.automated == 2 and attempt.automated[1] == ACTOR and attempt.automated[2] == TARGET)
            end
            starts = starts + 1
            return {status = "started"}
        end,
        report = function(_, outcome) reports[#reports + 1] = outcome.status end,
    })
    local observer = Observer.new(function(outcome, finish, automated)
        assert(outcome.status == case.status and outcome.target_id == TARGET)
        queue:observe(outcome, finish, automated)
    end, function(finish, instance, actor, target)
        assert(finish == snapshot and instance == HOST and actor == ACTOR and target == TARGET)
        checks = checks + 1
        if case.authority == "player" then return nil, true end
        if case.authority == "autonomy" then return {ACTOR, TARGET} end
    end)
    observer:observe(snapshot, HOST)
    observer:observe(snapshot, HOST)
    assert(checks == ((case.direct or case.rule) and 0 or 1) and draws == (case.authority and 1 or 0))
    if case.authority then
        assert(queue:snapshot().records[1].status == "pending_cleanup")
        queue:finish({
            name = "session_ended", phase = "ended", session_id = snapshot.session_id,
            start_origin = snapshot.start_origin, addon_id = snapshot.addon_id, addon_context = snapshot.addon_context,
            event_index = 3,
            result_facts = {cleanup_complete = true, cleanup_code = "ok", stop_reason = "ok",
                stop_origin = {source = "framework"}},
        }, HOST)
        assert(starts == 0 and queue:snapshot().records[1].status == "exposure_open")
        now = now + Journal.WINDOW_TICKS
        queue:tickExposures()
        assert(starts == 1 and draws == 1 and queue:snapshot().records[1].status == "started")
    else
        assert(reports[1] == "origin_unverified" and starts == 0 and not queue:snapshot().records[1])
    end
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
    snapshot.node_id = "hzoi.standing_rear"
    snapshot.scene_identity = {owner = "hzoi", fingerprint = "fnv1a64:0000000000000000"}
    status(snapshot, "unprotected_candidate")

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
    snapshot.actions[1].type = "anal_sex"
    noReport(snapshot, "anal action alone")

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
    snapshot.node_id = "hzoi.sofa_rear"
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

do
    local reports, pending = {}, true
    local observer = Observer.new(function(outcome) reports[#reports + 1] = outcome end, nil,
        function(_, host, actor, target)
            return pending and host == HOST and actor == ACTOR and target == TARGET
        end)
    local snapshot = event()
    observer:observe(snapshot, HOST)
    assert(reports[1].status == "pending_protection_review",
        "A finish racing a pending transition must not open a conception window")
    pending = false
    observer:observe(snapshot, HOST)
    assert(#reports == 1, "Settling the transition cannot replay a previous finish")
    snapshot.task.completion_index = 2
    observer:observe(snapshot, HOST)
    assert(reports[2].status == "unprotected_candidate")
end

print("Pregnancy observer tests passed")
