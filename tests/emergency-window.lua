-- SPDX-License-Identifier: GPL-3.0-only
local Queue = require("SceneZOIPregnancy.AttemptQueue")
local Journal = require("SceneZOIPregnancy.Journal")

local HOST, ACTOR, TARGET = "host.1", "101", "202"
local ORIGIN = {source="manual_picker",operation="start",background=false,planned=false,initiator_id=ACTOR}
local HOUR = 60 * 600000000

local function fixture(draw, options)
    options = options or {}
    local state = {time=630000000000000000, draws=0, calls=0, ready=true, native="available", events={}}
    local queue = Queue.new({
        inspect=function(a,b,origin)
            assert(a==ACTOR and b==TARGET and origin=="player")
            return {status=state.native=="available" and "eligible" or state.native}
        end,
        begin=function()
            assert(state.native=="available")
            state.calls=state.calls+1
            state.native="already_pregnant"
            return {status="started"}
        end,
        roll=function() state.draws=state.draws+1; return draw end,
        nowTicks=function() return state.time end,
        journalReady=function() return state.ready end,
        mayOpenWindow=function() return true end,
        receiverState=function(id) assert(id==TARGET); return state.native end,
        authorizeHandoff=options.authorizeHandoff,
        authorizeTreatment=options.authorizeTreatment,
        report=function(name,row) state.events[#state.events+1]={name=name,row=row} end,
    })
    function state.expose(index)
        local session = "session."..index
        queue:observe({status="unprotected_candidate",instance_id=HOST,session_id=session,
            actor_id=ACTOR,target_id=TARGET,completion_index=1}, {
            name="task_completed",start_origin=ORIGIN,session_id=session,participant_id=ACTOR,event_index=3,
        })
        for _, row in ipairs(queue:snapshot().records) do
            if row.session_id==session then assert(row.status=="pending_cleanup") end
        end
        queue:finish({name="session_ended",start_origin=ORIGIN,session_id=session,phase="ended",event_index=4,
            result_facts={cleanup_complete=true,cleanup_code="ok",stop_reason="ok",stop_origin={source="framework"}},
        },HOST)
    end
    return queue,state
end

do
    local queue,state=fixture(0.05)
    state.expose(1)
    state.time=state.time+HOUR
    state.expose(2)
    assert(queue:canTreat(TARGET) and queue:treat(TARGET)=="treated")
    assert(queue:treat(TARGET)=="window_closed" and not queue:canTreat(TARGET))
    assert(state.calls==0)
    local snapshot=queue:snapshot()
    for _, row in ipairs(snapshot.records) do assert(row.treated and row.draw==0.05) end
    assert(queue:restore(snapshot))
    state.time=state.time+Journal.WINDOW_TICKS
    queue:tickExposures()
    assert(state.calls==0 and state.draws==2)
    for _, row in ipairs(queue:snapshot().records) do assert(row.status=="roll_missed") end
end

do
    local queue,state=fixture(0.05)
    state.expose(1)
    state.time=state.time+Journal.WINDOW_TICKS
    assert(not queue:canTreat(TARGET) and queue:treat(TARGET)=="window_closed")
    state.ready=false
    queue:tickExposures()
    assert(state.calls==0)
    state.ready=true
    queue:tickExposures()
    queue:tickExposures()
    assert(state.calls==1 and state.draws==1 and queue:snapshot().records[1].status=="started")
end

do
    local queue,state=fixture(0.01)
    state.expose(1)
    state.native="already_pregnant"
    assert(not queue:canTreat(TARGET) and queue:treat(TARGET)=="already_pregnant")
    queue:tickExposures()
    assert(queue:snapshot().records[1].status=="eligibility_rejected" and state.calls==0)
end

do
    local queue,state=fixture(0.8)
    state.expose(1)
    assert(queue:canTreat(TARGET), "A hidden losing draw must still offer the dose")
    queue:interruptForSave()
    assert(queue:canTreat(TARGET) and queue:snapshot().records[1].status=="exposure_open")
end

do
    local received
    local queue,state=fixture(0.05,{authorizeTreatment=function(complete)
        received=complete
        return "pending"
    end})
    state.expose(1)
    assert(queue:treat(TARGET)=="treatment_pending")
    assert(state.events[#state.events].name=="exposure_opened")
    received(true)
    assert(state.events[#state.events].name=="exposures_treated")
end

do
    local claimed
    local queue,state=fixture(0.05,{authorizeHandoff=function(_,_,complete)
        claimed=complete
        return "pending"
    end})
    state.expose(1)
    state.time=state.time+Journal.WINDOW_TICKS
    queue:tickExposures()
    state.time=state.time-HOUR
    claimed(true)
    assert(queue:snapshot().records[1].status=="clock_rewound" and state.calls==0)
end

print("Emergency contraception window, hidden draws, restored exposures and existing pregnancy checks passed")
