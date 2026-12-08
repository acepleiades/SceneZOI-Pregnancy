-- SPDX-License-Identifier: GPL-3.0-only
local Staged = require("SceneZOIPregnancy.StagedProtection")
local HOST, ADDON, SESSION = "host.1", "scenezoi.pregnancy", "session.1"
local POLICY = "barrier_protection.external"

local function fixture(mode, controlled, origin)
    local data = {mode=mode, controlled=controlled, calls={}, records={}, allow=true}
    local staged = Staged.new({
        addonId=ADDON, supports=function() return true end, registered=function() return true end,
        adults=function() return true end, controlled=function() return data.controlled end,
        jitter=function() return 0 end, mode=function() return data.mode end,
        manuallyAsked=function() return data.manual == true end, yieldPanel=function() end,
        authority=function(id) return {autonomy_enabled=id~=data.disabledZoi, allow_pregnancy=data.allow} end,
        profile=function() return {available=true,traits={Romantic=true,Needy=true},closeness=2,positive=true} end,
        request=function(op,args)
            data.calls[#data.calls+1] = {op=op,args=args}
            if op == "set_participant_policy" then
                assert(not data.change, "duplicate policy write")
                data.change = args
                return "client.1.2"
            end
            return true
        end,
        report=function(kind,payload) data.records[#data.records+1]={kind=kind,payload=payload} end,
    })
    local row = {on=false,auto=true,policy_revision=0}
    local snap = {
        name="node_entered", phase="playing", node_kind="loop", content_rating="EXPLICIT",
        id=SESSION, session_id=SESSION, node_id="test.opening", revision=1, focused=controlled=="101" or controlled=="202",
        addon_id="hzoi.gameplay",
        start_origin={source="addon",operation="start_autonomous_scene",background=true,planned=true,initiator_id="101"},
        addon_context={["hzoi.gameplay"]={version=1,invitation_origin=origin,initiator_id="101",
            stage_intent={version=1,participant_ids={"101","202"},contact_action="vaginal_sex",
                lead_in_stage=2,preferred_contact_stage=3,late_stage=4}}},
        plan={stage=2,stage_count=4,auto_mode=true}, result_facts={playing_seconds=10},
        participants={{id="101",body="male",role="a"},{id="202",body="female",role="b"}},
        participant_policies={[POLICY]={visible=true,participants={["101"]=row},delegates={ADDON}}},
    }
    data.event = function() staged:onEvent(snap,HOST) end
    data.authority = function(host, actor, target)
        return staged:conceptionAuthority(snap, host or HOST, actor or "101", target or "202")
    end
    data.snapshot, data.row = snap, row
    return data
end

local disabled = fixture("off","101","player")
disabled.event()
assert(not disabled.change and #disabled.records==0)

local blocked = fixture("full","101","player")
blocked.allow=false
blocked.event()
assert(not blocked.change and #blocked.records==0)

local paused = fixture("full","101","player")
paused.snapshot.game_scale=0
paused.event()
assert(not paused.change and #paused.records==0)

local full = fixture("full","101","player")
full.event()
assert(full.change.expected_on==false and full.change.expected_auto and full.change.scope.other_id=="202")
assert(#full.records==1 and full.records[1].payload.answer_origin=="autonomy")
full.row.scope={action="vaginal_sex",other_id="202"}
full.row.change={addon_id=ADDON,request_id="client.1.2"}
full.row.policy_revision=1
full.snapshot.name="addon_control_changed"
full.event()
assert(full.records[2].kind=="staged_protection_committed" and full.records[2].payload.stage==2)
assert(not full.authority(), "A dormant lead-in receipt must not authorize conception")
full.snapshot.node_id, full.snapshot.plan.stage, full.snapshot.revision = "test.contact",3,2
full.snapshot.actions={{type="vaginal_sex",actor="a",target="b"}}
full.row.auto=false
full.snapshot.name="node_entered"
full.event()
assert(full.records[3].kind=="staged_protection_active" and full.records[3].payload.stage==3)
assert(#full.authority()==2)
assert(not full.authority("other-host") and not full.authority(HOST,"101","303"))
full.disabledZoi="202"
assert(not full.authority())
full.disabledZoi=nil
full.row.change.request_id="foreign"
assert(not full.authority(), "Only the mod's exact accepted request confers authority")
full.row.change.request_id="client.1.2"
full.row.scope.other_id="303"
assert(not full.authority())

local npc = fixture("npc_only","101","player")
npc.event()
assert(not npc.change and npc.records[1].payload.outcome=="player_reply_required")
npc.snapshot.name="panel_action_clicked"
npc.snapshot.panel_action={action_id="protection.autonomy.accept"}
npc.event()
assert(npc.change and npc.records[2].payload.answer_origin=="player")
npc.snapshot.node_id, npc.snapshot.plan.stage, npc.snapshot.revision = "test.contact",3,2
npc.snapshot.actions={{type="vaginal_sex",actor="a",target="b"}}
npc.row.auto=false
npc.row.scope={action="vaginal_sex",other_id="202"}
npc.row.change={addon_id=ADDON,request_id="client.1.2"}
assert(#npc.authority()==1 and npc.authority()[1]=="202", "A player's answer is not an autonomous decision by that Zoi")

local changed = fixture("npc_only","101","player")
changed.event()
changed.controlled="202"
changed.snapshot.name="panel_action_clicked"
changed.snapshot.panel_action={action_id="protection.autonomy.accept"}
changed.event()
assert(not changed.change)

local optedOut = fixture("npc_only","101","player")
optedOut.event()
optedOut.mode = "off"
optedOut.snapshot.name = "panel_action_clicked"
optedOut.snapshot.panel_action = {action_id="protection.autonomy.accept"}
optedOut.event()
assert(not optedOut.change and optedOut.calls[#optedOut.calls].op=="clear_panel_action")

local pinned = fixture("npc_only","101","player")
pinned.event()
pinned.row.auto = false
pinned.snapshot.name = "panel_action_clicked"
pinned.snapshot.panel_action = {action_id="protection.autonomy.accept"}
pinned.event()
assert(not pinned.change and pinned.calls[#pinned.calls].op=="clear_panel_action")

local declined = fixture("npc_only","101","player")
declined.event()
declined.snapshot.name="panel_action_clicked"
declined.snapshot.panel_action={action_id="protection.autonomy.refuse"}
declined.event()
assert(not declined.change and declined.records[2].payload.outcome=="no")

local background = fixture("npc_only","909","npc")
background.event()
assert(background.change and background.records[1].payload.encounter_origin=="hzoi_npc")

local manual = fixture("full","101","player")
manual.row.auto=false
manual.event()
assert(not manual.change)
