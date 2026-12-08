-- SPDX-License-Identifier: GPL-3.0-only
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

local function nativeResult(operation, attempt, fallback, ...)
    local ok, result = pcall(operation, attempt.actor_id, attempt.target_id, "player", ...)
    if ok and type(result) == "table" and nonempty(result.status) then return result end
    return {status = fallback}
end

function AttemptQueue.new(options)
    local inspect, roll, begin, report = options.inspect, options.roll, options.begin, options.report
    local hosts = {}
    local queue = {}

    local function encounter(host, session)
        local sessions = hosts[host]
        if not sessions then
            sessions = {}
            hosts[host] = sessions
        end
        if sessions[session] == nil then sessions[session] = {seen = {}, pending = {}} end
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
            status = status,
            draw = attempt.draw,
            eligibility = eligibility,
            handoff = handoff,
        })
    end

    function queue:observe(decision, event)
        if type(decision) ~= "table" or decision.status ~= "unprotected_candidate"
            or not nonempty(decision.instance_id) or not nonempty(decision.session_id)
            or not participantId(decision.actor_id) or not participantId(decision.target_id)
            or decision.actor_id == decision.target_id or not positiveIndex(decision.completion_index)
            or not eventMatches(event, "task_completed", decision.instance_id, decision.session_id)
            or event.participant_id ~= decision.actor_id or not positiveIndex(event.event_index) then
            return
        end

        local _, session = encounter(decision.instance_id, decision.session_id)
        if session == false then return end
        local key = table.concat({decision.actor_id, decision.target_id, decision.completion_index}, ":")
        if session.seen[key] then return end
        session.seen[key] = true

        local attempt = {
            instance_id = decision.instance_id,
            session_id = decision.session_id,
            actor_id = decision.actor_id,
            target_id = decision.target_id,
            completion_index = decision.completion_index,
            event_index = event.event_index,
        }
        if event.addon_id ~= nil then
            emit("attempt_evaluated", attempt, "origin_unverified")
            return
        end
        local eligibility = nativeResult(inspect, attempt, "native_unavailable")
        if eligibility.status ~= "eligible" then
            emit("attempt_evaluated", attempt, "eligibility_rejected", eligibility)
            return
        end
        local ok, draw = pcall(roll)
        if not ok or type(draw) ~= "number" or not (draw >= 0 and draw < 1) then
            emit("attempt_evaluated", attempt, "invalid_draw")
            return
        end
        attempt.draw = draw
        if draw >= CHANCE_PER_FINISH then
            emit("attempt_evaluated", attempt, "roll_missed")
            return
        end
        session.pending[#session.pending + 1] = attempt
        emit("attempt_evaluated", attempt, "pending_cleanup")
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
        local clean = event.phase == "ended" and event.addon_id == nil and type(facts) == "table"
            and facts.cleanup_complete == true and facts.stop_reason == "ok"
            and facts.cleanup_code == "ok" and type(facts.stop_origin) == "table"
            and facts.stop_origin.source == "framework" and positiveIndex(event.event_index)
        local attempted = {}
        for _, attempt in ipairs(session.pending) do
            if not clean or event.event_index <= attempt.event_index then
                emit("attempt_resolved", attempt, "cleanup_rejected")
            elseif attempted[attempt.target_id] then
                emit("attempt_resolved", attempt, "superseded")
            else
                attempted[attempt.target_id] = true
                local eligibility = nativeResult(inspect, attempt, "native_unavailable")
                if eligibility.status ~= "eligible" then
                    emit("attempt_resolved", attempt, "eligibility_rejected", eligibility)
                elseif begin then
                    local handoff = nativeResult(begin, attempt, "start_unconfirmed", attempt)
                    emit("attempt_resolved", attempt, handoff.status, nil, handoff)
                else
                    emit("attempt_resolved", attempt, "would_start")
                end
            end
        end
    end

    function queue:reset()
        hosts = {}
    end

    return queue
end

return AttemptQueue
