local Speech=require("SceneZOIPregnancy.SessionSpeech")
local requests,report,results,callbacks={},{},{},{}
local api=Speech.new({shared=function() return true end,controlled=function() return "1" end,
    say=function() error("Managed speech reached the legacy renderer") end,
    report=function(name,row) report[#report+1]=name..":"..tostring(row.speaker_id) end,
    request=function(op,args,cb)
        requests[#requests+1]={op,args}
        if op=="register_integration" then cb({ok=true}) else callbacks[op]=cb end
        return true
    end})
local ctx={session_id="s",instance_id="host",node_id="scene",revision=2,focused=true,actor_id="1",target_id="2"}
local lines={{speaker_id="2",line="ask_conceive",seconds=7.5},{speaker_id="1",line="yes_reluctant",seconds=6.25}}
local delivered=0
assert(api:play(ctx,lines,function(ok,release,key)
    assert(ok and key=="exchange.1")
    results[#results+1]=release
end,function(i) delivered=delivered+1; assert(i==delivered) end,true))
local args=requests[2][2]
assert(args.priority==100 and #args.hold_tasks==2 and args.lines[1].target_id=="1" and args.handoff_seconds==5)
local function event(state,index)
    api:onEvent({name="speech_changed",session_id="s",key=args.key,state=state,line_index=index},"host")
end
callbacks.queue_speech({ok=true,result={key=args.key,state="queued"}})
event("speaking",1)
api:onEvent({session_id="s",name="game_clock_changed",game_scale=0},"host")
event("speaking",2); event("speaking",2)
event("handoff",2); event("handoff",2)
assert(#report==2 and delivered==2 and #results==1 and #requests==2)
results[1](); results[1]()
assert(#requests==3 and requests[3][1]=="finish_speech")
event("finished",2); assert(#results==1)
assert(api:play(ctx,lines,function(ok) assert(not ok) end))
api:cancel("s"); assert(requests[#requests][1]=="cancel_speech")

local secondPair = {session_id="s",instance_id="host",node_id="scene",revision=2,
    focused=true,actor_id="3",target_id="2",task_holds={"1","2","3"}}
local secondLines = {{speaker_id="2",line="manual_remove",seconds=3.667},{speaker_id="3",line="yes",seconds=3.667}}
local firstDone, secondDone, stale = nil,nil,nil
assert(api:play(ctx,lines,function(ok) firstDone=ok end))
local firstKey = requests[#requests][2].key
assert(api:play(secondPair,secondLines,function(ok) stale=ok end))
api:cancel("s","3")
assert(stale==false and firstDone==nil and requests[#requests][1]=="queue_speech")
assert(api:play(secondPair,secondLines,function(ok) secondDone=ok end))
api:onEvent({name="speech_changed",session_id="s",key=firstKey,state="finished",line_index=2},"host")
api:tick()
local secondArgs=requests[#requests][2]
assert(firstDone and secondDone==nil and secondArgs.key~=firstKey and #secondArgs.hold_tasks==3)
assert(secondArgs.lines[1].target_id=="3" and secondArgs.lines[2].target_id=="2")
api:onEvent({name="speech_changed",session_id="s",key=secondArgs.key,state="finished",line_index=2},"host")
assert(secondDone and not api:active())
