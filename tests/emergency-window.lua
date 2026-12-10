-- SPDX-License-Identifier: GPL-3.0-only
local Queue = require("SceneZOIPregnancy.AttemptQueue")
local Journal = require("SceneZOIPregnancy.Journal")

local HOST, ACTOR, TARGET = "host.1", "101", "202"
local ORIGIN = {source="manual_picker",operation="start",background=false,planned=false,initiator_id=ACTOR}
local HOUR = 60 * 600000000

local function fixture(draw, options)
    options = options or {}
    local state = {time=630000000000000000, draws=0, calls=0, ready=true, native="available", events={}}
    state.receipts = {}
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
        cachedExposure=function(row) return row.session_id~=state.uncached end,
        windowReceipts=options.windowReceipts,
        doseReceipts={
            stamp=function(row)
                if state.stampFails then return nil end
                state.receipts[row.session_id] = row.exposed_at
                return true
            end,
            has=function(row)
                if state.receiptsUnavailable then return nil end
                return state.receipts[row.session_id] == row.exposed_at
            end,
        },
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
    local queue,state=fixture(0)
    state.expose(1)
    state.time=state.time+HOUR
    state.expose(2)
    assert(queue:canTreat(TARGET) and queue:treat(TARGET)=="treated")
    assert(queue:treat(TARGET)=="window_closed" and not queue:canTreat(TARGET))
    assert(state.calls==0)
    local snapshot=queue:snapshot()
    for _, row in ipairs(snapshot.records) do assert(row.treated and row.draw==0) end
    assert(queue:restore(snapshot))
    state.time=state.time+Journal.WINDOW_TICKS
    queue:tickExposures()
    assert(state.calls==0 and state.draws==2)
    for _, row in ipairs(queue:snapshot().records) do assert(row.status=="prevented_by_dose") end
    state.expose(3)
    assert(queue:canTreat(TARGET), "A later encounter has its own window")
    state.time=state.time+Journal.WINDOW_TICKS
    queue:tickExposures()
    assert(state.calls==1 and queue:snapshot().records[3].status=="started")
end

do
    local queue,state=fixture(0.099)
    state.expose(1)
    assert(queue:restore(queue:snapshot()))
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
    local queue,state=fixture(0.15)
    state.expose(1)
    assert(queue:restore(queue:snapshot()))
    state.time=state.time+Journal.WINDOW_TICKS
    queue:tickExposures()
    local row=queue:snapshot().records[1]
    assert(state.calls==0 and state.draws==1 and row.status=="roll_missed" and row.draw==0.15)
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
    local queue,state=fixture(0.05)
    state.expose(1)
    local staleSnapshot=queue:snapshot()
    state.uncached="session.1"
    assert(not queue:canTreat(TARGET) and queue:treat(TARGET)=="journal_unconfirmed" and next(state.receipts)==nil)
    state.uncached=nil
    state.stampFails=true
    assert(queue:treat(TARGET)=="treatment_unconfirmed" and not queue:snapshot().records[1].treated)
    state.stampFails=false
    assert(queue:treat(TARGET)=="treated" and state.events[#state.events].name=="exposures_treated")

    -- The game saved the native receipt after completion while the UI still
    -- held the untreated snapshot. The same draw and deadline must apply.
    assert(queue:restore(staleSnapshot) and not staleSnapshot.records[1].treated)
    assert(not queue:canTreat(TARGET))
    state.time=state.time+Journal.WINDOW_TICKS
    state.receiptsUnavailable=true
    queue:tickExposures()
    assert(queue:snapshot().records[1].status=="exposure_open" and state.calls==0)
    state.receiptsUnavailable=false
    queue:tickExposures()
    queue:tickExposures()
    local row=queue:snapshot().records[1]
    assert(row.status=="prevented_by_dose" and row.treated and row.draw==0.05)
    assert(row.exposed_at==staleSnapshot.records[1].exposed_at and state.draws==1 and state.calls==0)
    assert(state.events[#state.events-1].name=="dose_recovered")

    -- Loading a pre-dose branch has the same journal row but no native receipt.
    state.receipts={}
    assert(queue:restore(staleSnapshot))
    queue:tickExposures()
    assert(queue:snapshot().records[1].status=="started" and state.calls==1)
end

do
    local queue,state=fixture(0.05)
    state.expose(1)
    state.expose(2)
    state.uncached="session.2"
    assert(not queue:canTreat(TARGET) and queue:treat(TARGET)=="journal_unconfirmed")
    assert(next(state.receipts)==nil, "The dose waits until all eligible exposures are in the save view")
    state.uncached=nil
    assert(queue:canTreat(TARGET) and queue:treat(TARGET)=="treated")
    for _, row in ipairs(queue:snapshot().records) do assert(row.treated) end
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

do
    local captured, reads = {}, 0
    local windows = {
        stamp=function(row)
            local copy = {}
            for k,v in pairs(row) do copy[k]=v end
            copy.status="exposure_open"
            captured[#captured+1]=copy
            return true
        end,
        read=function() reads=reads+1; return captured end,
        reset=function() end,
    }
    local queue,state=fixture(0.04,{windowReceipts=windows})
    state.expose(1)
    state.expose(2)
    local open=queue:snapshot()
    assert(#captured==2)
    -- The save view got only the first pending row. Both clean Exits were
    -- already in the native save with their exact draw and original time.
    local first=open.records[1]
    local pending={instance_id=first.instance_id,session_id=first.session_id,actor_id=ACTOR,target_id=TARGET,
        event_index=first.event_index,completion_index=first.completion_index,status="pending_cleanup",draw=first.draw}
    assert(queue:restore({version=1,records={pending}}))
    state.ready=false
    queue:tickExposures()
    assert(reads==0)
    state.ready=true
    queue:tickExposures()
    queue:tickExposures()
    assert(reads==1 and state.draws==2 and queue:canTreat(TARGET))
    local recovered=queue:snapshot()
    assert(#recovered.records==2)
    for i,row in ipairs(recovered.records) do
        for k,v in pairs(open.records[i]) do assert(row[k]==v,k) end
    end
    assert(queue:treat(TARGET)=="treated")
    assert(queue:restore(queue:snapshot()))
    state.time=state.time+Journal.WINDOW_TICKS
    queue:tickExposures()
    assert(state.calls==0 and state.draws==2)
    for _, row in ipairs(queue:snapshot().records) do assert(row.status=="prevented_by_dose") end
    assert(queue:restore(queue:snapshot()))
    queue:tickExposures()
    assert(not queue:canTreat(TARGET) and state.calls==0)

    -- A save before clean Exit, an older branch or an interrupted Exit has
    -- no native receipt for that event. None can promote a pending row.
    captured={}
    assert(queue:restore({version=1,records={pending}}))
    queue:tickExposures()
    assert(queue:snapshot().records[1].status=="pending_cleanup" and state.calls==0)
    captured={open.records[1]}
    for _,status in ipairs({"save_interrupted","handoff_claimed","started"}) do
        pending.status=status
        assert(queue:restore({version=1,records={pending}}))
        queue:tickExposures()
        assert(queue:snapshot().records[1].status==status and state.calls==0)
    end
    pending.status,pending.draw="pending_cleanup",0.9
    assert(queue:restore({version=1,records={pending}}))
    queue:tickExposures()
    assert(queue:snapshot().records[1].status=="pending_cleanup" and state.calls==0)
end
