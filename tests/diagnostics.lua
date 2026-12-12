-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local Diagnostics = require("SceneZOIPregnancy.Diagnostics")
local History = require("SceneZOIPregnancy.History")
local realTime = os.time
os.time = function() return 1797108304 end
local history, reads, writes, failRead, failWrite = nil, 0, 0
local checks=0
local address = " mod_id=SceneZOIPregnancy_77FD0233 section=pregnancy_runtime key=history"
inzoi = {cli={execute=function(command)
    if command=="ui.find window=ChoiceCardPopup role=button" then
        checks=checks+1
        if checks==1 then return false,"No visible window matches" end
        local portrait = '{"ui_type":"ChoiceCardPopup","ref":"widget/portrait/BW_Button_Image"}'
        local both = portrait .. "," .. portrait
        if checks==2 then return true, "", "[" .. both .. "]" end
        return true, "", "[" .. both .. ',{"ui_type":"ChoiceCardPopup","ref":"widget/BW_Button_1","text":"PrivateChoice"},'
            .. '{"ui_type":"ChoiceCardPopup","ref":"widget/BW_Button_2"}]'
    end
    if command == "uimod.cfg_load" .. address then
        reads = reads + 1
        if failRead then return false, "busy" end
        if history == nil then return false, "Key not found" end
        return true, "", Json.encode({value=history})
    end
    local prefix = "uimod.cfg_save" .. address .. ' value="'
    assert(command:sub(1,#prefix)==prefix and command:sub(-1)=='"')
    local value = command:sub(#prefix+1,-2)
    assert(not value:find('"') and #value <= 131072)
    writes = writes + 1
    if failWrite then error("native failure") end
    history = value
    return true
end}}
local original = print
print = function() end
local client = History.new()
local failSend = true
inzoi.message = {send_to_client=function(id, kind, packet)
    assert(id == 101 and kind == History.MESSAGE and #packet <= 12000)
    if failSend then return false end
    client.receive(packet)
    return true
end}
local function runtime()
    local sim = Diagnostics.new()
    return {report=sim.report, flush=function(now)
        sim.flush(now, 101)
        client.flush(now)
    end}
end
local log = runtime()
log.report("test_first", {session_id="test.1", defer=false, detail={name="PrivateName",
    role="wearer", error="C:/Users/example", card='bad"\nstring', score=-1}})
log.flush(0)
assert(writes == 0)
failSend=false
log.flush()
assert(reads==1 and writes==1 and history:find("event=test_first") and history:find("defer=false"))
assert(history:find("role=wearer") and not history:find("PrivateName") and not history:find("example")
    and not history:find("bad") and history:find("score=-1",1,true))
log.report("test_second", {})
log.flush(os.time())
assert(writes==1)
log.flush(os.time()+1)
log.flush(os.time()+2)
assert(writes==2 and history:find("test_second"))
client = History.new()
local reload = runtime()
failRead=true
reload.report("test_third", {})
reload.flush(4)
assert(writes==2 and history:find("test_first"))
failRead, failWrite=false,true
reload.flush(9)
assert(writes==3 and not history:find("test_third"))
failWrite=false
reload.flush(14)
assert(writes==4 and history:find("test_first") and history:find("test_third"))
for i=1,600 do reload.report("row", {i=i}); if i%100==0 then reload.flush() end end
reload.flush()
assert(select(2,history:gsub("\n",""))==512 and not history:find("test_first") and history:find("i=600"))
for i=1,500 do reload.report("large", {a=("a"):rep(145),b=("b"):rep(145),i=i}); if i%100==0 then reload.flush() end end
reload.flush()
assert(#history<=131072 and not history:find("event=row") and history:find("i=500"))
local now=os.time()+2
reload.report("protection_prompt_shown", {session_id="qa.1"})
reload.flush(now)
reload.flush(now)
reload.flush(now+1)
reload.flush(now+2)
assert(checks==3 and history:find("controls=0 answers=0") and history:find("controls=2 answers=0")
    and history:find("controls=4 answers=2") and not history:find("PrivateChoice") and not history:find("widget"))
client=History.new()
client.receive('forged event=test "extra"\n')
client.flush(now+3)
assert(not history:find("forged") and checks==3)
os.time = realTime
print = original
