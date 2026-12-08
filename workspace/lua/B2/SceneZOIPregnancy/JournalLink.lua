-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local JournalLink = {}
local READ_INTERVAL = 4
local RESPONSE_TIMEOUT = 6
local MAX_PACKET = 140000

JournalLink.REQUEST = "SceneZOIPregnancy.Journal.Request"
JournalLink.REPLY = "SceneZOIPregnancy.Journal.Reply"

local function encode(payload)
    local json = Json.encode(payload)
    if #json * 2 > MAX_PACKET then return end
    return (json:gsub(".", function(char) return ("%02x"):format(char:byte()) end))
end

local function decode(payload)
    if type(payload) ~= "string" or #payload > MAX_PACKET or #payload % 2 ~= 0 or payload:find("[^0-9a-f]") then
        return
    end
    local json = payload:gsub("%x%x", function(pair) return string.char(tonumber(pair, 16)) end)
    local ok, result = pcall(Json.decode, json)
    if ok and type(result) == "table" then return result end
end

local function validRevision(revision)
    return type(revision) == "number" and revision >= 0 and revision <= 2147483647 and revision % 1 == 0
end

function JournalLink.new(options)
    local carrier, sender, generation, remoteRevision, saveEpoch, source, pending
    local sequence, localRevision, acknowledged, nextRead = 0, 0, 0, 0
    local nextSend = 0
    local lastError, verifyBeforeWrite
    local nativeSaveSeen = false
    local waiting = {}
    local link = {}

    local function newSender(now)
        return ("journal.%d.%d"):format(now, math.random(1, 2147483647))
    end

    local function markWaiting(reason)
        if lastError ~= reason then
            lastError = reason
            options.report("journal_waiting", {code = reason})
        end
    end

    local function rejectClaims()
        local previous = waiting
        waiting = {}
        for _, claim in ipairs(previous) do claim.complete(false) end
    end

    local function verifyJournal(reason)
        pending, nextRead, verifyBeforeWrite = nil, 0, true
        rejectClaims()
        markWaiting(reason)
    end

    local function loseJournal(reason)
        generation, remoteRevision, saveEpoch, source = nil, nil, nil, nil
        localRevision, acknowledged = 0, 0
        options.restore(nil)
        verifyJournal(reason)
    end

    local function expireClaims(now)
        for index = #waiting, 1, -1 do
            local claim = waiting[index]
            if now >= claim.expires then
                table.remove(waiting, index)
                claim.complete(false)
            end
        end
    end

    local function confirmClaims()
        while waiting[1] and waiting[1].revision <= acknowledged do
            local claim = table.remove(waiting, 1)
            claim.complete(not verifyBeforeWrite and source == "restored"
                and claim.generation == generation and claim.saveEpoch == saveEpoch)
        end
    end

    local function send(operation, now)
        sequence = sequence + 1
        local request = {operation = operation, sender = sender, sequence = sequence}
        local count
        if operation == "write" then
            request.snapshot = options.snapshot()
            if not request.snapshot then return end
            request.generation, request.revision, request.save_epoch = generation, remoteRevision, saveEpoch
            count = #request.snapshot.records
        end
        local payload = encode(request)
        if not payload then
            loseJournal("snapshot_too_large")
            nextSend = now + READ_INTERVAL
            return
        end
        local ok, result = pcall(options.send, carrier, JournalLink.REQUEST, payload)
        if ok and result ~= false then
            pending = {operation = operation, sequence = sequence, sent = now, version = localRevision, count = count}
        else
            verifyJournal("transport_unavailable")
            nextSend = now + READ_INTERVAL
        end
    end

    function link:changed()
        localRevision = localRevision + 1
    end

    function link:ready()
        return source == "restored" and generation ~= nil and not verifyBeforeWrite
    end

    function link:authorize(complete, now)
        if source ~= "restored" or verifyBeforeWrite or localRevision <= acknowledged then return false end
        waiting[#waiting + 1] = {
            revision = localRevision, generation = generation, saveEpoch = saveEpoch,
            expires = now + RESPONSE_TIMEOUT, complete = complete,
        }
        return "pending"
    end

    function link:interruptForSave()
        if not nativeSaveSeen then
            nativeSaveSeen = true
            options.report("journal_save_fence", {})
        end
        verifyJournal("save_in_progress")
    end

    function link:tick(id, now)
        if not sender then sender = newSender(now) end
        carrier = id
        expireClaims(now)
        if pending then
            if now - pending.sent < RESPONSE_TIMEOUT then return end
            -- A timeout does not prove that the save changed. Keep local
            -- receipts while we read back the authoritative view.
            verifyJournal("reply_timeout")
        end
        if now < nextSend then return end
        if generation and not verifyBeforeWrite and localRevision > acknowledged then
            send("write", now)
        elseif now >= nextRead then
            send("read", now)
        end
    end

    function link:receive(payload, id, now)
        if not carrier or not id or id.Value ~= carrier.Value then return end
        local reply = pending and decode(payload)
        if not reply or reply.sender ~= sender or reply.sequence ~= pending.sequence
            or reply.operation ~= pending.operation then return end
        local request = pending
        pending = nil
        expireClaims(now)
        if request.operation == "write" then
            if reply.generation == generation and validRevision(reply.save_epoch) and reply.save_epoch ~= saveEpoch then
                options.interruptForSave()
                verifyJournal("save_epoch_changed")
            elseif reply.ok ~= true or reply.generation ~= generation or reply.save_epoch ~= saveEpoch
                or reply.revision ~= remoteRevision + 1 then
                verifyJournal("write_unconfirmed")
            else
                remoteRevision, acknowledged = reply.revision, request.version
                options.report("journal_cached", {record_count = request.count, revision = remoteRevision})
                confirmClaims()
            end
            return
        end
        nextRead = now + READ_INTERVAL
        if reply.status ~= "ready" or type(reply.generation) ~= "string"
            or #reply.generation > 140 or not reply.generation:match("^[%w_.%-]+:[0-9]+$")
            or not validRevision(reply.revision) or not validRevision(reply.save_epoch) or type(reply.snapshot) ~= "table"
            or (reply.source ~= "restored" and reply.source ~= "provisional") then
            loseJournal(reply.status == "load_error" and "invalid_saved_journal" or "awaiting_save")
            nextRead = now + READ_INTERVAL
            return
        end
        nativeSaveSeen = false
        if generation and reply.generation ~= generation and reply.source == "provisional" then
            -- A view recreated mid-world may receive no native snapshot. Its
            -- provisional empty state cannot replace a journal we already hold.
            verifyJournal("native_restore_required")
            nextRead = now + READ_INTERVAL
            return
        end
        if generation == reply.generation and reply.save_epoch ~= saveEpoch then
            options.interruptForSave()
            rejectClaims()
        end
        if generation == reply.generation and remoteRevision == reply.revision then
            source, saveEpoch, lastError, verifyBeforeWrite = reply.source, reply.save_epoch, nil, false
            return
        end
        if not options.restore(reply.snapshot) then
            loseJournal("invalid_saved_journal")
            nextRead = now + READ_INTERVAL
            return
        end
        rejectClaims()
        generation, remoteRevision, saveEpoch, source = reply.generation, reply.revision, reply.save_epoch, reply.source
        localRevision, acknowledged, lastError, verifyBeforeWrite = 0, 0, nil, false
        options.report("journal_ready", {source = reply.source, record_count = #reply.snapshot.records})
    end

    function link:close()
        loseJournal("carrier_closed")
        carrier, sender, nextSend, nativeSaveSeen = nil, nil, 0, false
    end

    return link
end

return JournalLink
