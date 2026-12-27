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
    local cachedExposure, doseReceipts = options.cachedExposure, options.doseReceipts
    local windowReceipts, restoreWindows, recoveryWarning = options.windowReceipts, false, false
    local onJournalChanged = options.onJournalChanged
    local nowTicks, mayOpenWindow, journalReady = options.nowTicks, options.mayOpenWindow, options.journalReady
    local receiverState = options.receiverState
    local journal = options.journal or Journal.new()
    if not options.journal then journal:reset() end
    local hosts = {}
    local activeHost
    local lifecycle = {}
    local exposureClaims = {}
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
            exposed_at = attempt.exposed_at,
            treated = attempt.treated,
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
        if exposureClaims[attempt.target_id] == attempt then exposureClaims[attempt.target_id] = nil end
        if not changeStatus(attempt, status) then status = "journal_unavailable" end
        emit("attempt_resolved", attempt, status, eligibility, handoff)
    end

    local function beginHandoff(attempt)
        if attempt.exposed_at then
            local ticks = nowTicks()
            if not ticks or ticks < tonumber(attempt.exposed_at) + Journal.WINDOW_TICKS then
                resolve(attempt, "clock_rewound")
                return
            end
        end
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
            or (decision.status ~= "unprotected_candidate" and decision.status ~= "autonomous_unprotected"
                and decision.status ~= "player_approved_unprotected" and decision.status ~= "auto_rule_unprotected")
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
        local automatic = decision.status == "auto_rule_unprotected"
            and nonempty(decision.auto_rule_id) and nonempty(decision.auto_rule_owner)
        if automatic and attempt.origin == "hzoi_npc" then
            -- No protection dialogue took place. Keep both native autonomy
            -- checks for an NPC-origin encounter, including after cleanup.
            attempt.native_origin, attempt.automated = "autonomy", {attempt.actor_id, attempt.target_id}
        elseif decision.status == "autonomous_unprotected" and type(automated) == "table" and #automated > 0
            and (attempt.origin == "hzoi_npc" or SceneTrust.playerOrigin(attempt.origin)) then
            attempt.native_origin, attempt.automated = "autonomy", automated
        elseif (decision.status == "unprotected_candidate" or automatic) and SceneTrust.playerOrigin(attempt.origin) then
            attempt.native_origin = "player"
        elseif decision.status == "player_approved_unprotected"
            and (attempt.origin == "hzoi_npc" or SceneTrust.playerOrigin(attempt.origin)) then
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
        if mayOpenWindow and mayOpenWindow() then
            local ticks = nowTicks()
            if type(ticks) ~= "number" or not math.tointeger(ticks) or ticks < 0
                or ticks > math.maxinteger - Journal.WINDOW_TICKS then
                remember(attempt, "clock_unavailable")
                return
            end
            attempt.exposed_at = tostring(math.tointeger(ticks))
        elseif draw >= CHANCE_PER_FINISH then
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
            and facts.cleanup_complete == true and positiveIndex(event.event_index)
            and ((facts.stop_reason == "ok" and facts.cleanup_code == "ok"
                and type(facts.stop_origin) == "table" and facts.stop_origin.source == "framework")
                or ((facts.cleanup_code == "addon_requested" or facts.cleanup_code == "ok")
                    and SceneTrust.protectionWalkout(event, options.addonId)))
        local activeLifecycle = lifecycle
        local attempted = {}
        for _, attempt in ipairs(session.pending) do
            if lifecycle ~= activeLifecycle then return end
            if not clean or origin ~= attempt.origin or event.event_index <= attempt.event_index then
                resolve(attempt, "cleanup_rejected")
            elseif not attempt.exposed_at and attempted[attempt.target_id] then
                resolve(attempt, "superseded")
            else
                if not attempt.exposed_at then attempted[attempt.target_id] = true end
                local eligibility = nativeResult(inspect, attempt, "native_unavailable")
                if lifecycle ~= activeLifecycle then return end
                if eligibility.status ~= "eligible" then
                    resolve(attempt, "eligibility_rejected", eligibility)
                elseif attempt.exposed_at then
                    local actorDecided, targetDecided
                    for _, id in ipairs(attempt.automated or {}) do
                        if id == attempt.actor_id then actorDecided = true end
                        if id == attempt.target_id then targetDecided = true end
                    end
                    local exposure = {
                        instance_id = attempt.instance_id, session_id = attempt.session_id,
                        actor_id = attempt.actor_id, target_id = attempt.target_id,
                        completion_index = attempt.completion_index, event_index = attempt.event_index,
                        draw = attempt.draw, exposed_at = attempt.exposed_at, native_origin = attempt.native_origin,
                        automated = actorDecided and (targetDecided and "both" or "actor")
                            or (targetDecided and "target" or nil),
                    }
                    if changeStatus(exposure, "exposure_open") then
                        if windowReceipts then
                            local ok, stamped = pcall(windowReceipts.stamp, exposure)
                            if not (ok and stamped) then emit("window_receipt_unavailable", attempt, "exposure_open") end
                        end
                        emit("exposure_opened", attempt, "exposure_open")
                    else
                        resolve(attempt, "journal_unavailable")
                    end
                elseif not begin then
                    resolve(attempt, "would_start")
                else
                    performHandoff(attempt)
                end
            end
        end
    end

    local function isOpen(row, ticks)
        local exposed = tonumber(row.exposed_at)
        return exposed <= ticks and ticks < exposed + Journal.WINDOW_TICKS
    end

    local function doseStatus(target, ticks)
        local found = false
        for _, row in ipairs(journal:exposures() or {}) do
            if row.target_id == target and not row.treated and isOpen(row, ticks) then
                local receipt = doseReceipts.has(row)
                if receipt == nil then return "treatment_unconfirmed" end
                if not receipt then
                    -- The native stamp covers the dose. The original exposure
                    -- still needs to be present in the UI's save snapshot.
                    if not cachedExposure(row) then return "journal_unconfirmed" end
                    found = true
                end
            end
        end
        return found and "available" or "window_closed"
    end

    function queue:canTreat(target)
        if not journalReady or not journalReady() or receiverState(target) ~= "available" then return false end
        local ticks = nowTicks()
        return ticks ~= nil and doseStatus(target, ticks) == "available"
    end

    function queue:treat(target)
        if not journalReady or not journalReady() then return "journal_unavailable" end
        local state = receiverState(target)
        if state ~= "available" then return state end
        local ticks = nowTicks()
        if not ticks then return "clock_unavailable" end
        local availability = doseStatus(target, ticks)
        if availability ~= "available" then return availability end

        local stampFailed = false
        local count = journal:treatExposures(target, ticks, function(row)
            if doseReceipts.stamp(row) == true then return true end
            stampFailed = true
            return false
        end)
        if count and count > 0 then
            notifyJournalChanged()
            report("exposures_treated", {target_id=target, count=count, ticks=tostring(ticks)})
        end
        return not stampFailed and count and count > 0 and "treated" or "treatment_unconfirmed"
    end

    function queue:tickExposures()
        if not journalReady or not journalReady() then return end
        if restoreWindows then
            local ok, rows = pcall(windowReceipts.read)
            if ok and rows then
                restoreWindows = false
                for _, row in ipairs(rows) do
                    if journal:recoverExposure(row) then
                        notifyJournalChanged()
                        emit("exposure_recovered", row, "exposure_open")
                    end
                end
            elseif not ok and not recoveryWarning then
                recoveryWarning = true
                report("window_recovery_waiting", {detail=tostring(rows)})
            end
        end
        local ticks = nowTicks()
        if not ticks then return end
        local states = {}
        for _, row in ipairs(journal:exposures() or {}) do
            local state = states[row.target_id]
            if not state then
                state = receiverState(row.target_id)
                states[row.target_id] = state
            end
            if state == "already_pregnant" or state == "ineligible_receiver" then
                if journal:closeExposure(row) then
                    notifyJournalChanged()
                    emit("attempt_resolved", row, "eligibility_rejected", {status=state})
                end
            elseif state == "available" then
                local receipt = row.treated or doseReceipts.has(row)
                if receipt and not row.treated then
                    if not journal:recoverTreatment(row) then goto continue end
                    row.treated = true
                    notifyJournalChanged()
                    emit("dose_recovered", row, "exposure_open")
                end
                -- Resolve only after checking the save-backed dose, even when the
                -- restored journal is stale and the window has already elapsed.
                if receipt == nil or exposureClaims[row.target_id]
                    or ticks < tonumber(row.exposed_at) + Journal.WINDOW_TICKS then goto continue end
                local attempt = {}
                for key, value in pairs(row) do attempt[key] = value end
                if row.native_origin == "autonomy" then
                    attempt.automated = {}
                    if row.automated ~= "target" then attempt.automated[1] = row.actor_id end
                    if row.automated ~= "actor" then attempt.automated[#attempt.automated + 1] = row.target_id end
                end
                if row.treated or row.draw >= CHANCE_PER_FINISH then
                    if journal:grantExposure(row, ticks) then
                        resolve(attempt, row.treated and "prevented_by_dose" or "roll_missed")
                    end
                else
                    local eligibility = nativeResult(inspect, attempt, "native_unavailable")
                    if eligibility.status ~= "participant_unavailable" and journal:grantExposure(row, ticks) then
                        if eligibility.status ~= "eligible" then
                            resolve(attempt, "eligibility_rejected", eligibility)
                        elseif not begin then
                            resolve(attempt, "would_start")
                        else
                            exposureClaims[row.target_id] = attempt
                            performHandoff(attempt)
                            states[row.target_id] = receiverState(row.target_id)
                        end
                    end
                end
            end
            ::continue::
        end
    end

    function queue:interruptForSave()
        lifecycle = {}
        exposureClaims = {}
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
        exposureClaims = {}
        activeHost = nil
        journal:discardLiveAttempts()
    end

    function queue:snapshot()
        return journal:snapshot()
    end

    function queue:restore(snapshot)
        self:reset()
        local ok, errorCode = journal:restore(snapshot)
        if windowReceipts then
            windowReceipts.reset()
            restoreWindows, recoveryWarning = ok, false
        end
        return ok, errorCode
    end

    return queue
end

return AttemptQueue
