-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local JournalLink = require("SceneZOIPregnancy.JournalLink")

local id = {Value = 123}
local activeId = id
local sends, reports, restores = {}, {}, {}
local saves = 0
local snapshot = {version = 1, records = Json.array()}
local link = JournalLink.new({
    send = function(carrier, kind, hex)
        assert(carrier == activeId and kind == JournalLink.REQUEST)
        sends[#sends + 1] = Json.decode((hex:gsub("%x%x", function(pair)
            return string.char(tonumber(pair, 16))
        end)))
    end,
    snapshot = function() return snapshot end,
    restore = function(value)
        restores[#restores + 1] = value or false
        return value ~= nil
    end,
    interruptForSave = function() saves = saves + 1 end,
    report = function(kind) reports[#reports + 1] = kind end,
})

local function accept(request, data, now, carrier)
    data.operation, data.sender, data.sequence = request.operation, request.sender, request.sequence
    if data.save_epoch == nil then data.save_epoch = 0 end
    local hex = Json.encode(data):gsub(".", function(char) return ("%02x"):format(char:byte()) end)
    link:receive(hex, carrier or activeId, now)
end

link:tick(id, 1)
local boot = assert(sends[1])
assert(boot.operation == "read" and boot.sender:match("^journal%."))
local ready = {status = "ready", revision = 0, generation = "view.old:0", source = "provisional", snapshot = snapshot}
accept(boot, ready, 2, {Value = 999})
assert(#restores == 0)
accept(boot, ready, 2)
assert(restores[1] ~= false and reports[#reports] == "journal_ready")

link:changed()
link:tick(id, 3)
local write = assert(sends[2])
assert(write.operation == "write" and write.revision == 0 and write.generation == "view.old:0")
link:changed()
accept(write, {ok = true, revision = 1, generation = "view.old:0"}, 4)
assert(reports[#reports] == "journal_cached")
link:tick(id, 4)
local newer = assert(sends[3])
assert(newer.operation == "write" and newer.revision == 1)

accept(newer, {ok = false, revision = 0, generation = "view.new:1"}, 5)
assert(#restores == 1 and reports[#reports] == "journal_waiting")
link:tick(id, 5)
local fresh = assert(sends[4])
assert(fresh.operation == "read")
accept(write, {ok = true, revision = 1, generation = "view.old:0"}, 6)
assert(#restores == 1)
accept(fresh, {status = "ready", revision = 0, generation = "view.new:1", source = "restored", snapshot = snapshot}, 6)
assert(restores[#restores] ~= false and reports[#reports] == "journal_ready")

link:close()
link:tick(id, 7)
local restarted = assert(sends[5])
assert(restarted.sender ~= fresh.sender and restarted.operation == "read")
accept(fresh, ready, 7)
assert(restores[#restores] == false)
link:tick(id, 13)
assert(sends[6].operation == "read" and reports[#reports] == "journal_waiting")

accept(sends[6], ready, 14)
link:changed()
link:tick(id, 14)
local pendingWrite = assert(sends[7])
assert(pendingWrite.operation == "write")
local restoreCount = #restores
link:tick(id, 20)
local check = assert(sends[8])
assert(check.operation == "read" and #restores == restoreCount, "timeout must not drop a live attempt")
accept(check, ready, 21)
link:tick(id, 21)
local retried = assert(sends[9])
assert(retried.operation == "write" and retried.revision == pendingWrite.revision and #restores == restoreCount)

local confirmations = {}
local function confirm(value) confirmations[#confirmations + 1] = value end
assert(link:authorize(confirm, 21) == false, "provisional views cannot authorize a native write")
accept(retried, {ok = true, revision = 1, generation = ready.generation}, 22)
link:tick(id, 25)
local restored = {status = "ready", revision = 0, generation = "view.real:1", source = "restored", snapshot = snapshot}
accept(sends[#sends], restored, 26)

link:changed()
assert(link:authorize(confirm, 26) == "pending")
link:tick(id, 27)
local claim = sends[#sends]
assert(claim.operation == "write" and claim.save_epoch == 0 and #confirmations == 0)
accept(claim, {ok = true, revision = 1, generation = restored.generation}, 28)
assert(#confirmations == 1 and confirmations[1] == true)

link:changed()
assert(link:authorize(confirm, 28) == "pending")
link:tick(id, 29)
local beforeSave = sends[#sends]
link:interruptForSave()
accept(beforeSave, {ok = true, revision = 2, generation = restored.generation}, 30)
assert(#confirmations == 2 and confirmations[2] == false, "native save rejects an in-flight acknowledgement")
link:tick(id, 31)
accept(sends[#sends], {status = "ready", revision = 1, generation = restored.generation,
    source = "restored", snapshot = snapshot, save_epoch = 1}, 31)
assert(saves == 1)

link:changed()
assert(link:authorize(confirm, 31) == "pending")
link:tick(id, 32)
local wrongEpoch = sends[#sends]
assert(wrongEpoch.operation == "write" and wrongEpoch.save_epoch == 1)
accept(wrongEpoch, {ok = false, revision = 1, generation = restored.generation, save_epoch = 2}, 33)
assert(saves == 2 and #confirmations == 3 and confirmations[3] == false)

link:tick(id, 33)
local beforeRemount = #restores
accept(sends[#sends], {status = "ready", revision = 0, generation = "view.reload:0",
    source = "provisional", snapshot = snapshot}, 34)
assert(#restores == beforeRemount, "a remount cannot empty a live journal")
assert(link:authorize(confirm, 34) == false)

local exposure = {
    instance_id = "host", session_id = "session", actor_id = "1", target_id = "2",
    completion_index = 1, event_index = 2, status = "exposure_open", draw = 0.05,
    exposed_at = "10", native_origin = "player",
}
local original = {version = 1, records = Json.array({exposure})}
local cached = {status = "ready", revision = 0, generation = "view.test:0", source = "provisional", snapshot = original}
link:close()
link:tick(id, 40)
accept(sends[#sends], cached, 40)
assert(not link:hasCachedExposure(exposure), "a provisional view cannot authorize a dose")

cached.generation, cached.source, cached.snapshot = "view.test:1", "restored", snapshot
link:tick(id, 44)
accept(sends[#sends], cached, 44)
snapshot = original
link:changed()
link:tick(id, 45)
local openWrite = sends[#sends]
assert(openWrite.operation == "write" and not link:hasCachedExposure(exposure))

local edited = {}
for field, value in pairs(exposure) do edited[field] = value end
edited.exposed_at = "20"
snapshot = {version = 1, records = Json.array({edited})}
link:changed()
accept(openWrite, {ok = true, revision = 1, generation = cached.generation}, 46)
assert(link:hasCachedExposure(exposure) and not link:hasCachedExposure(edited), "only the acknowledged write qualifies")

cached.revision, cached.save_epoch, cached.snapshot = 1, 1, original
link:interruptForSave()
assert(not link:hasCachedExposure(exposure), "a save fence invalidates the cache until readback")
link:tick(id, 47)
accept(sends[#sends], cached, 47)
assert(link:hasCachedExposure(exposure))

activeId = {Value = 456}
link:tick(activeId, 48)
local switched = sends[#sends]
assert(switched.operation == "read" and not link:hasCachedExposure(exposure))
accept(switched, cached, 48, id)
assert(not link:hasCachedExposure(exposure), "the old carrier cannot confirm the cache")
accept(switched, cached, 48)
assert(link:hasCachedExposure(exposure))

link:interruptForSave()
link:tick(activeId, 49)
cached.snapshot = {version = 1, records = Json.array({false})}
accept(sends[#sends], cached, 49)
assert(not link:ready() and not link:hasCachedExposure(exposure), "a malformed same-revision read invalidates authorization")

link:close()
link:tick(activeId, 50)
local initiallyCollected = {status = "ready", revision = 0, generation = "view.first:0",
    source = "collected", snapshot = original, save_epoch = 1}
accept(sends[#sends], initiallyCollected, 50)
assert(not link:ready(), "a newly seen collected view cannot authorize without a known generation")

link:tick(activeId, 54)
local legacy = {status = "ready", revision = 0, generation = "view.legacy:0",
    source = "provisional", snapshot = original, save_epoch = 0}
accept(sends[#sends], legacy, 54)
assert(not link:ready() and not link:hasCachedExposure(exposure))

link:interruptForSave()
link:tick(activeId, 55)
legacy.source, legacy.save_epoch = "collected", 1
accept(sends[#sends], legacy, 55)
assert(link:ready() and reports[#reports] == "journal_ready")
assert(link:hasCachedExposure(exposure), "a native collection in a known view unlocks its cached exposure")
link:changed()
assert(link:authorize(confirm, 55) == "pending")
link:tick(activeId, 56)
local collectedClaim = sends[#sends]
assert(collectedClaim.operation == "write" and collectedClaim.save_epoch == 1)
local confirmationCount = #confirmations
accept(collectedClaim, {ok = true, revision = 1, generation = legacy.generation, save_epoch = 1}, 56)
assert(#confirmations == confirmationCount + 1 and confirmations[#confirmations] == true)

link:tick(activeId, 59)
local beforeCollectedRemount = #restores
accept(sends[#sends], {status = "awaiting_load", generation = initiallyCollected.generation}, 59)
assert(#restores == beforeCollectedRemount, "a remount awaiting native data cannot discard the live view")
link:tick(activeId, 63)
accept(sends[#sends], {status = "ready", revision = 0, generation = initiallyCollected.generation,
    source = "provisional", snapshot = original}, 63)
assert(#restores == beforeCollectedRemount, "a provisional remount cannot replace an initialized journal")
link:tick(activeId, 67)
accept(sends[#sends], initiallyCollected, 67)
assert(not link:ready() and not link:hasCachedExposure(exposure))
assert(#restores == beforeCollectedRemount, "saving a remount cannot overwrite the live view")

print("Pregnancy journal relay tests passed")
