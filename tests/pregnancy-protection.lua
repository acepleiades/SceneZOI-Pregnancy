-- SPDX-License-Identifier: GPL-3.0-only
local Protection = require("SceneZOIPregnancy.PregnancyProtection")
local HOST, SESSION, ADDON, POLICY = "test.host", "test.session", "scenezoi.pregnancy", "barrier_protection.external"
local WEARER, PARTNER, OTHER = "101", "202", "303"
local row = {on=false, auto=true, policy_revision=0}
local known, now, requests, reports = {}, 0, {}, {}
local snapshot = {
    session_id=SESSION, name="node_entered", phase="playing", revision=1,
    participants={{id=WEARER}, {id=PARTNER}, {id=OTHER}},
    participant_policies={[POLICY]={visible=false, delegates={ADDON}, participants={[WEARER]=row}}},
}
local service = Protection.new({
    addonId=ADDON, pregnancyKnown=function(id) return known[id] end,
    supports=function() return true end, registered=function() return true end,
    now=function() return now end,
    request=function(op, args, complete)
        if op == "get_session" then
            complete({ok=true, instance_id=HOST, result={session=snapshot}})
            return "poll"
        end
        assert(op == (snapshot.participant_policies[POLICY].auto_rules
            and "set_participant_auto_rule" or "set_participant_policy"))
        requests[#requests+1] = {args=args, complete=complete}
        return "write." .. #requests
    end,
    report=function(_, report) reports[#reports+1] = report end,
})

service:onEvent(snapshot, HOST)
assert(#requests == 0, "A hidden pregnancy cannot change protection")
known[PARTNER] = true
service:onEvent(snapshot, HOST)
local first = requests[1].args
assert(first.scope.default == true and first.scope.other_id == PARTNER and first.participant_id == WEARER)
assert(first.mode == "off" and first.expected_auto and not first.expected_on,
    "Register a dormant default before the first eligible action")
service:onEvent(snapshot, HOST)
assert(#requests == 1)

requests[1].complete({ok=false, code="participant_policy_conflict"})
row.on, row.auto, row.policy_revision = true, false, 1
now = 1
service:tick(now)
local second = requests[2].args
assert(second.expected_policy_revision == 1 and second.expected_on and not second.expected_auto,
    "A race retries from a fresh snapshot and stores the default under the player choice")
requests[2].complete({ok=true})
row.pair_defaults = {[PARTNER]={mode="off", change={addon_id=ADDON, request_id="write.2"}}}
service:onEvent(snapshot, HOST)
service:onEvent(snapshot, HOST)
assert(#requests == 2 and #reports == 1 and reports[1].partner_id == PARTNER,
    "A committed default is silent and cannot be reapplied to an uninvolved third Zoi")

known[OTHER] = true
service:onEvent(snapshot, HOST)
assert(requests[3].args.scope.other_id == OTHER, "Two discovered pregnancies may have independent defaults")
snapshot.name = "session_ended"
service:onEvent(snapshot, HOST)
now = 10
service:tick(now)
assert(#requests == 3, "Never retry after the session ends")

-- A known pregnancy is one independent vaginal recommendation. An STI mod
-- can mask it without triggering further writes under the same lease.
known[OTHER] = nil
snapshot.name, snapshot.session_id = "node_entered", "fresh.session"
snapshot.participant_policies[POLICY].auto_rules = true
row.pair_defaults = nil
service:onEvent(snapshot, HOST)
local rule = requests[4].args
assert(rule.session_id == snapshot.session_id and rule.policy_id == POLICY and rule.priority == 50)
assert(rule.actions[1] == "vaginal_sex" and #rule.actions == 1 and rule.mode == "off")
assert(rule.wearer_id == WEARER and rule.partner_id == PARTNER and rule.flags[1] == "scenezoi.pregnancy.known")
assert(rule.rule_id and not rule.scope and not rule.participant_id)
requests[4].complete({ok=true, result={applied=true, rule_id=rule.rule_id}})
service:onEvent(snapshot, HOST)
assert(#requests == 4 and #reports == 1, "An accepted write still needs a committed snapshot")
row.auto_by_partner = {[PARTNER]={vaginal_sex={on=true, addon_id="sti", rule_id="cover",
    flags={["scenezoi.pregnancy.known"]=true}}}}
service:onEvent(snapshot, HOST)
now = 20
service:tick(now)
assert(#requests == 4 and #reports == 2 and reports[2].partner_id == PARTNER,
    "A higher-priority rule or manual choice can mask the known pregnancy exception")
row.auto_by_partner = nil
service:onEvent(snapshot, HOST)
assert(#requests == 5 and requests[5].args.rule_id == rule.rule_id, "Restore a lost lease with the same rule ID")
