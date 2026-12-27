-- SPDX-License-Identifier: GPL-3.0-only
local Staged = require("SceneZOIPregnancy.StagedProtection")
local HOST, ADDON, SESSION = "host.1", "scenezoi.pregnancy", "session.1"
local POLICY = "barrier_protection.external"

local function fixture(controlled, origin)
    local data = {controlled=controlled, calls={}, records={}, diagnostics={}, committed={}}
    local staged = Staged.new({
        addonId=ADDON, supports=function() return true end, registered=function() return true end,
        pairScopes=function() return data.pairScopes == true end,
        pregnancyKnown=function(id) return data.knownPregnancy == id end,
        adults=function() return true end, controlled=function() return data.controlled end,
        jitter=function() data.draws=(data.draws or 0)+1; return 0 end,
        manuallyAsked=function(session, actor, target)
            assert(session == SESSION and actor == "101" and target)
            return data.manual == true or data.manualTarget == target
        end,
        authority=function(id, entry)
            return {autonomy_enabled=entry == true and id~=data.disabledZoi,
                allow_pregnancy=not data.disallowPregnancy and id~=data.disallowedZoi}
        end,
        profile=function(id)
            return data.profiles and data.profiles[id]
                or {available=true,traits={Romantic=true,Needy=true},closeness=2,positive=true}
        end,
        prompt=function(ctx,pending,_,answer)
            data.opens=(data.opens or 0)+1
            if data.bridge then return data.bridge(ctx,pending,answer) end
            if data.reject then data.deferred=pending; return false,data.reject end
            assert(not data.prompt or data.prompt.closed, "Do not show two protection prompts at once")
            local prompt = {context=ctx,pending=pending,answer=answer}
            data.prompt = prompt
            return function()
                assert(not prompt.closed, "Close the prompt once")
                prompt.closed = true
            end
        end,
        converse=function(ctx,result,_,settle,delivered)
            data.dialogue = {context=ctx,result=result,settle=settle,delivered=delivered}
            return true
        end,
        cancelSpeech=function(session, actor)
            assert(session == SESSION and actor == "101")
            data.cancelled = true
        end,
        committed=function(ctx,result)
            data.committed[#data.committed+1] = {context=ctx,result=result}
        end,
        request=function(op,args,complete)
            assert(op ~= "set_panel_action" and op ~= "clear_panel_action", "Protection prompts use the modal")
            data.calls[#data.calls+1] = {op=op,args=args}
            if op == "set_participant_policy" then
                assert(not data.change, "duplicate policy write")
                data.change = args
                data.writeReply = complete
                if data.pairScopes then
                    data.writes = (data.writes or 0) + 1
                    return "client.1." .. tostring(data.writes + 1)
                end
                return "client.1.2"
            elseif op == "get_session" then
                if data.deferProof then data.reply = complete
                else complete({ok=true,instance_id=HOST,result={session=data.snapshot}}) end
            end
            return true
        end,
        report=function(kind,payload) data.records[#data.records+1]={kind=kind,payload=payload} end,
        diagnose=function(kind,payload)
            assert(kind=="protection_opportunity")
            data.diagnostics[#data.diagnostics+1]=payload
        end,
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
    data.tick = function(now) staged:tick(now or 1) end
    data.settle = function(shown) data.dialogue.settle(shown) end
    data.authority = function(host, actor, target)
        return staged:conceptionAuthority(snap, host or HOST, actor or "101", target or "202")
    end
    data.snapshot, data.row = snap, row
    return data
end

local disabled = fixture("101","player")
disabled.snapshot.participants[1].autonomy_at_entry = false
disabled.snapshot.participants[2].autonomy_at_entry = false
disabled.event()
assert(not disabled.change and #disabled.records==0)
disabled.event()
assert(#disabled.diagnostics==1 and disabled.diagnostics[1].reason=="no_authorized_asker_and_responder"
    and disabled.diagnostics[1].wearer_authority.entry_autonomy==false,
    "Record missing authority once per scene, pair and beat, preserving false settings")

local pregnant = fixture("101", "player")
pregnant.knownPregnancy = "202"
pregnant.event()
assert(not pregnant.dialogue and not pregnant.prompt and #pregnant.calls == 0,
    "A discovered pregnancy needs no lead-in negotiation")
pregnant.row.on = true
pregnant.snapshot.plan.stage = 3
pregnant.snapshot.actions = {{type="vaginal_sex", actor="a", target="b"}}
pregnant.event()
assert(not pregnant.dialogue and not pregnant.prompt and #pregnant.calls == 0,
    "An explicit request to keep protection stays free of automatic pregnancy dialogue")

local blocked = fixture("101","player")
blocked.disallowPregnancy=true
blocked.event()
assert(not blocked.change and #blocked.records==0)

do
    local d = fixture("101", "player")
    local rule = {on=false, addon_id="effects", rule_id="reckless"}
    d.row.auto_by_partner = {["202"]={vaginal_sex=rule}}
    d.event()
    assert(not d.dialogue and not d.prompt and d.diagnostics[1].reason == "protection_already_off",
        "A lead-in must look ahead to the actual pair's vaginal protection")
    d.row.auto_by_partner = nil
    d.event()
    assert(d.dialogue, "An expired override leaves this beat available")
    d.row.auto_by_partner = {["202"]={vaginal_sex=rule}}
    d.event()
    d.settle(true)
    assert(d.cancelled and not d.change, "A stale reply cannot override a new AUTO rule")
end

do
    local d = fixture("101", "player")
    d.snapshot.actions = {{type="vaginal_sex", actor="a", target="b"}}
    d.snapshot.plan.stage, d.row.on, d.disallowedZoi = 3, true, "101"
    d.row.auto_by_partner = {["303"]={vaginal_sex={on=false}}}
    d.event()
    assert(d.prompt, "Another partner has an independent AUTO result")
    d.row.auto_by_partner["202"] = {vaginal_sex={on=true, addon_id="sti", rule_id="cover",
        flags={["scenezoi.pregnancy.infertile"]=true}}}
    d.event()
    assert(d.prompt.closed and not d.change and not d.dialogue,
        "Changing eligibility closes a pending prompt even when the STI rule still wins")
end

local blockedNpc = fixture("101","player")
blockedNpc.disallowedZoi="202"
blockedNpc.event()
assert(not blockedNpc.dialogue and #blockedNpc.records==0, "An unpossessed partner with Allow Pregnancy OFF cannot decide")
blockedNpc.disallowedZoi=nil
blockedNpc.event()
assert(blockedNpc.dialogue.result.status=="yes", "An unavailable decision does not consume the stage's opportunity")

local paused = fixture("101","player")
paused.snapshot.game_scale=0
paused.event()
assert(not paused.change and #paused.records==0)

local manualNavigation = fixture("101", "player")
manualNavigation.snapshot.plan.auto_mode = false
manualNavigation.event()
assert(not manualNavigation.dialogue and not manualNavigation.change,
    "Auto Mode off cannot start a new planned negotiation")

local unknownAuthority = fixture("101","player")
unknownAuthority.snapshot.participants[2].autonomy_at_entry = nil
unknownAuthority.event()
assert(not unknownAuthority.dialogue and #unknownAuthority.records==0)

local full = fixture("101","player")
full.event()
assert(full.dialogue.result.status=="yes" and not full.change)
assert(full.dialogue.result.asker_id=="101", "A controlled Zoi with both native options ON can initiate the exchange")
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
full.disallowedZoi="202"
assert(not full.authority(), "The unpossessed partner must still allow pregnancy")
full.disallowedZoi="101"
assert(not full.authority(), "The controlled partner must still allow pregnancy")
full.disallowedZoi=nil
assert(#full.authority()==2)
full.row.change.request_id="foreign"
assert(not full.authority(), "Only the mod's exact accepted request confers authority")
full.row.change.request_id="client.1.2"
full.row.scope.other_id="303"
assert(not full.authority())

local npc = fixture("101","player")
npc.disallowedZoi="101"
npc.event()
assert(not npc.change and npc.records[1].payload.outcome=="player_reply_required")
assert(npc.diagnostics[1].controlled_id=="101" and npc.diagnostics[1].partner_authority.allow_pregnancy
    and npc.diagnostics[1].evaluation.partner.answer_origin=="player")
assert(npc.prompt.pending.asker_id=="202" and npc.prompt.pending.responder_id=="101" and not npc.dialogue)
local offer = npc.prompt
npc.event()
assert(npc.prompt==offer and not npc.change and #npc.records==1 and #npc.calls==0,
    "A request waits for the player to answer the modal")
npc.snapshot.game_scale=0
offer.answer(true)
assert(offer.closed and npc.dialogue.result.status=="yes" and npc.dialogue.result.player_answer
    and npc.dialogue.result.answer_origin=="player" and not npc.change,
    "A Yes answer can arrive while gameplay is paused and must finish the spoken response before changing protection")
offer.answer(false)
assert(npc.dialogue.result.status=="yes" and #npc.calls==1, "An answered prompt ignores further clicks")
npc.snapshot.game_scale=1
npc.settle(true)
assert(npc.change.scope.other_id=="202" and npc.change.expected_on==false)
npc.row.scope=npc.change.scope
npc.row.change={addon_id=ADDON,request_id="client.1.2"}
npc.snapshot.name="addon_control_changed"
npc.event()
assert(not select(2, npc.authority()), "An agreement in the lead-in is dormant until the pair makes contact")
npc.snapshot.node_id, npc.snapshot.plan.stage, npc.snapshot.revision = "test.contact",3,2
npc.snapshot.actions={{type="vaginal_sex",actor="a",target="b"}}
npc.row.auto=false
npc.snapshot.name="node_entered"
npc.event()
local automated, approved = npc.authority()
assert(not automated and approved==true, "A committed Yes from the player uses player conception authority")

local controlledTarget = fixture("202","player")
controlledTarget.disallowedZoi="202"
controlledTarget.event()
assert(controlledTarget.prompt.pending.status=="player_reply_required")
assert(controlledTarget.prompt.pending.asker_id=="101" and controlledTarget.prompt.pending.responder_id=="202")

local controlledAutonomyOff = fixture("101","player")
controlledAutonomyOff.snapshot.participants[1].autonomy_at_entry=false
controlledAutonomyOff.event()
assert(controlledAutonomyOff.prompt.pending.status=="player_reply_required",
    "Allow Pregnancy ON still respects the general Autonomy switch")

local function contact(data, stage, node)
    data.snapshot.plan.stage, data.snapshot.node_id = stage, node
    data.snapshot.revision = stage
    data.snapshot.actions = {{type="vaginal_sex",actor="a",target="b"}}
    data.snapshot.result_facts.playing_seconds = 10 * stage
    data.row.on = true
    data.snapshot.name = "node_entered"
    data.event()
end

local retry = fixture("101", "player")
do
    local originalTime, now = os.time, 500
    os.time = function() return now end
    local function busy(reason)
        local d = fixture("101","player")
        d.disallowedZoi = "101"
        d.reject = reason or "native_card_busy"
        contact(d, 3, "test.contact")
        assert(d.deferred and not d.prompt and not d.change)
        return d
    end
    local d=busy()
    d.event()
    assert(d.opens==1)
    now=501
    d.tick(now)
    assert(d.opens==2 and d.draws==2)
    d.reject=nil
    d.snapshot.game_scale=0
    now=530
    d.tick(now)
    assert(d.opens==2 and not d.prompt)
    d.snapshot.game_scale=1
    now=531
    d.tick(now)
    d.event()
    assert(d.opens==3 and d.prompt.pending==d.deferred and d.draws==2 and d.prompt.pending.attempt==1,
        "The original request survives a native popup and its pause without rerolling or consuming another approach")
    d.prompt.answer(true)
    d.settle(true)
    assert(d.change and d.change.scope.other_id=="202" and d.prompt.closed)
    for _,invalidate in ipairs({
        function(x) x.snapshot.focused=false end,
        function(x) x.controlled="202" end,
        function(x) x.row.policy_revision=99 end,
        function(x) x.manual=true end,
        function(x) x.knownPregnancy="202" end,
        function(x) x.disabledZoi="202" end,
        function(x) x.disallowedZoi=nil end,
        function(x) x.snapshot.actions={} end,
        function(x) x.snapshot.plan.auto_mode=false end,
        function(x) x.snapshot.revision=4 end,
        function(x) x.snapshot.name="node_leaving"; x.event() end,
        function(x) x.snapshot.name="session_ended"; x.event() end,
        function(x) now=now+61 end,
    }) do
        local x=busy()
        invalidate(x)
        x.reject=nil
        now=now+1
        x.tick(now)
        assert(x.opens==1 and not x.prompt and not x.change and not x.dialogue,
            "An invalidated request must never reach the native queue")
    end
    local failed=busy("native_enqueue_failed")
    failed.reject=nil
    now=now+2
    failed.tick(now)
    assert(failed.opens==1 and not failed.prompt, "Never duplicate a potentially delivered card")
    -- Exercise the real native receipt adapter as well as the staged scheduler.
    local native = {CurrentEvent={ChoiceCardId="Stock_Visitor"}, ChoiceCardEventQueue={}}
    local people = {}
    for _, id in ipairs({"101","202"}) do
        people[id] = {GetEntityId=function() return {Value=tonumber(id)} end,
            HasTag=function(person, tag) return person[tag]==true end,
            RemoveTag_WithLock=function(person, tag) person[tag]=nil end}
    end
    local oldInzoi = inzoi
    inzoi = {getB2Manager=function(id) assert(id=="FB2ChoiceCardManager"); return native end}
    function native:AddChoiceCardEventByChoiceCardId(card, sender, receiver)
        assert(not self.inserted and self.CurrentEvent.ChoiceCardId=="None" and #self.ChoiceCardEventQueue==0)
        assert(sender.Value==202 and receiver.Value==101)
        self.inserted = {ChoiceCardId=card, SenderEntityId=sender, ReceiverEntityId=receiver}
    end
    local profiles = require("SceneZOIPregnancy.ConversationProfiles")
    local previousFind = profiles.findAdult
    profiles.findAdult = function(id) return people[id] end
    local adapter = require("SceneZOIPregnancy.PlayerPrompt").new()
    local live = fixture("101","player")
    live.disallowedZoi = "101"
    live.bridge = function(ctx,pending,answer)
        return adapter:open(pending.asker_id,pending.responder_id,
            "mod_SpeechBubble_SceneZOIPregnancy_AskCloseness",answer,ctx)
    end
    contact(live, 4, "test.last")
    assert(not native.inserted and not adapter:isOpen())
    native.CurrentEvent, native.ChoiceCardEventQueue = {ChoiceCardId="None"}, {{}}
    now=now+1; live.tick(now)
    assert(not native.inserted)
    native.ChoiceCardEventQueue = {}
    now=now+1; live.tick(now)
    assert(native.inserted and adapter:isOpen() and live.draws==2)
    native.CurrentEvent=native.inserted
    adapter:tick()
    people["101"].SceneZOIPregnancy_PromptDeclined=true
    adapter:tick()
    assert(not adapter:isOpen() and live.dialogue.result.status=="no" and not live.change)
    profiles.findAdult, inzoi = previousFind, oldInzoi
    os.time=originalTime
end
retry.pairScopes = true
contact(retry, 3, "test.contact")
local retryDialogue = retry.dialogue
local retryReleases = 0
retryDialogue.settle(true, function() retryReleases = retryReleases + 1 end, "speech.1")
assert(retry.change.scope.other_id == "202")
retry.writeReply({ok=false, code="session_not_ready"})
retry.change = nil
retry.snapshot.name = "addon_control_changed"
retry.event()
retry.tick(2)
assert(retry.dialogue == retryDialogue and retry.writes == 2 and retry.change.scope.other_id == "202"
    and retry.change.speech_key == "speech.1" and retryReleases == 0,
    "A busy attachment retries the same verified choice without another exchange")
retry.row.pair_scopes = {["202"] = {mode="off", change={addon_id=ADDON,request_id="client.1.3"}}}
retry.row.active_pair_scopes = {["202"]=true}
retry.row.on, retry.row.auto = false, false
retry.event()
retry.event()
assert(retryReleases == 1 and #retry.committed == 1 and retry.authority(),
    "An acknowledged retry commits and releases the speech hold once")

local supersededRetry = fixture("101", "player")
supersededRetry.pairScopes = true
contact(supersededRetry, 3, "test.contact")
local supersededReleases = 0
supersededRetry.dialogue.settle(true, function() supersededReleases = supersededReleases + 1 end, "speech.2")
supersededRetry.writeReply({ok=false, code="session_not_ready"})
supersededRetry.change = nil
supersededRetry.manualTarget = "202"
supersededRetry.snapshot.name = "addon_control_changed"
supersededRetry.event()
supersededRetry.tick(2)
assert(supersededRetry.writes == 1 and not supersededRetry.change and supersededReleases == 1,
    "A manual choice for this partner invalidates the retry and releases its hold")

local declined = fixture("101","player")
declined.disallowedZoi="101"
declined.profiles = {
    ["101"]={available=true,traits={["Risk-averse"]=true},worried=true},
    ["202"]={available=true,traits={Romantic=true,Needy=true},closeness=2,positive=true},
}
contact(declined, 3, "test.contact")
declined.prompt.answer(false)
assert(declined.prompt.closed and declined.dialogue.result.status=="no"
    and declined.dialogue.result.reason=="worried" and declined.dialogue.result.answer_origin=="player")
declined.settle(true)
contact(declined, 4, "test.other_contact")
assert(declined.row.on and not declined.change and #declined.records==2, "No keeps protection on and closes the request")

local pending = fixture("101","player")
pending.disallowedZoi="101"
contact(pending, 3, "test.contact")
local stale = pending.prompt
pending.snapshot.name = "plan_stage_changed"
pending.event()
assert(stale.closed)
stale.answer(true)
assert(not pending.change and not pending.dialogue and #pending.calls==0, "A choice for an abandoned stage cannot apply")

local unfocused = fixture("101","player")
unfocused.disallowedZoi="101"
unfocused.snapshot.focused=false
contact(unfocused, 3, "test.contact")
assert(not unfocused.prompt and not unfocused.dialogue, "Only the focused encounter may ask the player")
unfocused.snapshot.focused=true
unfocused.event()
assert(unfocused.prompt and not unfocused.prompt.closed)
unfocused.snapshot.focused=false
unfocused.event()
assert(unfocused.prompt.closed, "Losing focus dismisses the current prompt")

local possessingOther = fixture("101","player")
possessingOther.disallowedZoi="101"
contact(possessingOther, 3, "test.contact")
possessingOther.controlled="202"
possessingOther.tick()
assert(possessingOther.prompt.closed)
possessingOther.prompt.answer(true)
assert(not possessingOther.change and not possessingOther.dialogue, "Changing the controlled Zoi makes the prompt stale")

local replaced = fixture("101","player")
replaced.disallowedZoi="101"
replaced.deferProof=true
contact(replaced, 3, "test.contact")
replaced.prompt.answer(true)
replaced.manual=true
replaced.event()
assert(replaced.prompt.closed)
replaced.reply({ok=true,instance_id=HOST,result={session=replaced.snapshot}})
assert(not replaced.change and not replaced.dialogue, "A manual switch cancels an in-flight Yes")

local unheard = fixture("101","player")
unheard.disallowedZoi="101"
contact(unheard, 3, "test.contact")
unheard.prompt.answer(nil)
assert(unheard.prompt.closed and not unheard.dialogue and not unheard.change)
contact(unheard, 4, "test.other_contact")
assert(#unheard.records == 2 and unheard.prompt.pending.attempt == 1, "Dismissal does not count as an answer")

local hesitant = fixture("909","npc")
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

local interruptedHesitation = fixture("909","npc")
interruptedHesitation.profiles = hesitant.profiles
contact(interruptedHesitation, 3, "test.contact")
interruptedHesitation.settle(false)
contact(interruptedHesitation, 4, "test.contact")
assert(#interruptedHesitation.records == 1, "Without a delivered hesitant reply do not repeat the opener")

local changed = fixture("101","player")
changed.event()
changed.controlled="202"
changed.settle(true)
assert(not changed.change)

local optedOut = fixture("101","player")
optedOut.deferProof=true
optedOut.event()
assert(optedOut.dialogue.result.status=="yes")
optedOut.settle(true)
optedOut.disallowedZoi="101"
optedOut.reply({ok=true,instance_id=HOST,result={session=optedOut.snapshot}})
assert(not optedOut.change, "Switching Allow Pregnancy OFF before commit cancels an automatic yes")

local pinned = fixture("101","player")
pinned.event()
pinned.snapshot.participant_policies[POLICY].participants["101"]={on=false,auto=true,policy_revision=1}
pinned.settle(true)
assert(not pinned.change, "The wearer's policy revision is guarded across the dialogue")

local interrupted = fixture("101","player")
interrupted.event()
interrupted.settle(false)
assert(not interrupted.change and #interrupted.calls==0)

local navigated = fixture("101","player")
navigated.deferProof=true
navigated.event()
navigated.settle(true)
navigated.snapshot.name = "node_leaving"
navigated.event()
navigated.reply({ok=true,instance_id=HOST,result={session=navigated.snapshot}})
assert(not navigated.change)

local wrongHost = fixture("101","player")
wrongHost.deferProof=true
wrongHost.event()
wrongHost.settle(true)
wrongHost.reply({ok=true,instance_id="other-host",result={session=wrongHost.snapshot}})
assert(not wrongHost.change)

local background = fixture("909","npc")
background.event()
assert(background.dialogue.context.focused==false)
background.settle(true)
assert(background.change and background.records[1].payload.encounter_origin=="hzoi_npc")

local manual = fixture("101","player")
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

local superseded = fixture("101","player")
superseded.event()
superseded.manual=true
superseded.settle(true)
assert(not superseded.change)

-- The initiator may be the spectator. Consent follows the anatomical roles,
-- including when the animation is led by the recipient.
local group = fixture("303", "player")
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
local offscreen = fixture("909", "npc")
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

-- An agreement at an unprotected lead-in stays dormant until the host
-- resolves a policy contact. Oral contact can apply it before coitus.
local dormant = fixture("101", "player")
dormant.pairScopes = true
dormant.event()
assert(dormant.dialogue.context.lead_in and dormant.dialogue.result.status == "yes")
dormant.settle(true)
assert(not dormant.change.expected_on and dormant.change.scope.action == nil and dormant.change.scope.other_id == "202")
dormant.row.pair_scopes = {["202"]={mode="off",change={addon_id=ADDON,request_id="client.1.2"}}}
dormant.event()
assert(#dormant.committed==0 and dormant.records[2].kind=="staged_protection_committed")
dormant.snapshot.actions = {{type="fellatio", actor="b", target="a"}}
dormant.snapshot.plan.stage, dormant.snapshot.revision, dormant.snapshot.node_id = 3, 2, "test.oral"
dormant.row.active_pair_scopes = {["202"]=true}
dormant.row.auto = false
dormant.event()
assert(#dormant.committed==1 and dormant.records[3].payload.stage==3 and not dormant.authority())
dormant.snapshot.actions = {{type="vaginal_sex", actor="a", target="b"}}
dormant.snapshot.plan.stage, dormant.snapshot.revision, dormant.snapshot.node_id = 4, 3, "test.contact"
dormant.event()
assert(#dormant.authority()==2 and dormant.writes==1 and #dormant.committed==1, "The same agreement carries forward once")
dormant.snapshot.plan.auto_mode = false
dormant.snapshot.name = "plan_auto_mode_changed"
dormant.event()
dormant.snapshot.node_id, dormant.snapshot.revision = "test.manual_contact", 4
dormant.snapshot.name = "node_entered"
dormant.event()
assert(#dormant.authority()==2 and dormant.writes==1 and #dormant.committed==1,
    "Manual navigation preserves an already accepted active pair agreement")

-- In a group, a second consent adds its own receipt. Returning to the
-- first partner picks up that receipt without another policy request.
local multi = fixture("101", "player")
multi.pairScopes = true
local groupSnap = multi.snapshot
groupSnap.participants[3] = {id="303", role="guest", body="female", autonomy_at_entry=true}
groupSnap.start_origin = {source="manual_picker",operation="start",background=false,planned=false,initiator_id="101"}
groupSnap.plan, groupSnap.addon_id, groupSnap.addon_context = nil, nil, nil
groupSnap.actions = {{type="vaginal_sex", actor="a", target="b"}}
multi.row.on = true
multi.event()
multi.settle(true)
assert(multi.change.scope.other_id == "202" and multi.change.scope.action == nil)
multi.row.pair_scopes = {["202"]={mode="off",change={addon_id=ADDON,request_id="client.1.2"}}}
multi.row.active_pair_scopes = {["202"]=true}
multi.row.on, multi.row.auto = false, false
multi.event()
assert(multi.authority(HOST,"101","202") and not multi.authority(HOST,"101","303"))

groupSnap.actions = {{type="fellatio", actor="guest", target="a"}}
groupSnap.node_id, groupSnap.revision = "test.other_oral", 2
multi.row.active_pair_scopes = nil
multi.row.on, multi.row.auto = true, true
multi.change, multi.dialogue = nil, nil
multi.event()
assert(not multi.dialogue and not multi.change and not multi.authority(HOST,"101","303"))

groupSnap.actions = {{type="vaginal_sex", actor="a", target="guest"}}
groupSnap.node_id, groupSnap.revision = "test.other_partner", 3
multi.event()
assert(multi.dialogue.context.target_id=="303")
multi.settle(true)
assert(multi.change.scope.other_id=="303")
multi.row.pair_scopes["303"] = {mode="off",change={addon_id=ADDON,request_id="client.1.3"}}
multi.row.active_pair_scopes = {["303"]=true}
multi.row.on, multi.row.auto = false, false
multi.event()
assert(multi.authority(HOST,"101","303") and not multi.authority(HOST,"101","202"))

groupSnap.actions[1].target = "b"
groupSnap.node_id, groupSnap.revision = "test.return_to_first", 4
multi.row.active_pair_scopes = {["202"]=true}
multi.event()
assert(multi.writes==2 and multi.authority(HOST,"101","202") and #multi.committed==2)
multi.manualTarget = "303"
assert(multi.authority(HOST,"101","202"),
    "The second partner's manual choice cannot invalidate the first partner's committed authority")
multi.manualTarget = "202"
assert(not multi.authority(HOST,"101","202"), "The current pair's manual choice supersedes its staged agreement")
multi.manualTarget = nil
multi.row.active_pair_scopes = {["303"]=true}
assert(not multi.authority(HOST,"101","202"), "A dormant receipt cannot authorize a finish with the wrong partner")
