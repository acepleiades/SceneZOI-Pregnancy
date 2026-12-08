-- SPDX-License-Identifier: GPL-3.0-only
local Journal = require("SceneZOIPregnancy.Journal")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")
local AttemptQueue = {}

local CHANCE_PER_FINISH = 0.10

local function nonempty(value)
    return type(value) == "string" and value ~= ""
end

local function participantId(value)
    return type(value) == "string" and value:match("^[1-9]%d*$") ~= nil
end

local function positiveIndex(value)
    return type(value) == "number" and math.tointeger(value) ~= nil and value >= 1
end

local function eventMatches(event, name, host, session)
    return type(event) == "table" and event.name == name and event.session_id == session
        and (event.instance_id == nil or event.instance_id == host)
end

local function nativeResult(operation, attempt, fallback, beforeCleanup)
    local ok, result = pcall(operation, attempt.actor_id, attempt.target_id, attempt.native_origin, attempt, beforeCleanup)
    if ok and type(result) == "table" and nonempty(result.status) then return result end
    return {status = fallback}
end

function AttemptQueue.new(options)
    local inspect, roll, begin, report = options.inspect, options.roll, options.begin, options.report
    local authorizeHandoff = options.authorizeHandoff
    local onJournalChanged = options.onJournalChanged
    local journal = options.journal or Journal.new()
    if not options.journal then journal:reset() end
    local hosts = {}
    local activeHost
    local lifecycle = {}
    local queue = {}

    local function encounter(host, session)
        -- Connection resets this queue before subscribing to a different host.
        -- A late packet cannot make a previous host current for compaction.
        activeHost = activeHost or host
        if host ~= activeHost then return nil, false end
        local sessions = hosts[host]
        if not sessions then
            sessions = {}
            hosts[host] = sessions
        end
        if sessions[session] == nil then sessions[session] = {pending = {}} end
        return sessions, sessions[session]
    end

    local function emit(kind, attempt, status, eligibility, handoff)
        report(kind, {
            instance_id = attempt.instance_id,
            session_id = attempt.session_id,
            actor_id = attempt.actor_id,
            target_id = attempt.target_id,
            completion_index = attempt.completion_index,
            event_index = attempt.event_index,
            origin = attempt.origin,
            native_origin = attempt.native_origin,
            status = status,
            draw = attempt.draw,
            eligibility = eligibility,
            handoff = handoff,
        })
    end

    local function notifyJournalChanged()
        if onJournalChanged then pcall(onJournalChanged) end
    end

    local function remember(attempt, status, eligibility)
        local stored, errorCode = journal:record(attempt, status, attempt.draw)
        if not stored then
            emit("attempt_evaluated", attempt, errorCode == "full" and "journal_full" or "journal_unavailable")
            return false
        end
        notifyJournalChanged()
        emit("attempt_evaluated", attempt, status, eligibility)
        return true
    end

    local function changeStatus(attempt, status)
        if not journal:resolve(attempt, status) then return false end
        notifyJournalChanged()
        return true
    end

    local function resolve(attempt, status, eligibility, handoff)
        if not changeStatus(attempt, status) then status = "journal_unavailable" end
        emit("attempt_resolved", attempt, status, eligibility, handoff)
    end

    local function beginHandoff(attempt)
        local activeLifecycle = lifecycle
        local handoff = nativeResult(begin, attempt, "start_unconfirmed")
        if lifecycle == activeLifecycle then resolve(attempt, handoff.status, nil, handoff) end
    end

    local function performHandoff(attempt)
        local activeHosts, activeLifecycle = hosts, lifecycle
        local function stillCurrent()
            if lifecycle == activeLifecycle then return true end
            if hosts ~= activeHosts then emit("attempt_resolved", attempt, "journal_unconfirmed") end
            return false
        end

        if not changeStatus(attempt, "handoff_claimed") then
            emit("attempt_resolved", attempt, "journal_unavailable")
            return
        end
        if not stillCurrent() then return end
        if authorizeHandoff == nil then return beginHandoff(attempt) end

        local registering, waiting, earlyConfirmation = true, false, nil
        local function complete(confirmed)
            if registering then
                if earlyConfirmation == nil then earlyConfirmation = confirmed == true end
                return
            end
            if not waiting then return end
            waiting = false
            if lifecycle ~= activeLifecycle then return end
            if confirmed ~= true then
                resolve(attempt, "journal_unconfirmed")
                return
            end
            local eligibility = nativeResult(inspect, attempt, "native_unavailable")
            if lifecycle ~= activeLifecycle then return end
            if eligibility.status ~= "eligible" then
                resolve(attempt, "eligibility_rejected", eligibility)
            else
                beginHandoff(attempt)
            end
        end

        local claimed, snapshot = journal:find(attempt), journal:snapshot()
        local ok, confirmed = pcall(authorizeHandoff, claimed, snapshot, complete)
        registering = false
        if not stillCurrent() then return end
        if ok and confirmed == "pending" then
            waiting = true
            emit("attempt_claimed", attempt, "awaiting_journal")
            if earlyConfirmation ~= nil then complete(earlyConfirmation) end
        elseif ok and confirmed == true then
            beginHandoff(attempt)
        else
            resolve(attempt, "journal_unconfirmed")
        end
    end

    function queue:observe(decision, event, automated)
        if type(decision) ~= "table"
            or (decision.status ~= "unprotected_candidate" and decision.status ~= "autonomous_unprotected")
            or not nonempty(decision.instance_id) or not nonempty(decision.session_id)
            or not participantId(decision.actor_id) or not participantId(decision.target_id)
            or decision.actor_id == decision.target_id or not positiveIndex(decision.completion_index)
            or not eventMatches(event, "task_completed", decision.instance_id, decision.session_id)
            or event.participant_id ~= decision.actor_id or not positiveIndex(event.event_index) then
            return
        end

        local _, session = encounter(decision.instance_id, decision.session_id)
        if session == false then return end
        local attempt = {
            instance_id = decision.instance_id,
            session_id = decision.session_id,
            actor_id = decision.actor_id,
            target_id = decision.target_id,
            completion_index = decision.completion_index,
            event_index = event.event_index,
            origin = SceneTrust.origin(event),
        }
        local pair = attempt.actor_id .. ":" .. attempt.target_id
        if session.unverified and (session.unverified[pair] or 0) >= attempt.completion_index then return end
        if decision.status == "autonomous_unprotected" and type(automated) == "table" and #automated > 0
            and (attempt.origin == "hzoi_npc" or attempt.origin == "hzoi_player") then
            attempt.native_origin, attempt.automated = "autonomy", automated
        elseif decision.status == "unprotected_candidate" and SceneTrust.playerOrigin(attempt.origin) then
            attempt.native_origin = "player"
        else
            session.unverified = session.unverified or {}
            session.unverified[pair] = attempt.completion_index
            emit("attempt_evaluated", attempt, "origin_unverified")
            return
        end
        local existing, errorCode = journal:find(attempt)
        if existing then return end
        if errorCode then
            emit("attempt_evaluated", attempt, errorCode == "full" and "journal_full" or "journal_unavailable")
            return
        end
        local eligibility = nativeResult(inspect, attempt, "native_unavailable", true)
        if eligibility.status ~= "eligible" then
            remember(attempt, "eligibility_rejected", eligibility)
            return
        end
        local ok, draw = pcall(roll)
        if not ok or type(draw) ~= "number" or not (draw >= 0 and draw < 1) then
            remember(attempt, "invalid_draw")
            return
        end
        attempt.draw = draw
        if draw >= CHANCE_PER_FINISH then
            remember(attempt, "roll_missed")
            return
        end
        if remember(attempt, "pending_cleanup") then session.pending[#session.pending + 1] = attempt end
    end

    function queue:finish(event, host)
        if type(event) ~= "table" or not nonempty(host) or not nonempty(event.session_id)
            or not eventMatches(event, "session_ended", host, event.session_id) then
            return
        end
        local sessions, session = encounter(host, event.session_id)
        if session == false then return end
        -- Keep a tombstone until reset so a replay cannot reopen this session.
        sessions[event.session_id] = false

        local facts = event.result_facts
        local origin = SceneTrust.origin(event)
        local clean = event.phase == "ended" and type(facts) == "table"
            and facts.cleanup_complete == true and facts.stop_reason == "ok"
            and facts.cleanup_code == "ok" and type(facts.stop_origin) == "table"
            and facts.stop_origin.source == "framework" and positiveIndex(event.event_index)
        local activeLifecycle = lifecycle
        local attempted = {}
        for _, attempt in ipairs(session.pending) do
            if lifecycle ~= activeLifecycle then return end
            if not clean or origin ~= attempt.origin or event.event_index <= attempt.event_index then
                resolve(attempt, "cleanup_rejected")
            elseif attempted[attempt.target_id] then
                resolve(attempt, "superseded")
            else
                attempted[attempt.target_id] = true
                local eligibility = nativeResult(inspect, attempt, "native_unavailable")
                if lifecycle ~= activeLifecycle then return end
                if eligibility.status ~= "eligible" then
                    resolve(attempt, "eligibility_rejected", eligibility)
                elseif not begin then
                    resolve(attempt, "would_start")
                else
                    performHandoff(attempt)
                end
            end
        end
    end

    function queue:interruptForSave()
        lifecycle = {}
        local snapshot = journal:snapshot()
        if not snapshot then return end

        local interrupted = {}
        for _, row in ipairs(snapshot.records) do
            local live = row.status == "pending_cleanup" or row.status == "handoff_claimed"
            if live and journal:resolve(row, "save_interrupted") then
                local sessions = hosts[row.instance_id]
                if sessions then sessions[row.session_id] = false end
                interrupted[#interrupted + 1] = row
            end
        end
        -- Finish the whole batch before a listener can persist the snapshot.
        for _, attempt in ipairs(interrupted) do
            notifyJournalChanged()
            emit("attempt_resolved", attempt, "save_interrupted")
        end
    end

    function queue:reset()
        hosts, lifecycle = {}, {}
        activeHost = nil
        journal:discardLiveAttempts()
    end

    function queue:snapshot()
        return journal:snapshot()
    end

    function queue:restore(snapshot)
        self:reset()
        return journal:restore(snapshot)
    end

    return queue
end

return AttemptQueue
