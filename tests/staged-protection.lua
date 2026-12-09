-- SPDX-License-Identifier: GPL-3.0-only
local Staged = require("SceneZOIPregnancy.StagedProtection")
local HOST, ADDON, SESSION = "host.1", "scenezoi.pregnancy", "session.1"
local POLICY = "barrier_protection.external"

local function fixture(mode, controlled, origin)
    local data = {mode=mode, controlled=controlled, calls={}, records={}, allow=true, committed={}}
    local staged = Staged.new({
        addonId=ADDON, supports=function() return true end, registered=function() return true end,
        adults=function() return true end, controlled=function() return data.controlled end,
        jitter=function() return 0 end, mode=function() return data.mode end,
        manuallyAsked=function() return data.manual == true end,
        authority=function(id, entry)
            return {autonomy_enabled=entry == true and id~=data.disabledZoi, allow_pregnancy=data.allow}
        end,
        profile=function(id)
            return data.profiles and data.profiles[id]
                or {available=true,traits={Romantic=true,Needy=true},closeness=2,positive=true}
        end,
        converse=function(ctx,result,_,settle,delivered)
            data.dialogue = {context=ctx,result=result,settle=settle,delivered=delivered}
            return true
        end,
        committed=function(ctx,result)
            data.committed[#data.committed+1] = {context=ctx,result=result}
        end,
        request=function(op,args,complete)
            assert(op ~= "set_panel_action" and op ~= "clear_panel_action", "Never add Pregnancy buttons")
            data.calls[#data.calls+1] = {op=op,args=args}
            if op == "set_participant_policy" then
                assert(not data.change, "duplicate policy write")
                data.change = args
                return "client.1.2"
            elseif op == "get_session" then
                if data.deferProof then data.reply = complete
                else complete({ok=true,instance_id=HOST,result={session=data.snapshot}}) end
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
        participants={{id="101",body="male",role="a",autonomy_at_entry=true},
            {id="202",body="female",role="b",autonomy_at_entry=true}},
        participant_policies={[POLICY]={visible=true,participants={["101"]=row},delegates={ADDON}}},
    }
    data.event = function() staged:onEvent(snap,HOST) end
    data.settle = function(shown) data.dialogue.settle(shown) end
    data.authority = function(host, actor, target)
        return staged:conceptionAuthority(snap, host or HOST, actor or "101", target or "202")
    end
    data.takeProposal = function(chooser, host)
        return staged:takePlayerProposal({session_id=SESSION, instance_id=host or HOST,
            actor_id="101",target_id="202",origin="hzoi_"..origin}, chooser)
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

local unknownAuthority = fixture("npc_only","101","player")
unknownAuthority.snapshot.participants[2].autonomy_at_entry = nil
unknownAuthority.event()
assert(not unknownAuthority.dialogue and #unknownAuthority.records==0)

local full = fixture("full","101","player")
full.event()
assert(full.dialogue.result.status=="yes" and not full.change)
full.settle(true)
assert(full.change.expected_on==false and full.change.expected_auto and full.change.scope.other_id=="202")
assert(full.calls[1].op=="get_session" and full.calls[2].op=="set_participant_policy")
full.settle(true)
assert(#full.records==1 and full.records[1].payload.answer_origin=="autonomy")
full.row.scope={action="vaginal_sex",other_id="202"}
full.row.change={addon_id=ADDON,request_id="client.1.2"}
full.row.policy_revision=1
full.snapshot.name="addon_control_changed"
full.event()
assert(full.records[2].kind=="staged_protection_committed" and full.records[2].payload.stage==2)
assert(#full.committed==0)
assert(not full.authority(), "A dormant lead-in receipt must not authorize conception")
full.snapshot.node_id, full.snapshot.plan.stage, full.snapshot.revision = "test.contact",3,2
full.snapshot.actions={{type="vaginal_sex",actor="a",target="b"}}
full.row.auto=false
full.snapshot.name="node_entered"
full.event()
assert(full.records[3].kind=="staged_protection_active" and full.records[3].payload.stage==3)
full.event()
assert(#full.committed==1 and full.committed[1].context.stage==3)
assert(#full.authority()==2)
assert(not full.authority("other-host") and not full.authority(HOST,"101","303"))
full.disabledZoi="202"
assert(not full.authority())
full.disabledZoi=nil
full.allow=false
assert(not full.authority(), "Current Allow Pregnancy must still permit a committed autonomous decision")
full.allow=true
full.mode="npc_only"
assert(not full.authority(), "A controlled Zoi must still have Full enabled")
full.mode="full"
full.row.change.request_id="foreign"
assert(not full.authority(), "Only the mod's exact accepted request confers authority")
full.row.change.request_id="client.1.2"
full.row.scope.other_id="303"
assert(not full.authority())

local npc = fixture("npc_only","101","player")
npc.event()
assert(not npc.change and npc.records[1].payload.outcome=="player_reply_required")
npc.settle(true)
npc.event()
assert(not npc.change and #npc.records==1 and #npc.calls==0,
    "A request to the controlled Zoi waits for their actual Barrier switch")

local function contact(data, stage, node)
    data.snapshot.plan.stage, data.snapshot.node_id = stage, node
    data.snapshot.revision = stage
    data.snapshot.actions = {{type="vaginal_sex",actor="a",target="b"}}
    data.snapshot.result_facts.playing_seconds = 10 * stage
    data.row.on = true
    data.snapshot.name = "node_entered"
    data.event()
end

for _, laterNode in ipairs({"test.contact", "test.other_contact"}) do
    local pending = fixture("npc_only","101","player")
    contact(pending, 3, "test.contact")
    assert(pending.dialogue.result.status=="player_reply_required" and not pending.takeProposal("101"))
    pending.dialogue.delivered(1)
    pending.snapshot.name = "plan_stage_changed"
    pending.event()
    contact(pending, 4, laterNode)
    assert(#pending.records == 1 and not pending.change, "Do not repeat an unanswered request on stage change")
    assert(not pending.takeProposal("202") and not pending.takeProposal("101","other-host"))
    assert(pending.takeProposal("101").asker_id == "202")
    assert(not pending.takeProposal("101"), "Only the actual responder can consume the request, once")
end

local unheard = fixture("npc_only","101","player")
contact(unheard, 3, "test.contact")
unheard.settle(false)
contact(unheard, 4, "test.other_contact")
assert(#unheard.records == 2 and unheard.dialogue.result.attempt == 1)

local hesitant = fixture("npc_only","909","npc")
hesitant.profiles = {
    ["101"]={available=true,closeness=2,own_high=true,traits={Adventurer=true,Cooperator=true}},
    ["202"]={available=true,closeness=1},
}
contact(hesitant, 3, "test.contact")
assert(hesitant.dialogue.result.status == "hesitate")
hesitant.dialogue.delivered(2)
hesitant.settle(false)
contact(hesitant, 4, "test.contact")
assert(#hesitant.records == 2 and hesitant.dialogue.result.attempt == 2)

local interruptedHesitation = fixture("npc_only","909","npc")
interruptedHesitation.profiles = hesitant.profiles
contact(interruptedHesitation, 3, "test.contact")
interruptedHesitation.settle(false)
contact(interruptedHesitation, 4, "test.contact")
assert(#interruptedHesitation.records == 1, "Without a delivered hesitant reply do not repeat the opener")

local changed = fixture("full","101","player")
changed.event()
changed.controlled="202"
changed.settle(true)
assert(not changed.change)

local optedOut = fixture("full","101","player")
optedOut.event()
optedOut.mode = "off"
optedOut.settle(true)
assert(not optedOut.change)

local pinned = fixture("full","101","player")
pinned.event()
pinned.row.policy_revision=1
pinned.settle(true)
assert(not pinned.change, "The wearer's policy revision is guarded across the dialogue")

local interrupted = fixture("full","101","player")
interrupted.event()
interrupted.settle(false)
assert(not interrupted.change and #interrupted.calls==0)

local navigated = fixture("full","101","player")
navigated.deferProof=true
navigated.event()
navigated.settle(true)
navigated.snapshot.name = "node_leaving"
navigated.event()
navigated.reply({ok=true,instance_id=HOST,result={session=navigated.snapshot}})
assert(not navigated.change)

local wrongHost = fixture("full","101","player")
wrongHost.deferProof=true
wrongHost.event()
wrongHost.settle(true)
wrongHost.reply({ok=true,instance_id="other-host",result={session=wrongHost.snapshot}})
assert(not wrongHost.change)

local background = fixture("npc_only","909","npc")
background.event()
assert(background.dialogue.context.focused==false)
background.settle(true)
assert(background.change and background.records[1].payload.encounter_origin=="hzoi_npc")

local manual = fixture("full","101","player")
manual.snapshot.start_origin = {source="manual_picker",operation="start",background=false,planned=false,initiator_id="101"}
manual.snapshot.addon_id, manual.snapshot.addon_context, manual.snapshot.plan = nil,nil,nil
manual.snapshot.actions = {{type="vaginal_sex",actor="a",target="b"}}
manual.snapshot.task_state = {{participant_id="101",task_id="excitement",percent=75}}
manual.row.on=true
manual.event()
assert(manual.dialogue.context.beat=="late" and manual.dialogue.context.origin=="manual_picker")
manual.settle(true)
assert(manual.change.expected_on==true and manual.change.scope.other_id=="202")
manual.row.on, manual.row.auto = false,false
manual.row.scope={action="vaginal_sex",other_id="202"}
manual.row.change={addon_id=ADDON,request_id="client.1.2"}
manual.event()
assert(#manual.authority()==2 and #manual.committed==1)

local superseded = fixture("full","101","player")
superseded.event()
superseded.manual=true
superseded.settle(true)
assert(not superseded.change)

-- The initiator may be the spectator. Consent follows the anatomical roles,
-- including when the animation is led by the recipient.
local group = fixture("full", "303", "player")
local snap = group.snapshot
snap.participants[3] = {id="303",role="guest",body="female",autonomy_at_entry=true}
snap.participants[4] = {id="404",role="guest2",body="male"}
snap.focused = true
snap.start_origin = {source="manual_picker",operation="start",planned=false,background=false,initiator_id="303"}
snap.plan, snap.addon_id = nil, nil
group.row.on = true
snap.actions = {{type="vaginal_sex",actor="a",target="b",performer="b"},
    {type="anal_sex",actor="guest2",target="guest"}}
group.event()
assert(group.dialogue.context.actor_id=="101" and group.dialogue.context.target_id=="202")
group.settle(true)
assert(group.change.scope.other_id=="202")
group.row.on, group.row.auto = false, false
group.row.scope, group.row.change = group.change.scope, {addon_id=ADDON,request_id="client.1.2"}
group.event()
assert(group.authority(HOST,"101","202"))
group.row.on, group.row.auto = true, true
snap.actions[1].target, snap.node_id, snap.revision = "guest","test.switch",2
group.change, group.dialogue = nil,nil
group.row.change.addon_id = "some.other.addon"
group.event()
assert(not group.dialogue, "Never displace another add-on's choice")
group.row.change.addon_id = ADDON
group.event()
assert(group.dialogue.context.target_id=="303" and not group.authority(HOST,"101","202"))
group.settle(true)
assert(group.change.scope.other_id=="303")
group.row.on, group.row.auto = false,false
group.row.scope = group.change.scope
group.event()
assert(group.authority(HOST,"101","303"))
snap.actions[1].target, snap.node_id, snap.revision = "b","test.return",3
group.row.on, group.row.auto = true,true
group.change, group.dialogue = nil,nil
group.event()
assert(not group.dialogue and group.change.scope.other_id=="202", "Restore only the returning pair's own agreement")

-- An offscreen group invitation does not identify a couple until contact.
local offscreen = fixture("npc_only", "909", "npc")
local planned = offscreen.snapshot
planned.participants[3] = {id="303", role="guest", body="female", autonomy_at_entry=true}
planned.addon_context["hzoi.gameplay"].stage_intent.participant_ids[3] = "303"
offscreen.event()
assert(not offscreen.dialogue and not offscreen.change)
planned.plan.stage, planned.node_id, planned.revision = 3, "test.group.contact", 2
planned.actions = {{type="vaginal_sex", actor="a", target="guest", performer="guest"}}
offscreen.row.on = true
offscreen.event()
assert(offscreen.dialogue.context.focused==false and offscreen.dialogue.context.target_id=="303")
offscreen.settle(true)
assert(offscreen.change.scope.other_id=="303")
