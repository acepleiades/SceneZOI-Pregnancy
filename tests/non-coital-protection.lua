-- SPDX-License-Identifier: GPL-3.0-only
local NonCoitalProtection = require("SceneZOIPregnancy.NonCoitalProtection")
local ManualProtection = require("SceneZOIPregnancy.ManualProtection")

local HOST, SESSION, ADDON = "host.1", "session.1", "scenezoi.pregnancy"
local POLICY = "barrier_protection.external"
local WEARER, PARTNER, OTHER = "101", "202", "303"
local ROLES = {[WEARER]="wearer", [PARTNER]="partner", [OTHER]="other"}

local function action(actionType, partner)
    local wearerActs = actionType == "vaginal_sex" or actionType == "anal_sex"
    return {type=actionType, actor=wearerActs and ROLES[WEARER] or ROLES[partner],
        target=wearerActs and ROLES[partner] or ROLES[WEARER]}
end

local function fixture(sourceAction)
    sourceAction = sourceAction or "fellatio"
    local data = {controlled=WEARER, currentPartner=PARTNER, writes={}, dialogues={}, prompts={}, calls={}, holds={}}
    local row = {on=true, auto=true, policy_revision=0}
    local event = {
        name="node_entered", session_id=SESSION, id=SESSION, node_id="test.source", revision=1,
        phase="playing", node_kind="loop", content_rating="EXPLICIT", focused=true, game_scale=1,
        addon_id="hzoi.gameplay",
        start_origin={source="addon", operation="start_autonomous_scene", background=true,
            planned=true, initiator_id=WEARER},
        addon_context={["hzoi.gameplay"]={version=1, initiator_id=WEARER, invitation_origin="player"}},
        plan={auto_mode=true, stage=2, stage_count=4},
        result_facts={playing_seconds=20},
        participants={{id=WEARER, role="wearer", body="male", autonomy_at_entry=true},
            {id=PARTNER, role="partner", body="female", autonomy_at_entry=true},
            {id=OTHER, role="other", body="female", autonomy_at_entry=true}},
        actions={action(sourceAction, PARTNER)},
        task_state={{participant_id=WEARER, task_id="excitement", percent=99},
            {participant_id=PARTNER, task_id="excitement", percent=96}},
        participant_policies={[POLICY]={visible=true, delegates={ADDON}, participants={[WEARER]=row}}},
    }
    local function adults(actor, target)
        return actor == WEARER and (target == PARTNER or target == OTHER)
    end
    local protection = NonCoitalProtection.new({
        addonId=ADDON, supports=function() return true end, registered=function() return true end,
        controlled=function() return data.controlled end,
        authority=function(id, before)
            return {autonomy_enabled=before == true, allow_pregnancy=data.disallowed ~= id}
        end,
        adults=adults,
        pregnancyKnown=function(id) return data.pregnancyKnown == id end,
        profile=function()
            if data.refuse then
                return {available=true, intent="avoiding", worried=true, traits={["Risk-averse"]=true}}
            end
            return {available=true, closeness=2, positive=true, traits={Romantic=true}}
        end,
        converse=function(context, result, _, done)
            data.dialogues[#data.dialogues + 1] = {context=context, result=result, done=done}
            return true
        end,
        cancelSpeech=function(session, actor)
            assert(session == SESSION and actor == WEARER)
            data.cancelled = true
        end,
        prompt=function(context, result, _, answer)
            local prompt = {context=context, result=result, answer=answer}
            data.prompts[#data.prompts + 1] = prompt
            return function() prompt.closed = true end
        end,
        request=function(op, args, callback)
            data.calls[#data.calls + 1] = {op=op, args=args}
            local id = "test." .. #data.calls
            if op == "set_participant_policy" then
                assert(args.expected_revision == event.revision and args.expected_policy_revision == row.policy_revision
                    and args.expected_on == row.on and args.expected_auto == row.auto,
                    "Policy writes must guard against player clicks and navigation races")
                data.writes[#data.writes + 1] = {args=args, id=id, callback=callback}
            elseif op == "get_session" and callback then
                callback({ok=true, instance_id=HOST, result={session=event}})
            elseif op == "set_task_controls" then
                data.holds[args.participant_id] = args.completion_hold
                if callback then callback({ok=true, instance_id=HOST}) end
            elseif callback then callback({ok=true, instance_id=HOST}) end
            return id
        end,
        report=function() end,
        now=function() return data.time or 20 end,
    })
    local manual = ManualProtection.new({adults=adults,
        profile=function() return {available=true, closeness=2} end,
        removed=function() end, restored=function() end,
        changed=function(...) protection:changed(...) end})

    function data:notify(name)
        event.name = name
        manual:onEvent(event, HOST)
        protection:onEvent(event, HOST)
    end

    function data:click(mode, toggle)
        local previous = row.on
        row.on, row.auto = mode ~= "off", mode == "auto"
        row.policy_revision = row.policy_revision + 1
        row.scope, row.pair_scopes, row.active_pair_scopes, row.change = nil, nil, nil, nil
        row.player_change = {participant_id=self.controlled, mode=mode, toggle=toggle or "enabled", previous_on=previous}
        self:notify("appearance_changed")
    end

    function data:scopedClick(mode, leadIn)
        local partner = self.currentPartner
        local kind = not leadIn and event.actions[1].type or nil
        local scope = {other_id=partner, action=mode == "off" and kind ~= "vaginal_sex" and kind or nil,
            lead_in=mode == "off" and leadIn or nil}
        row.policy_revision = row.policy_revision + 1
        row.player_change = {participant_id=self.controlled, mode=mode, toggle=mode == "auto" and "auto" or "enabled",
            previous_on=row.on, scope=scope, id=row.policy_revision}
        row.on, row.auto = mode ~= "off", mode == "auto"
        row.pair_scopes = row.pair_scopes or {}
        row.action_scopes = row.action_scopes or {}
        row.pair_scopes[partner], row.action_scopes[partner], row.active_pair_scopes = nil, nil, nil
        local receipt = {mode=mode, action=scope.action, player_change=row.player_change}
        if scope.action or scope.lead_in then
            row.action_scopes[partner] = receipt
        elseif mode ~= "auto" then
            row.pair_scopes[partner] = receipt
            row.active_pair_scopes = {[partner]=true}
        end
        self:notify("appearance_changed")
    end

    function data:commit(write)
        write = write or assert(self.writes[#self.writes], "Expected a policy write to commit")
        local args = write.args
        local active = args.scope.other_id == self.currentPartner
            and (not args.scope.action or args.scope.action == event.actions[1].type)
        row.on, row.auto, row.player_change = not active or args.mode == "on", not active, nil
        row.policy_revision = row.policy_revision + 1
        local change = {addon_id=ADDON, request_id=write.id}
        if args.scope.action then
            row.scope, row.change = args.scope, change
        else
            row.scope, row.change = nil, change
            row.pair_scopes = row.pair_scopes or {}
            row.pair_scopes[args.scope.other_id] = {mode=args.mode, change=change}
            if row.action_scopes then row.action_scopes[args.scope.other_id] = nil end
            row.active_pair_scopes = active and {[args.scope.other_id]=true} or nil
        end
        self:notify("addon_control_changed")
        if write.callback then write.callback({ok=true, instance_id=HOST}) end
    end

    function data:enter(partner, auto, stage, actionType)
        actionType = actionType or "vaginal_sex"
        if auto and stage ~= event.plan.stage then
            event.plan.stage = stage
            self:notify("plan_stage_changed")
        end
        self:notify("node_leaving")
        self.currentPartner = partner
        event.node_id, event.revision = "test." .. actionType .. "." .. partner, event.revision + 1
        event.plan.auto_mode, event.plan.stage, event.phase = auto, stage, "preparing"
        event.actions = {action(actionType, partner)}
        self:notify("node_preparing")
        event.phase = "playing"
        local agreement = row.pair_scopes and row.pair_scopes[partner]
        local pending = actionType ~= "vaginal_sex" and row.action_scopes and row.action_scopes[partner]
        if row.action_scopes then row.player_change = nil end
        if pending then
            row.on, row.auto, row.active_pair_scopes = false, false, nil
        elseif agreement then
            row.on, row.auto, row.active_pair_scopes = agreement.mode == "on", false, {[partner]=true}
        elseif row.scope and row.scope.other_id == partner and row.scope.action == actionType then
            row.on, row.auto = false, false
        elseif row.scope or row.pair_scopes then
            if not row.on or not row.auto then row.policy_revision = row.policy_revision + 1 end
            row.on, row.auto, row.active_pair_scopes = true, true, nil
            if not row.scope then row.change = nil end
        end
        self:notify("node_entered")
    end

    function data:approved(partner, host)
        return protection:conceptionApproved(event, host or HOST, WEARER, partner or PARTNER)
    end

    function data:blocked(partner)
        return protection:blocked(event, HOST, WEARER, partner or PARTNER)
    end

    function data:tick()
        self.time = (self.time or 20) + 1
        protection:tick(self.time)
    end

    function data:finishDialogue(dialogue)
        dialogue.done(true, function() dialogue.released = true end, "speech.1")
    end

    data.row, data.event = row, event
    return data
end

do
    local data = fixture()
    data:scopedClick("off")
    assert(#data.writes == 0 and not data.row.on, "The host already scoped the source click")
    data:enter(OTHER, false, 2, "deep_throating")
    assert(data.row.on, "A new partner starts with the normal protection policy")
    data:scopedClick("off")
    data:enter(PARTNER, false, 3)
    local first = assert(data.dialogues[1], "Another participant's click cannot erase a pending review")
    assert(first.context.target_id == PARTNER)
    data:finishDialogue(first)
    data:commit()
    assert(data:approved(PARTNER) and not data:approved(OTHER))

    data.refuse = true
    data:enter(OTHER, false, 3)
    local other = assert(data.dialogues[2], "Each partner has an independent review")
    assert(other.context.target_id == OTHER and other.result.status == "no")
    data:finishDialogue(other)
    data:commit()
    assert(data.row.on and not data:approved(OTHER))
    data:scopedClick("auto")
    data:enter(PARTNER, false, 3)
    assert(not data.row.on and data:approved(PARTNER) and #data.dialogues == 2,
        "Resolving and resetting another partner leaves a committed OFF choice intact")
end

do
    local data = fixture()
    table.remove(data.event.participants)
    data.event.actions = {action("handjob", PARTNER)}
    data:scopedClick("off", true)
    assert(#data.dialogues == 0 and not data:approved(), "A lead-in click is not a coital decision")
    data:enter(PARTNER, false, 2)
    data:tick()
    local dialogue = assert(data.dialogues[1], "Review the lead-in choice at the next coital scene")
    assert(dialogue.context.target_id == PARTNER and data:blocked() and not data:approved())
    data:finishDialogue(dialogue)
    data:commit()
    assert(data:approved() and not data.row.on)
end

local function remove(data, actionType)
    data:click("off")
    local scoped = assert(data.writes[1], "A non-vaginal OFF click must be scoped to its contact")
    assert(scoped.args.mode == "off" and scoped.args.scope.action == actionType
        and scoped.args.scope.other_id == PARTNER and scoped.args.participant_id == WEARER)
    assert(#data.dialogues == 0 and #data.prompts == 0 and not data:approved(),
        "Ordinary foreplay does not need a coital discussion or grant conception authority")
    data:commit(scoped)
end

do
    local d = fixture()
    d.event.participant_policies[POLICY].auto_rules = true
    d:scopedClick("off")
    d:enter(PARTNER, false, 3)
    assert(d.holds[WEARER] and d:blocked() and #d.dialogues == 1)
    d.row.auto_by_partner = {[PARTNER]={vaginal_sex={on=false, addon_id="effects", rule_id="reckless"}}}
    d.row.on = false
    d:notify("appearance_changed")
    d:finishDialogue(d.dialogues[1])
    assert(d.cancelled and not d.holds[WEARER] and not d:blocked() and #d.writes == 0,
        "A new rule releases a pending review and a late reply cannot create an agreement")
end

for _, scenario in ipairs({"known", "infertile", "reckless"}) do
    local d = fixture()
    d.event.participant_policies[POLICY].auto_rules = true
    d:scopedClick("off")
    if scenario == "known" then d.pregnancyKnown = PARTNER end
    local rule = {on=scenario ~= "reckless", addon_id="effects", rule_id=scenario,
        flags={["scenezoi.pregnancy." .. scenario]=true}}
    d.row.auto_by_partner = {[PARTNER]={vaginal_sex=rule}}
    if rule.on then
        d:enter(PARTNER, false, 3)
    else
        d.event.actions = {action("vaginal_sex", PARTNER)}
        d.row.on, d.row.auto, d.row.player_change = false, true, nil
        d:notify("node_entered")
    end
    d:tick()
    assert(not d:blocked() and not d:approved() and d.row.on == rule.on and #d.writes == 0
        and #d.dialogues == 0 and #d.prompts == 0,
        "Oral removal cannot turn into an agreement or suppress the current AUTO decision for " .. scenario)
end

for _, scenario in ipairs({{"fellatio", true}, {"deep_throating", false}, {"penile_licking", false}, {"anal_sex", false}}) do
    local actionType, auto = scenario[1], scenario[2]
    local data = fixture(actionType)
    remove(data, actionType)
    data:enter(PARTNER, auto, auto and 3 or 2)
    data:tick()
    local dialogue = assert(data.dialogues[1], "Coitus must resolve an earlier removal with or without plan Auto Mode")
    assert(dialogue.result.status == "yes" and dialogue.result.after_oral_removal
        and dialogue.result.asker_id == WEARER and dialogue.result.responder_id == PARTNER)
    assert(not data:approved() and (data:blocked() or data.row.on),
        "A near-complete task cannot authorize conception while the conversation is unresolved")
    assert(data.holds[WEARER] == true, "The pending decision holds excitement before speech finishes")
    data:finishDialogue(dialogue)
    local latest = assert(data.writes[2], "The partner's acceptance must commit the agreement")
    assert(latest.args.mode == "off" and not latest.args.scope.action and latest.args.scope.other_id == PARTNER)
    assert(not data:approved(), "Request submission alone cannot authorize conception")
    data:commit(latest)
    assert(data:approved() and not data:approved(OTHER) and not data:approved(PARTNER, "other.host"),
        "An accepted, committed agreement grants authority only for its original pair and host")
    assert(dialogue.released and data.holds[WEARER] == false, "The settlement releases both dialogue and task holds")
    data:enter(PARTNER, auto, 4)
    assert(#data.dialogues == 1 and #data.writes == 2 and data:approved() and not data.row.on,
        "Another vaginal position does not replay an agreement made for this pair")
end

local restored = fixture()
remove(restored, "fellatio")
restored:click("on")
restored:enter(PARTNER, false, 2)
restored:tick()
assert(#restored.dialogues == 0 and #restored.writes == 1 and restored.row.on,
    "Turning protection back on before coitus cancels the pending exchange")

local grouped = fixture()
remove(grouped, "fellatio")
grouped:enter(OTHER, true, 3)
grouped:tick()
assert(#grouped.dialogues == 0 and not grouped:approved(OTHER) and grouped.row.on,
    "The oral click cannot carry to another coital partner")
grouped:enter(PARTNER, false, 3)
grouped:tick()
assert(#grouped.dialogues == 1 and grouped.dialogues[1].context.target_id == PARTNER,
    "The original pair keeps its pending discussion through a partner swap")

local interrupted = fixture()
remove(interrupted, "fellatio")
interrupted:enter(PARTNER, true, 3)
local staleDialogue = assert(interrupted.dialogues[1])
interrupted:enter(OTHER, false, 3)
interrupted:finishDialogue(staleDialogue)
assert(#interrupted.writes == 1 and not interrupted:approved(OTHER) and staleDialogue.released
    and interrupted.holds[WEARER] == false, "Navigation invalidates a stale reply and releases its task hold")
interrupted:enter(PARTNER, false, 3)
assert(#interrupted.dialogues == 2 and interrupted.holds[WEARER] == true,
    "The original partner can finish a conversation that was interrupted before either choice settled")

local changing = fixture()
remove(changing, "fellatio")
changing:enter(PARTNER, false, 2, "anal_sex")
assert(#changing.dialogues == 0 and changing.writes[2].args.scope.action == "anal_sex",
    "The same pair can move between protected non-vaginal acts without a coital conversation")
changing:commit()
assert(not changing.row.on)
changing:enter(PARTNER, false, 2)
assert(#changing.dialogues == 1, "A second non-vaginal act does not lose the pending conversation")

local pending = fixture()
remove(pending, "fellatio")
pending:enter(PARTNER, false, 2)
pending:finishDialogue(pending.dialogues[1])
pending.writes[2].callback({ok=true, instance_id=HOST, result={phase="pending"}})
pending:enter(OTHER, false, 2)
pending:tick()
assert(#pending.writes == 3 and pending.writes[3].args.scope.other_id == PARTNER,
    "Navigation cancels an unfinished mesh swap and requires a fresh policy write for the original pair")
pending:commit()
assert(pending.row.on and not pending:approved(OTHER))
pending:enter(PARTNER, false, 2)
assert(#pending.dialogues == 1 and pending:approved() and not pending.row.on,
    "Acceptance survives a pending swap cancelled by rapid navigation")

local ambiguous = fixture()
ambiguous.event.actions[2] = action("fellatio", OTHER)
ambiguous:click("off")
assert(#ambiguous.writes == 0 and not ambiguous.row.on,
    "An ambiguous manual click can affect the current act without assuming any pair agreed")
ambiguous:enter(OTHER, false, 2)
assert(ambiguous:blocked(OTHER) and #ambiguous.dialogues == 0
    and ambiguous.writes[1].args.mode == "on" and ambiguous.writes[1].args.scope.other_id == OTHER,
    "A wearer's ambiguous click restores protection for the later partner without inventing a conversation")
ambiguous:commit()
assert(ambiguous.row.on and not ambiguous:approved(OTHER))

local bystander = fixture()
bystander.controlled = OTHER
remove(bystander, "fellatio")
bystander:enter(PARTNER, false, 2)
assert(#bystander.dialogues == 0 and #bystander.prompts == 0 and bystander.row.on
    and bystander.writes[2].args.mode == "on" and bystander.writes[2].args.scope.other_id == PARTNER,
    "A click while controlling a third Zoi cannot speak for either participant")
bystander:commit()
assert(not bystander:approved())

local agreed = fixture()
agreed.row.on, agreed.row.auto = false, false
agreed.row.pair_scopes = {[PARTNER]={mode="off", change={addon_id=ADDON, request_id="earlier-agreement"}}}
agreed.row.active_pair_scopes = {[PARTNER]=true}
agreed:enter(PARTNER, true, 3)
assert(#agreed.dialogues == 0 and #agreed.writes == 0 and not agreed.row.on,
    "A real agreement before the coital stage already covers this pair")

local pregnant = fixture()
remove(pregnant, "fellatio")
pregnant.pregnancyKnown = PARTNER
pregnant:enter(PARTNER, false, 2)
pregnant:tick()
assert(#pregnant.dialogues == 0 and #pregnant.prompts == 0,
    "A discovered pregnancy skips the coital carry-over reaction")
pregnant:commit()
assert(not pregnant:blocked() and not pregnant:approved() and not pregnant.row.on,
    "A manual OFF choice can carry with known pregnancy without granting conception authority")

local refused = fixture()
refused.refuse = true
remove(refused, "fellatio")
refused:enter(PARTNER, false, 2)
refused:tick()
local refusal = assert(refused.dialogues[1])
assert(refusal.result.status == "no")
refused:finishDialogue(refusal)
assert(refused.writes[2].args.mode == "on" and refused.writes[2].args.scope.other_id == PARTNER)
refused:commit()
assert(refused.row.on and not refused:approved())

for _, choice in ipairs({true, false}) do
    local player = fixture()
    player.event.addon_context["hzoi.gameplay"].invitation_origin = "npc"
    remove(player, "fellatio")
    player.controlled, player.disallowed = PARTNER, PARTNER
    player:enter(PARTNER, false, 2)
    player:tick()
    local prompt = assert(player.prompts[1], "The controlled responder with Allow Pregnancy off must get the native choice")
    assert(prompt.result.responder_id == PARTNER and #player.writes == 1 and not player:approved())
    prompt.answer(choice)
    local reply = assert(player.dialogues[1])
    assert(reply.result.status == (choice and "yes" or "no") and reply.result.player_answer)
    player:finishDialogue(reply)
    assert(player.writes[2].args.mode == (choice and "off" or "on"))
    player:commit()
    assert(not not player:approved() == choice and player.row.on ~= choice)
end
