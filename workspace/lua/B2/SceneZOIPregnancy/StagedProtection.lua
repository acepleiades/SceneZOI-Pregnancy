-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")
local Conversation = require("SceneZOIPregnancy.Conversation")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")
local Autonomy = require("SceneZOIPregnancy.Autonomy")
local Pairs = require("SceneZOIPregnancy.ContactPairs")

local StagedProtection = {}
local POLICY, ACTION = "barrier_protection.external", "vaginal_sex"

local function intent(snapshot)
    local origin = SceneTrust.origin(snapshot)
    if origin ~= "hzoi_player" and origin ~= "hzoi_npc" then return end
    local stage = snapshot.addon_context["hzoi.gameplay"].stage_intent
    if type(stage) ~= "table" or stage.version ~= 1 or stage.contact_action ~= ACTION
        or stage.lead_in_stage ~= 2 or stage.preferred_contact_stage ~= 3 or stage.late_stage ~= 4
        or type(stage.participant_ids) ~= "table" or #stage.participant_ids < 2
        or stage.participant_ids[1] ~= snapshot.start_origin.initiator_id then return end
    local people = snapshot.participants
    if type(people) ~= "table" then return end
    local roster, declared = {}, {}
    for _, person in ipairs(people) do
        if type(person.id) ~= "string" or roster[person.id] then return end
        roster[person.id] = person
    end
    local actor, target
    for _, id in ipairs(stage.participant_ids) do
        if not roster[id] or declared[id] then return end
        declared[id] = true
        if #stage.participant_ids == 2 then
            if roster[id].body == "male" then actor = id end
            if roster[id].body == "female" then target = id end
        end
    end
    return stage, actor, target, origin
end

local function context(snapshot, host, addonId, actor, target, pairScope, verifyAgreement)
    local stage, intendedActor, intendedTarget, origin = intent(snapshot)
    local plan, session = snapshot.plan, snapshot.session_id or snapshot.id
    if type(session) ~= "string" or type(snapshot.node_id) ~= "string" or type(snapshot.revision) ~= "number"
        or snapshot.phase ~= "playing" or snapshot.node_kind ~= "loop" or snapshot.content_rating ~= "EXPLICIT" then
        return
    end
    if stage then
        if type(plan) ~= "table" or (not verifyAgreement and plan.auto_mode ~= true)
            or plan.stage_count ~= stage.late_stage or type(plan.stage) ~= "number" then return end
    else
        origin = SceneTrust.origin(snapshot)
        if origin ~= "manual_picker" or snapshot.focused ~= true then return end
    end

    local people = snapshot.participants
    local contacts, ambiguous = Pairs.contacts(snapshot)
    local coital = contacts[actor] == target
    if ambiguous[actor] or (not coital and (next(contacts) or actor ~= intendedActor or target ~= intendedTarget)) then return end
    local policy = (snapshot.participant_policies or {})[POLICY]
    local row = policy and policy.visible and policy.participants and policy.participants[actor]
    if not row or type(row.policy_revision) ~= "number" then return end
    local delegated
    for _, delegate in ipairs(policy.delegates or {}) do
        if delegate == addonId then delegated = true end
    end
    if not delegated then return end

    local leadIn = stage ~= nil and not coital and plan.stage == stage.lead_in_stage and row.on == false
    local scoped = row.scope or row.pair_scopes and row.pair_scopes[target]
    if not leadIn and (not coital or row.on ~= true and not scoped) then return end
    local beat, stageNumber
    if stage then
        stageNumber = plan.stage
        beat = stageNumber >= stage.late_stage and "late"
            or stageNumber >= stage.preferred_contact_stage and "middle" or "opening"
    else
        local task = Client.task(snapshot, actor, "excitement")
        local percent = task and tonumber(task.percent) or 0
        beat = percent >= 75 and "late" or percent >= 45 and "middle" or "opening"
    end
    local beforeLease = {}
    for _, person in ipairs(people) do
        if person.id == actor or person.id == target then
            if type(person.autonomy_at_entry) ~= "boolean" then return end
            beforeLease[person.id] = person.autonomy_at_entry
        end
    end
    return {
        instance_id = host, session_id = session, scene_id = session,
        node_id = snapshot.node_id, revision = snapshot.revision, stage = stageNumber, beat = beat,
        origin = origin, actor_id = actor, target_id = target, protection = "on",
        active_seconds = tonumber((snapshot.result_facts or {}).playing_seconds) or 0,
        conception_capable = true, lead_in = leadIn, focused = snapshot.focused == true, pair_scope = pairScope,
        before_lease = beforeLease, task_holds = Pairs.speechTasks(snapshot),
    }, row
end

function StagedProtection.new(options)
    local sessions, monitor = {}, {}
    local self = {}

    local function pairState(id, actor, target)
        return sessions[id] and sessions[id][Pairs.key(actor, target)]
    end

    local function contextFor(snapshot, host, actor, target, verifyAgreement)
        local pairScope = options.pairScopes and options.pairScopes() == true
        return context(snapshot, host, options.addonId, actor, target, pairScope, verifyAgreement)
    end

    local function report(kind, ctx, result, extra)
        options.report(kind, {
            session_id=ctx.session_id, encounter_origin=ctx.origin, stage=ctx.stage, node_id=ctx.node_id,
            lead_in=ctx.lead_in, wearer_id=ctx.actor_id, partner_id=ctx.target_id,
            asker_id=result.asker_id, responder_id=result.responder_id, outcome=result.status,
            motive=result.asker_motive or result.motive, request_origin=result.request_origin,
            answer_origin=result.answer_origin, decision_origin=result.decision_origin, detail=extra,
        })
    end

    local function apply(state, ctx, row, result, release, speechKey, attempt)
        state.stopped = true
        local change = {context=ctx, result=result, release=release}
        state.change = change
        attempt = attempt or 1
        local function rejected(reply)
            if reply.ok == false and state.change == change then
                report("staged_protection_rejected", ctx, result, reply.code)
                state.change = nil
                if reply.code == "session_not_ready" and attempt < 3 then
                    state.retry = {context=ctx, result=result, release=release, speechKey=speechKey,
                        revision=row.policy_revision, on=row.on, attempt=attempt + 1}
                elseif release then release() end
            end
        end
        local scope = {other_id=ctx.target_id}
        if not ctx.pair_scope then scope.action = ACTION end
        local id = options.request("set_participant_policy", {
            session_id=ctx.session_id, speech_key=speechKey, policy_id=POLICY, participant_id=ctx.actor_id, mode="off",
            expected_revision=ctx.revision, expected_policy_revision=row.policy_revision,
            expected_on=row.on, expected_auto=true, scope=scope,
        }, rejected)
        if state.change == change then
            if type(id) == "string" then change.request_id = id
            else rejected({ok=false,code="disconnected"}) end
        end
    end

    local function available(ctx, row)
        if row.auto ~= true then return false end
        if ctx.pair_scope then
            -- Pair scopes accumulate in the host. A legacy scope is a
            -- single-wearer override and must remain under its owner's control.
            return not row.scope and not (row.pair_scopes and row.pair_scopes[ctx.target_id])
                and not (row.action_scopes and row.action_scopes[ctx.target_id])
        end
        if not row.scope then return true end
        return row.scope.action == ACTION and row.scope.other_id ~= ctx.target_id
            and row.change and row.change.addon_id == options.addonId
    end

    local function decisionFacts(ctx, row)
        return {
            controlled_id=options.controlled(), manual_override=not available(ctx, row)
                or options.manuallyAsked(ctx.session_id, ctx.actor_id, ctx.target_id),
            participants={[ctx.actor_id]=options.authority(ctx.actor_id,ctx.before_lease[ctx.actor_id]),
                [ctx.target_id]=options.authority(ctx.target_id,ctx.before_lease[ctx.target_id])},
        }
    end

    local function committedChange(state, ctx, row)
        local change = state.change
        if not change or not change.request_id or not row
            or change.context.actor_id ~= ctx.actor_id or change.context.target_id ~= ctx.target_id
            or change.context.origin ~= ctx.origin or change.context.instance_id ~= ctx.instance_id then return end
        local receipt
        if change.context.pair_scope then
            local pair = row.pair_scopes and row.pair_scopes[ctx.target_id]
            if pair and pair.mode == "off" then receipt = pair.change end
        elseif row.scope and row.scope.action == ACTION and row.scope.other_id == ctx.target_id then
            receipt = row.change
        end
        if receipt and receipt.addon_id == options.addonId and receipt.request_id == change.request_id then
            return change
        end
    end

    local function effective(ctx, row)
        return row.on == false and row.auto == false and (not ctx.pair_scope
            or row.active_pair_scopes and row.active_pair_scopes[ctx.target_id] == true)
    end

    local function observeCommit(state, ctx, row)
        local change = committedChange(state, ctx, row)
        if not change then return end
        if not change.received then
            change.received = true
            if change.release then change.release(); change.release=nil end
            report("staged_protection_committed", change.context, change.result, change.request_id)
        end
        if not change.active and effective(ctx, row) then
            change.active = true
            report("staged_protection_active", ctx, change.result, change.request_id)
            if options.committed then options.committed(ctx, change.result) end
        end
    end

    function self:conceptionAuthority(snapshot, host, actor, target)
        local state = pairState(snapshot.session_id, actor, target)
        if not state then return end
        local ctx, row = contextFor(snapshot, host, actor, target, true)
        if not ctx or ctx.lead_in or not effective(ctx, row) then return end
        local change = committedChange(state, ctx, row)
        local result = change and change.result
        if not result or result.status ~= "yes" or result.request_origin ~= "autonomy"
            or options.manuallyAsked(ctx.session_id, actor, target) then return end
        if result.player_answer then return nil, true end
        local facts = decisionFacts(ctx, row)
        facts.manual_override = false -- This proof refers to our already-committed scope.
        if Autonomy.canDecide(facts, result.asker_id) and Autonomy.canDecide(facts, result.responder_id) then
            return {result.asker_id, result.responder_id}
        end
    end

    local function closePrompt(state)
        local prompt = state.prompt
        if not prompt then return end
        state.prompt = nil
        state.model:releasePlayerRequest(prompt.result)
        if prompt.close then prompt.close() end
    end

    local function abandon(state)
        closePrompt(state)
        local retry = state.retry
        state.retry = nil
        if retry and retry.release then retry.release() end
        local exchange = state.conversation
        if not exchange then return end
        if exchange.unheardReply then state.stopped = true end
        state.conversation = nil
    end

    local function removalAuthorized(state, ctx, row, result)
        local facts = decisionFacts(ctx, row)
        if result.player_answer then
            return facts.controlled_id == result.responder_id and not facts.manual_override
                and state.model:allowsRemoval(result, ctx)
        end
        return Autonomy.allowsRemoval(state.model, result, ctx, facts)
    end

    local function checkedContext(ctx, policyRevision, expectedOn, reply)
        local snapshot = reply.ok and reply.instance_id == ctx.instance_id and reply.result and reply.result.session
        if not snapshot then return end
        local latest, wearer = contextFor(snapshot, ctx.instance_id, ctx.actor_id, ctx.target_id)
        if not latest or latest.session_id ~= ctx.session_id or latest.node_id ~= ctx.node_id
            or latest.stage ~= ctx.stage or latest.revision ~= ctx.revision or latest.focused ~= ctx.focused
            or latest.origin ~= ctx.origin or wearer.policy_revision ~= policyRevision or wearer.on ~= expectedOn then return end
        if options.pregnancyKnown and options.pregnancyKnown(ctx.target_id) then return end
        return latest, wearer, snapshot
    end

    local function converse(state, ctx, row, result, profiles)
        local id = ctx.session_id
        local policyRevision, expectedOn = row.policy_revision, row.on
        local exchange = {unheardReply = result.status == "hesitate"}
        state.conversation = exchange
        if result.status == "yes" or result.status == "no" then state.stopped = true end

        local function current()
            return pairState(id, ctx.actor_id, ctx.target_id) == state and state.conversation == exchange
        end
        local function delivered(index)
            if not current() then return end
            if index == 2 then exchange.unheardReply = false end
        end
        local function settle(completed, release, speechKey)
            if not current() or exchange.proofRequested then
                if release then release() end
                return
            end
            if completed == true then
                exchange.unheardReply = false
            end
            if result.status ~= "yes" or completed ~= true then
                abandon(state)
                if release then release() end
                return
            end
            exchange.proofRequested = true
            if not options.request("get_session", {session_id=id}, function(reply)
                if not current() then if release then release() end; return end
                state.conversation = nil
                local latest, wearer, snapshot = checkedContext(ctx, policyRevision, expectedOn, reply)
                if not snapshot or snapshot.game_scale == 0 then
                    if release then release() end
                    return
                end
                if removalAuthorized(state, latest, wearer, result) then
                    apply(state, latest, wearer, result, release, speechKey)
                elseif release then release() end
            end) and current() then
                if release then release() end
                state.conversation = nil
            end
        end
        if options.converse(ctx, result, profiles, settle, delivered) == false and current() then settle(false) end
    end

    local function askPlayer(state, ctx, row, pending, profiles)
        local policyRevision, expectedOn = row.policy_revision, row.on
        local prompt = {context=ctx, result=pending}
        state.prompt = prompt
        local function answer(choice)
            if state.prompt ~= prompt or prompt.answered then return end
            if type(choice) ~= "boolean" then return closePrompt(state) end
            prompt.answered = true
            local requested = options.request("get_session", {session_id=ctx.session_id}, function(reply)
                if state.prompt ~= prompt then return end
                local latest, wearer = checkedContext(ctx, policyRevision, expectedOn, reply)
                if not latest or options.controlled() ~= pending.responder_id or not available(latest, wearer)
                    or options.manuallyAsked(ctx.session_id, ctx.actor_id, ctx.target_id) then return closePrompt(state) end
                local result = state.model:answerPlayer(latest, pending, choice, profiles[pending.responder_id])
                closePrompt(state)
                if not result then return end
                report("staged_player_answer", latest, result)
                converse(state, latest, wearer, result, profiles)
            end)
            if not requested then closePrompt(state) end
        end
        local close = options.prompt and options.prompt(ctx, pending, profiles, answer)
        if state.prompt == prompt then
            if type(close) == "function" then prompt.close = close else closePrompt(state) end
        end
    end

    local function refreshPair(snapshot, host, actor, target)
        local id = snapshot.session_id or snapshot.id
        local ctx, row = contextFor(snapshot, host, actor, target)
        if not ctx then return end
        local key = Pairs.key(actor, target)
        local state = sessions[id][key]
        if options.pregnancyKnown and options.pregnancyKnown(target) then
            if state then abandon(state) end
            return
        end
        if not state then
            state = {model=Conversation.new(), beats={}}
            sessions[id][key] = state
        end
        observeCommit(state, ctx, row)
        local manual = options.manuallyAsked(id, actor, target)
        if manual or not available(ctx, row) then
            abandon(state)
            if manual then state.stopped = true end
            return
        end
        local retry = state.retry
        if retry then
            state.retry = nil
            local previous = retry.context
            if previous.revision == ctx.revision and previous.node_id == ctx.node_id
                and previous.stage == ctx.stage and previous.focused == ctx.focused
                and previous.origin == ctx.origin and previous.instance_id == ctx.instance_id
                and row.policy_revision == retry.revision and row.on == retry.on
                and snapshot.game_scale ~= 0 and removalAuthorized(state, ctx, row, retry.result) then
                apply(state, ctx, row, retry.result, retry.release, retry.speechKey, retry.attempt)
            elseif retry.release then retry.release() end
            return
        end
        local previous = state.change
        if not ctx.pair_scope and previous and previous.active and row.scope and row.on
            and not ctx.lead_in and snapshot.game_scale ~= 0 then
            local facts = decisionFacts(ctx, row)
            local origin = previous.result.scope
            local authorized = previous.result.player_answer and not facts.manual_override
                or Autonomy.canDecide(facts, actor) and Autonomy.canDecide(facts, target)
            if origin and origin.controlled_id == facts.controlled_id and previous.context.origin == ctx.origin and authorized then
                apply(state, ctx, row, previous.result)
            end
            return
        end
        if state.stopped or state.conversation or state.prompt or (ctx.focused and options.speechBusy and options.speechBusy()) then return end
        local facts = decisionFacts(ctx, row)
        if snapshot.game_scale == 0 or state.beats[ctx.beat] or not options.supports() then return end
        if not (Autonomy.answerOrigin(facts, actor, target) or Autonomy.answerOrigin(facts, target, actor)) then return end
        if not options.registered() then
            options.request("register_integration", {capabilities={"attachments","tasks","interrupt","presentation"}})
            return
        end
        if not options.adults(ctx.actor_id, ctx.target_id) then return end
        if state.askedAt and ctx.active_seconds - state.askedAt < 4 then return end
        local profiles = {}
        for _, participant in ipairs({ctx.actor_id,ctx.target_id}) do
            local other = participant == ctx.actor_id and ctx.target_id or ctx.actor_id
            profiles[participant] = options.profile(participant, other, snapshot)
            if profiles[participant] then profiles[participant].jitter = options.jitter() end
        end
        local result = Autonomy.ask(state.model, ctx, facts, profiles)
        if result and result.status == "player_reply_required" and not ctx.focused then
            state.model:releasePlayerRequest(result)
            return
        end
        state.beats[ctx.beat] = true
        if not result then return end
        state.askedAt = ctx.active_seconds
        report("staged_protection_decision", ctx, result)
        if result.status == "player_reply_required" then askPlayer(state, ctx, row, result, profiles)
        else converse(state, ctx, row, result, profiles) end
    end

    local function refresh(snapshot, host)
        local id = snapshot.session_id or snapshot.id
        local policy = (snapshot.participant_policies or {})[POLICY]
        -- A committed scope can become effective on a different activity.
        -- Observe the host receipt even when that activity cannot start a conversation.
        if snapshot.phase == "playing" and policy and policy.participants then
            local origin = SceneTrust.origin(snapshot)
            for _, state in pairs(sessions[id]) do
                local ctx = state.change and state.change.context
                if ctx and ctx.pair_scope and ctx.instance_id == host and ctx.origin == origin then
                    local current = {session_id=id, instance_id=host, origin=origin, node_id=snapshot.node_id,
                        stage=snapshot.plan and snapshot.plan.stage, actor_id=ctx.actor_id, target_id=ctx.target_id,
                        pair_scope=true, lead_in=ctx.lead_in and ctx.revision == snapshot.revision
                            and ctx.node_id == snapshot.node_id}
                    observeCommit(state, current, policy.participants[ctx.actor_id])
                end
            end
        end
        local contacts = Pairs.contacts(snapshot)
        if not next(contacts) then
            local _, actor, target = intent(snapshot)
            if actor and target then refreshPair(snapshot, host, actor, target) end
            return
        end
        for _, person in ipairs(snapshot.participants) do
            if contacts[person.id] then refreshPair(snapshot, host, person.id, contacts[person.id]) end
        end
    end

    function self:onEvent(snapshot, host)
        local id = snapshot.session_id or snapshot.id
        if type(id) ~= "string" then return end
        local name = snapshot.name
        if name == "session_ending" or name == "session_ended" then
            for _, pair in pairs(sessions[id] or {}) do abandon(pair) end
            sessions[id], monitor[id] = nil, nil
            return
        end
        if not sessions[id] and (intent(snapshot) or SceneTrust.origin(snapshot) == "manual_picker") then
            sessions[id] = {}
            monitor[id] = {host=host}
        end
        local state = sessions[id]
        if not state then return end
        if snapshot.focused == false then
            for _, pair in pairs(state) do closePrompt(pair) end
        end
        if name == "node_leaving" or name == "node_preparing" or name == "plan_stage_changed" then
            for _, pair in pairs(state) do abandon(pair) end
            return
        end
        refresh(snapshot, host)
    end

    function self:tick(now)
        for id, watch in pairs(monitor) do
            local polling = not next(sessions[id])
            for _, state in pairs(sessions[id]) do
                if state.prompt and state.prompt.result.responder_id ~= options.controlled() then closePrompt(state) end
                polling = polling or state.retry ~= nil or (state.change and not state.change.active)
                    or (not state.stopped and not state.conversation and not state.prompt)
            end
            if polling and not watch.pending and now ~= watch.polledAt then
                watch.pending, watch.polledAt = true, now
                if not options.request("get_session", {session_id=id}, function(reply)
                    if monitor[id] ~= watch then return end
                    watch.pending = false
                    local snapshot = reply.ok and reply.instance_id == watch.host and reply.result and reply.result.session
                    if snapshot and (snapshot.id or snapshot.session_id) == id then
                        refresh(snapshot, watch.host)
                    end
                end) then watch.pending = false end
            end
        end
    end

    function self:reset()
        for _, pairsForSession in pairs(sessions) do
            for _, state in pairs(pairsForSession) do abandon(state) end
        end
        sessions, monitor = {}, {}
    end

    return self
end

return StagedProtection
