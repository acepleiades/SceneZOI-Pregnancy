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
        assert(op == "set_participant_policy")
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
