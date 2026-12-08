-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local JournalLink = require("SceneZOIPregnancy.JournalLink")

local id = {Value = 123}
local sends, reports, restores = {}, {}, {}
local snapshot = {version = 1, records = Json.array()}
local link = JournalLink.new({
    send = function(carrier, kind, hex)
        assert(carrier == id and kind == JournalLink.REQUEST)
        sends[#sends + 1] = Json.decode((hex:gsub("%x%x", function(pair)
            return string.char(tonumber(pair, 16))
        end)))
    end,
    snapshot = function() return snapshot end,
    restore = function(value)
        restores[#restores + 1] = value or false
        return value ~= nil
    end,
    report = function(kind) reports[#reports + 1] = kind end,
})

local function accept(request, data, now, carrier)
    data.operation, data.sender, data.sequence = request.operation, request.sender, request.sequence
    local hex = Json.encode(data):gsub(".", function(char) return ("%02x"):format(char:byte()) end)
    link:receive(hex, carrier or id, now)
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

print("Pregnancy journal relay tests passed")
