-- SPDX-License-Identifier: GPL-3.0-only
local Journal = require("SceneZOIPregnancy.Journal")
local Json = require("SceneZOIAddon.Json")

local function attempt(index, event)
    return {
        instance_id = "host.1",
        session_id = "s_1",
        actor_id = "101",
        target_id = "202",
        completion_index = index or 1,
        event_index = event or 3,
    }
end

local function failure(expected, result, reason)
    assert(not result and reason == expected, tostring(reason) .. " instead of " .. expected)
end

local journal = Journal.new()
failure("unknown", journal:snapshot())
failure("unknown", journal:find(attempt()))
failure("unknown", journal:record(attempt(), "roll_missed", 0.75))
assert(journal:reset())
assert(#journal:snapshot().records == 0)
local empty = Json.encode(journal:snapshot())
assert(empty == '{"records":[],"version":1}')
assert(journal:restore(Json.decode(empty)))
assert(journal:find(attempt()) == nil)

local original = attempt()
assert(journal:record(original, "pending_cleanup", 0.05))
original.actor_id = "999"
failure("duplicate", journal:record(attempt(1.0, 5), "roll_missed", 0.75))
local observed = journal:find(attempt(1.0, 5))
assert(observed.actor_id == "101" and observed.event_index == 3 and observed.draw == 0.05)
observed.draw = 0.99
failure("invalid", journal:resolve(attempt(1, 5), "handoff_claimed"))
failure("invalid", journal:resolve(attempt(), "pending_cleanup"))
assert(journal:resolve(attempt(), "handoff_claimed"))
failure("not_pending", journal:resolve(attempt(), "handoff_claimed"))

local restored = Journal.new()
local snapshot = journal:snapshot()
assert(restored:restore(Json.decode(Json.encode(snapshot))))
assert(restored:find(attempt()).status == "handoff_claimed")
failure("not_pending", restored:resolve(attempt(), "started"))
failure("duplicate", restored:record(attempt(), "roll_missed", 0.75))
assert(journal:resolve(attempt(), "started"))
failure("not_pending", journal:resolve(attempt(), "start_unconfirmed"))
assert(journal:find(attempt()).status == "started" and journal:find(attempt()).draw == 0.05)
snapshot.records[1].draw = 0.95
assert(restored:find(attempt()).draw == 0.05 and journal:find(attempt()).draw == 0.05)

assert(journal:record(attempt(2), "pending_cleanup", 0.00))
assert(restored:restore(journal:snapshot()))
assert(restored:find(attempt(2)).status == "pending_cleanup")
failure("not_pending", restored:resolve(attempt(2), "handoff_claimed"))
failure("not_pending", restored:resolve(attempt(2), "would_start"))
assert(journal:resolve(attempt(2), "would_start"))

assert(journal:record(attempt(3), "roll_missed", 0.75))
assert(journal:record(attempt(4), "origin_unverified"))
local samePairNewSession = attempt(3)
samePairNewSession.session_id = "s_2"
assert(journal:record(samePairNewSession, "roll_missed", 0.8))
local samePairNewHost = attempt(3)
samePairNewHost.instance_id = "host.2"
assert(journal:record(samePairNewHost, "roll_missed", 0.9))
assert(journal:find(attempt(3)).draw == 0.75)
assert(journal:find(samePairNewSession).draw == 0.8 and journal:find(samePairNewHost).draw == 0.9)
failure("missing", journal:resolve(attempt(5), "would_start"))
failure("invalid", journal:record(attempt(5), "roll_missed"))
failure("invalid", journal:record(attempt(5), "pending_cleanup", 0/0))
failure("invalid", journal:record(attempt(5), "pending_cleanup", 1))
failure("invalid", journal:record(attempt(5), "pending_cleanup", "0.05"))
failure("invalid", journal:record(attempt(5), "handoff_claimed", 0.05))
local invalidEvent = attempt(5)
invalidEvent.event_index = nil
failure("invalid", journal:find(invalidEvent))
failure("invalid", journal:record(invalidEvent, "origin_unverified"))
assert(journal:find(attempt(5)) == nil)

local corrupted = {
    {version = 2, records = {}},
    {version = 1, records = {[2] = journal:find(attempt())}},
    {version = 1, records = {journal:find(attempt()), journal:find(attempt())}},
    {version = 1, records = {}, unexpected = true},
    Json.decode('{"version":1,"records":{}}'),
    Json.decode('{"version":1,"records":null}'),
}
for _, entry in ipairs({
    {"actor_id", "0"}, {"actor_id", "202"}, {"target_id", ("1"):rep(21)},
    {"instance_id", "host:1"}, {"session_id", ("s"):rep(65)},
    {"completion_index", 2147483648}, {"event_index", 2.5},
    {"status", "not valid"}, {"draw", math.huge}, {"unexpected", true},
}) do
    local row = journal:find(attempt())
    row[entry[1]] = entry[2]
    corrupted[#corrupted + 1] = {version = 1, records = {row}}
end
for _, invalid in ipairs(corrupted) do
    assert(restored:restore(journal:snapshot()))
    failure("corrupt", restored:restore(invalid))
    failure("corrupt", restored:snapshot())
    failure("corrupt", restored:record(attempt(6), "origin_unverified"))
end
failure("unknown", restored:restore(nil))
failure("unknown", restored:find(attempt()))

assert(restored:reset())
for index = 1, 128 do
    assert(restored:record(attempt(index), "roll_missed", 0.75))
end
assert(restored:find(attempt()).draw == 0.75)
failure("full", restored:find(attempt(129)))
failure("full", restored:record(attempt(129), "roll_missed", 0.75))
local oversized = restored:snapshot()
oversized.records[129] = attempt(129)
oversized.records[129].status, oversized.records[129].draw = "roll_missed", 0.75
failure("corrupt", restored:restore(oversized))

local oldStatuses = {"pending_cleanup", "handoff_claimed", "start_unconfirmed", "future_outcome", "started", "roll_missed"}
local full = {version = 1, records = Json.array({})}
for index = 1, 128 do
    local row = attempt(index)
    row.instance_id = oldStatuses[index] and "host.old" or "host.current"
    row.status, row.draw = oldStatuses[index] or "roll_missed", 0.01
    full.records[index] = row
end
assert(restored:restore(full))

local function nextAttempt(index)
    local row = attempt(index)
    row.instance_id = "host.current"
    return row
end

local found, errorCode = restored:find(nextAttempt(129))
assert(not found and not errorCode)
assert(Json.encode(restored:snapshot()) == Json.encode(full), "Capacity check leaves the snapshot intact")
failure("invalid", restored:record(nextAttempt(129), "roll_missed"))
assert(Json.encode(restored:snapshot()) == Json.encode(full), "Malformed insertion cannot evict")
assert(restored:record(nextAttempt(129), "roll_missed", 0.7))
local compacted = restored:snapshot().records
assert(#compacted == 128 and compacted[128].completion_index == 129)
for index = 1, 4 do
    assert(compacted[index].status == oldStatuses[index], "Unsettled, ambiguous and unknown receipts survive")
end
assert(compacted[5].completion_index == 6 and compacted[5].status == "roll_missed",
    "Only the oldest obsolete settled receipt is reclaimed")
assert(restored:record(nextAttempt(130), "roll_missed", 0.8))
assert(restored:snapshot().records[5].instance_id == "host.current")
failure("full", restored:find(nextAttempt(131)))
failure("full", restored:record(nextAttempt(131), "roll_missed", 0.9))
assert(restored:find(nextAttempt(7)).draw == 0.01, "Current-host receipts remain even at capacity")
