-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local Journal = require("SceneZOIPregnancy.Journal")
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
    local carrier, sender, generation, remoteRevision, saveEpoch, source, pending, cachedSnapshot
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
        pending, cachedSnapshot, nextRead, verifyBeforeWrite = nil, nil, 0, true
        rejectClaims()
        markWaiting(reason)
    end

    local function loseJournal(reason)
        remoteRevision, saveEpoch, source, cachedSnapshot = nil, nil, nil, nil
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

    local function verifiedSource()
        return source == "restored" or source == "collected"
    end

    local function confirmClaims()
        while waiting[1] and waiting[1].revision <= acknowledged do
            local claim = table.remove(waiting, 1)
            claim.complete(not verifyBeforeWrite and verifiedSource()
                and claim.generation == generation and claim.saveEpoch == saveEpoch)
        end
    end

    local function send(operation, now)
        sequence = sequence + 1
        local request = {operation = operation, sender = sender, sequence = sequence}
        if operation == "write" then
            request.snapshot = options.snapshot()
            if not request.snapshot then return end
            request.generation, request.revision, request.save_epoch = generation, remoteRevision, saveEpoch
        end
        local payload = encode(request)
        if not payload then
            loseJournal("snapshot_too_large")
            nextSend = now + READ_INTERVAL
            return
        end
        local ok, result = pcall(options.send, carrier, JournalLink.REQUEST, payload)
        if ok and result ~= false then
            pending = {operation = operation, sequence = sequence, sent = now, version = localRevision,
                snapshot = request.snapshot}
        else
            verifyJournal("transport_unavailable")
            nextSend = now + READ_INTERVAL
        end
    end

    function link:changed()
        localRevision = localRevision + 1
    end

    function link:ready()
        return generation ~= nil and not verifyBeforeWrite and verifiedSource()
    end

    function link:hasCachedExposure(row)
        if not self:ready() or not cachedSnapshot or row.status ~= "exposure_open" or row.treated then return false end
        -- A dose receipt can recover only when the UI already has this exposure and its original draw.
        for _, cached in ipairs(cachedSnapshot.records) do
            if cached.status == row.status and not cached.treated and cached.instance_id == row.instance_id
                and cached.session_id == row.session_id and cached.actor_id == row.actor_id
                and cached.target_id == row.target_id and cached.completion_index == row.completion_index
                and cached.event_index == row.event_index and cached.draw == row.draw
                and cached.exposed_at == row.exposed_at and cached.native_origin == row.native_origin
                and cached.automated == row.automated then return true end
        end
        return false
    end

    function link:authorize(complete, now)
        if not self:ready() or localRevision <= acknowledged then return false end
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
        if carrier and carrier.Value ~= id.Value then verifyJournal("carrier_changed") end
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
                cachedSnapshot = nil
                options.interruptForSave()
                verifyJournal("save_epoch_changed")
            elseif reply.ok ~= true or reply.generation ~= generation or reply.save_epoch ~= saveEpoch
                or reply.revision ~= remoteRevision + 1 then
                verifyJournal("write_unconfirmed")
            else
                remoteRevision, acknowledged, cachedSnapshot = reply.revision, request.version, request.snapshot
                if options.onCached then pcall(options.onCached, cachedSnapshot) end
                options.report("journal_cached", {record_count = #cachedSnapshot.records, revision = remoteRevision})
                confirmClaims()
            end
            return
        end
        nextRead = now + READ_INTERVAL
        if generation and reply.generation ~= generation and reply.status == "awaiting_load" then
            verifyJournal("native_restore_required")
            nextRead = now + READ_INTERVAL
            return
        end
        if reply.status ~= "ready" or type(reply.generation) ~= "string"
            or #reply.generation > 140 or not reply.generation:match("^[%w_.%-]+:[0-9]+$")
            or not validRevision(reply.revision) or not validRevision(reply.save_epoch) or type(reply.snapshot) ~= "table"
            or (reply.source ~= "restored" and reply.source ~= "provisional"
                and not (reply.source == "collected" and reply.save_epoch > 0)) then
            loseJournal(reply.status == "load_error" and "invalid_saved_journal" or "awaiting_save")
            nextRead = now + READ_INTERVAL
            return
        end
        nativeSaveSeen = false
        local newGeneration = generation ~= reply.generation
        if newGeneration and (reply.source == "collected" or (generation and reply.source == "provisional")) then
            -- Saving a remounted view cannot replace the journal already held by
            -- the runtime. A first save only promotes the known generation.
            verifyJournal("native_restore_required")
            nextRead = now + READ_INTERVAL
            return
        end
        if generation == reply.generation and saveEpoch ~= nil and reply.save_epoch ~= saveEpoch then
            cachedSnapshot = nil
            options.interruptForSave()
            rejectClaims()
        end
        if generation == reply.generation and remoteRevision == reply.revision then
            -- Verify the read without replacing live work whose writes are still pending.
            if not Journal.new():restore(reply.snapshot) then
                loseJournal("invalid_saved_journal")
                nextRead = now + READ_INTERVAL
                return
            end
            cachedSnapshot = reply.snapshot
            if options.onCached then pcall(options.onCached, cachedSnapshot) end
            local promoted = source == "provisional" and reply.source == "collected"
            source, saveEpoch, lastError, verifyBeforeWrite = reply.source, reply.save_epoch, nil, false
            if promoted then
                options.report("journal_ready", {source = source, record_count = #cachedSnapshot.records})
            end
            return
        end
        cachedSnapshot = nil
        if not options.restore(reply.snapshot) then
            loseJournal("invalid_saved_journal")
            nextRead = now + READ_INTERVAL
            return
        end
        rejectClaims()
        generation, remoteRevision, saveEpoch, source = reply.generation, reply.revision, reply.save_epoch, reply.source
        cachedSnapshot = reply.snapshot
        localRevision, acknowledged, lastError, verifyBeforeWrite = 0, 0, nil, false
        options.report("journal_ready", {source = reply.source, record_count = #reply.snapshot.records})
    end

    function link:close()
        loseJournal("carrier_closed")
        carrier, sender, generation, nextSend, nativeSaveSeen = nil, nil, nil, 0, false
    end

    return link
end

return JournalLink
