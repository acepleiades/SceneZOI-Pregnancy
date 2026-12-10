-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local Connection = require("SceneZOIPregnancy.Connection")
local Observer = require("SceneZOIPregnancy.Observer")
local AttemptQueue = require("SceneZOIPregnancy.AttemptQueue")
local Journal = require("SceneZOIPregnancy.Journal")
local JournalLink = require("SceneZOIPregnancy.JournalLink")
local Native = require("SceneZOIPregnancy.NativePregnancy")
local PregnancyProtection = require("SceneZOIPregnancy.PregnancyProtection")
local ManualProtection = require("SceneZOIPregnancy.ManualProtection")
local NonCoitalProtection = require("SceneZOIPregnancy.NonCoitalProtection")
local Pairs = require("SceneZOIPregnancy.ContactPairs")
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")
local Aftermath = require("SceneZOIPregnancy.Aftermath")
local NativeConsequences = require("SceneZOIPregnancy.NativeConsequences")
local Autonomy = require("SceneZOIPregnancy.Autonomy")
local ClientSettings = require("SceneZOIPregnancy.ClientSettings")
local PlayerPrompt = require("SceneZOIPregnancy.PlayerPrompt")
local StagedProtection = require("SceneZOIPregnancy.StagedProtection")
local EmergencyKit = require("SceneZOIPregnancy.EmergencyKit")
local DoseReceipts = require("SceneZOIPregnancy.DoseReceipts")
local WindowReceipts = require("SceneZOIPregnancy.WindowReceipts")
local PregnancyNews = require("SceneZOIPregnancy.PregnancyNews")
local StorySequence = require("SceneZOIPregnancy.SessionSpeech")
local StoryDialogue = require("SceneZOIPregnancy.StoryDialogue")
local NativeStory = require("SceneZOIPregnancy.NativeStory")
local StopReasons = require("SceneZOIPregnancy.StopReasons")

local Runtime = {}

local EVENTS = {
    "session_started", "session_ending", "session_ended", "node_preparing", "node_entered", "node_leaving",
    "appearance_changed", "addon_control_changed", "task_completed",
    "plan_stage_changed", "plan_auto_mode_changed", "game_clock_changed", "speech_changed",
}

local function log(kind, data)
    print("[SceneZOI Pregnancy] " .. kind .. " " .. Json.encode(data))
end

function Runtime.new(options)
    options = options or {}
    local report = options.report or log
    local link, kit
    local kitPresent = false
    local nextExposureCheck = 0
    local settings, manuallyChanged = ClientSettings.new(), {}
    local function markManual(context)
        local session = manuallyChanged[context.session_id] or {}
        manuallyChanged[context.session_id] = session
        session[Pairs.key(context.actor_id, context.target_id)] = true
    end
    local prompt = PlayerPrompt.new()
    local windowReceipts = WindowReceipts.new()
    local attempts = AttemptQueue.new({
        addonId = options.addonId,
        inspect = Native.inspect,
        roll = options.roll or math.random,
        begin = options.begin,
        nowTicks = function()
            local ticks = inzoi.FB2TimeManager.StaticGetCurrentTicks()
            if type(ticks) == "number" then return math.tointeger(ticks) end
        end,
        mayOpenWindow = function() return kitPresent end,
        journalReady = function() return link:ready() end,
        receiverState = Native.receiverState,
        authorizeHandoff = function(_, _, complete) return link:authorize(complete, os.time()) end,
        cachedExposure = function(row) return link:hasCachedExposure(row) end,
        doseReceipts = DoseReceipts,
        windowReceipts = windowReceipts,
        journal = Journal.new(),
        onJournalChanged = function() link:changed() end,
        report = report,
    })
    link = JournalLink.new({
        send = function(id, kind, payload) return inzoi.message.send_to_client(id, kind, payload) end,
        snapshot = function() return attempts:snapshot() end,
        restore = function(snapshot) return attempts:restore(snapshot) end,
        interruptForSave = function() attempts:interruptForSave() end,
        onCached = windowReceipts.cached,
        report = report,
    })
    kit = EmergencyKit.new({
        supported = function() return settings:kitSupported(os.time()) end,
        available = function(actor) return attempts:canTreat(actor) end,
        completed = function(actor) return attempts:treat(actor) end,
        notice = function(actor, status)
            if status == "treated" then
                local effect = NativeConsequences.doseMood(actor)
                if effect then report("dose_reaction", {target_id=actor, native=effect}) end
            end
        end,
        report = report,
    })
    local function remember(owner, other, kind)
        if NativeStory.remember(owner, other, kind) then
            report("story_memory", {owner_id=owner, other_id=other, kind=kind})
        end
    end
    local news = PregnancyNews.new({
        pregnancy = Native.discoveryState,
        disclosure = Native.disclosureState,
        report = report,
    })
    local connection, staged
    local addonId = options.addonId or "scenezoi.pregnancy"
    local pregnancyProtection = PregnancyProtection.new({
        addonId = addonId,
        pregnancyKnown = Native.pregnancyKnown,
        supports = function() return connection.supports("participant_policy_pair_default") == 1 end,
        registered = function() return connection.registered() end,
        request = function(...) return connection.request(...) end,
        now = os.time,
        report = report,
    })
    local function controlled()
        local id = inzoi.FB2ControllerSystem.GetPossessEntityId()
        return id and id.Value > 0 and tostring(id.Value) or nil
    end
    local aftermath = Aftermath.new({
        profile = Profiles.read,
        minutes = NativeConsequences.minutes,
        mood = NativeConsequences.mood,
        relationship = NativeConsequences.relationship,
        remember = remember,
        report = report,
        addonId = addonId,
    })
    local sequence = StorySequence.new({
        request = function(...) return connection.request(...) end,
        supports = function() return connection.supports("live_controls") == 1 end,
        shared = function() return connection.supports("session_speech") == 1 end,
        say = NativeStory.speak,
        clear = NativeStory.clearSpeech,
        controlled = controlled,
        report = report,
    })
    local function mayLeave(context, id)
        local before = context.before_lease and context.before_lease[id]
        if before == nil then return false end
        return Autonomy.canLeave({
            controlled_id=controlled(),
            participants={[id]=Profiles.authority(id, before)},
        }, id)
    end
    local function walkOut(context, id, result)
        connection.request("get_session", {session_id=context.session_id}, function(reply)
            local live = reply.ok and reply.instance_id == context.instance_id and reply.result and reply.result.session
            if not live or live.phase ~= "playing" or live.game_scale == 0
                or live.node_id ~= context.node_id or live.revision ~= context.revision
                or (live.plan and live.plan.stage) ~= context.stage or live.focused ~= context.focused
                or not mayLeave(context, id) then return end
            local args = {session_id=context.session_id, reason="protection_disagreement"}
            if connection.supports("stop_session_display_reason") == 1 then
                local other = id == result.asker_id and result.responder_id or result.asker_id
                args.display_reason = StopReasons.describe(settings:language(), result.decision_origin == "player" and not result.player_answer,
                    id, other, Profiles.findAdult)
            end
            connection.request("request_stop", args)
        end)
    end
    local function converse(context, result, profiles, onDone, onDelivered)
        context.language = settings:language()
        context.canLeave = function(id) return mayLeave(context, id) end
        local story = StoryDialogue.exchange(context, result, profiles)
        if not story then
            if onDone then onDone(false) end
            return false
        end
        local function finish(completed, release, speechKey)
            if completed then
                aftermath:exchanged(context, result, profiles[result.asker_id], profiles[result.responder_id], story)
                if result.decision_origin == "player" and not result.player_answer and not result.after_oral_removal then
                    aftermath:confirmed(context, result)
                end
            end
            if onDone then onDone(completed, release, speechKey) elseif release then release() end
            if completed and story.endEncounter then walkOut(context, story.endEncounter, result) end
        end
        if not context.focused then
            finish(true)
            return true
        end
        if sequence:play(context, story.lines, finish, onDelivered,
            onDone ~= nil and (result.status == "yes" or result.after_oral_removal)) then return true end
        finish(false)
        return false
    end
    local function openPrompt(_, result, _, answer)
        if controlled() ~= result.responder_id or not Profiles.adults(result.asker_id, result.responder_id) then
            return false
        end
        return prompt:open(result.asker_id, result.responder_id, StoryDialogue.prompt(result), answer)
    end
    local nonCoitalProtection = NonCoitalProtection.new({
        addonId = addonId,
        supports = function() return connection.supports("participant_policy_pair_scope") == 1 end,
        register = function()
            connection.request("register_integration", {capabilities={"attachments","tasks","interrupt","presentation"}})
        end,
        request = function(...) return connection.request(...) end,
        controlled = controlled, authority = Profiles.authority, adults = Profiles.adults,
        pregnancyKnown = Native.pregnancyKnown, profile = Profiles.read, converse = converse, prompt = openPrompt,
        committed = function(...) aftermath:confirmed(...) end,
        report = report,
    })
    local manual = ManualProtection.new({
        profile = Profiles.read,
        adults = Profiles.adults,
        pregnancyKnown = Native.pregnancyKnown,
        changed = function(...) nonCoitalProtection:changed(...) end,
        removed = function(context, result, profiles)
            markManual(context)
            sequence:cancel(context.session_id, context.actor_id)
            report("manual_protection_decision", {session_id=context.session_id, decision_maker_id=result.asker_id,
                wearer_id=context.actor_id, partner_id=result.responder_id, status=result.status, reason=result.reason})
            converse(context, result, profiles)
        end,
        restored = function(context, chooser)
            markManual(context)
            sequence:cancel(context.session_id, context.actor_id)
            if not context.focused then return end
            local responder, onDone = aftermath:restorationReply(context, chooser)
            sequence:play(context, StoryDialogue.restoration(chooser, responder, settings:language()), onDone)
        end,
    })
    staged = StagedProtection.new({
        addonId = addonId,
        profile = Profiles.read, authority = Profiles.authority, adults = Profiles.adults, controlled = controlled,
        pregnancyKnown = Native.pregnancyKnown,
        jitter = options.autonomyJitter or function() return math.random(-1, 1) end,
        supports = function() return connection.supports("participant_policy_action_scope") == 1
            or connection.supports("participant_policy_pair_scope") == 1 end,
        pairScopes = function() return connection.supports("participant_policy_pair_scope") == 1 end,
        registered = function() return connection.registered() end,
        manuallyAsked = function(id, actor, target)
            return manuallyChanged[id] and manuallyChanged[id][Pairs.key(actor, target)] == true
        end,
        speechBusy = function() return sequence:active() or prompt:isOpen() end,
        converse = converse,
        prompt = openPrompt,
        committed = function(...) aftermath:confirmed(...) end,
        request = function(...) return connection.request(...) end,
        report = report,
    })
    local observer = Observer.new(function(decision, event, automated)
        report("finish_observed", decision)
        attempts:observe(decision, event, automated)
    end, function(event, instance, actor, target)
        if nonCoitalProtection:conceptionApproved(event, instance, actor, target) then return nil, true end
        return staged:conceptionAuthority(event, instance, actor, target)
    end, function(...)
        return nonCoitalProtection:blocked(...)
    end)
    connection = Connection.new(addonId, EVENTS, report,
        function(event, instance)
            sequence:onEvent(event, instance)
            if event.name == "speech_changed" then return end
            manual:onEvent(event, instance)
            nonCoitalProtection:onEvent(event, instance)
            if event.name == "session_ended" then
                attempts:finish(event, instance)
                aftermath:finish(event, instance)
            else
                observer:observe(event, instance)
            end
            if event.name == "session_started" or event.name == "node_entered" then
                report("encounter_observed", {
                    event = event.name, session_id = event.session_id, node_id = event.node_id,
                    addon_id = event.addon_id, request_id = event.request_id, start_origin = event.start_origin,
                    scene_identity = event.scene_identity, encounter_origin = SceneTrust.origin(event),
                })
            end
            pregnancyProtection:onEvent(event, instance)
            staged:onEvent(event, instance)
            if event.name == "session_ended" and event.session_id then manuallyChanged[event.session_id] = nil end
        end,
        function()
            attempts:reset()
            sequence:reset()
            manual:reset()
            nonCoitalProtection:reset()
            aftermath:reset()
            staged:reset()
            pregnancyProtection:reset()
            prompt:reset()
            settings:reset()
            kit:reset()
            nextExposureCheck = 0
            manuallyChanged = {}
        end,
        function(id, now)
            link:tick(id, now)
            settings:tick(id, now)
            if now >= nextExposureCheck then
                nextExposureCheck = now + 1
                attempts:tickExposures()
            end
            kit:tick()
            news:tick(now)
            if not kitPresent and kit:supported() then kitPresent = true end
            sequence:tick()
            prompt:tick()
            aftermath:tick()
            pregnancyProtection:tick(now)
            nonCoitalProtection:tick(now)
            staged:tick(now)
        end,
        function(snapshot, instance)
            pregnancyProtection:onEvent(snapshot, instance)
            staged:onEvent(snapshot, instance)
        end)

    return {
        on_tick = connection.on_tick,
        on_lua_message = function(self, component, kind, content)
            if kind == JournalLink.REPLY then
                link:receive(content, component:GetOwnerEntityId(), os.time())
            elseif kind == ClientSettings.REPLY then
                settings:receive(content, component:GetOwnerEntityId(), os.time())
            else
                connection.on_lua_message(self, component, kind, content)
            end
        end,
        on_end = function(self)
            if connection.on_end(self) then
                kit:close()
                news:close()
                sequence:reset()
                kitPresent = false
                link:close()
            end
        end,
        on_savegame = function()
            attempts:interruptForSave()
            link:interruptForSave()
            sequence:reset()
            aftermath:reset()
            staged:reset()
            pregnancyProtection:reset()
            prompt:reset()
            return {}
        end,
    }
end

return Runtime
