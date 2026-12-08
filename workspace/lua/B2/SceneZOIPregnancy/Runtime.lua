-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local Connection = require("SceneZOIPregnancy.Connection")
local Observer = require("SceneZOIPregnancy.Observer")
local AttemptQueue = require("SceneZOIPregnancy.AttemptQueue")
local Journal = require("SceneZOIPregnancy.Journal")
local JournalLink = require("SceneZOIPregnancy.JournalLink")
local Native = require("SceneZOIPregnancy.NativePregnancy")
local ManualProtection = require("SceneZOIPregnancy.ManualProtection")
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")
local Aftermath = require("SceneZOIPregnancy.Aftermath")
local NativeConsequences = require("SceneZOIPregnancy.NativeConsequences")
local AutonomySettings = require("SceneZOIPregnancy.AutonomySettings")
local StagedProtection = require("SceneZOIPregnancy.StagedProtection")
local EmergencyKit = require("SceneZOIPregnancy.EmergencyKit")
local DoseReceipts = require("SceneZOIPregnancy.DoseReceipts")
local PregnancyNews = require("SceneZOIPregnancy.PregnancyNews")
local StorySequence = require("SceneZOIPregnancy.StorySequence")
local NativeStory = require("SceneZOIPregnancy.NativeStory")

local Runtime = {}

local EVENTS = {
    "session_started", "session_ending", "session_ended", "node_preparing", "node_entered", "node_leaving",
    "appearance_changed", "addon_control_changed", "task_completed",
    "plan_stage_changed", "plan_auto_mode_changed", "game_clock_changed",
}

local ASK_LINES = {
    conceive_now = "ask_conceive", sensation = "ask_sensation", thrill = "ask_thrill",
    closeness = "ask_closeness", swept_up = "ask_swept_up",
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
    local settings, manuallyChanged = AutonomySettings.new(), {}
    local attempts = AttemptQueue.new({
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
        journal = Journal.new(),
        onJournalChanged = function() link:changed() end,
        report = report,
    })
    link = JournalLink.new({
        send = function(id, kind, payload) return inzoi.message.send_to_client(id, kind, payload) end,
        snapshot = function() return attempts:snapshot() end,
        restore = function(snapshot) return attempts:restore(snapshot) end,
        interruptForSave = function() attempts:interruptForSave() end,
        report = report,
    })
    kit = EmergencyKit.new({
        supported = function() return settings:kitSupported(os.time()) end,
        available = function(actor) return attempts:canTreat(actor) end,
        completed = function(actor) return attempts:treat(actor) end,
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
    local connection
    local addonId = options.addonId or "scenezoi.pregnancy"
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
    })
    local sequence = StorySequence.new({
        request = function(...) return connection.request(...) end,
        supports = function() return connection.supports("live_controls") == 1 end,
        say = NativeStory.speak,
        clear = NativeStory.clearSpeech,
        controlled = controlled,
        report = report,
    })
    local function converse(context, result, profiles, onDone)
        local motive = result.asker_motive or result.motive
        local line = result.decision_origin == "player" and "manual_remove" or ASK_LINES[motive] or "ask_remove"
        local lines = {{speaker_id=result.asker_id, line=line}}
        if result.status ~= "player_reply_required" then
            lines[2] = {speaker_id=result.responder_id, line=result.status}
        end
        local function finish(completed)
            if completed and result.status ~= "player_reply_required" then
                aftermath:exchanged(context, result, profiles[result.asker_id], profiles[result.responder_id])
                if result.decision_origin == "player" then aftermath:confirmed(context, result) end
            end
            if onDone then onDone(completed) end
        end
        if not context.focused then
            finish(true)
            return true
        end
        if sequence:play(context, lines, finish) then return true end
        finish(false)
        return false
    end
    local manual = ManualProtection.new({
        profile = Profiles.read,
        adults = Profiles.adults,
        removed = function(context, result, profiles)
            manuallyChanged[context.session_id] = true
            sequence:cancel(context.session_id)
            report("manual_protection_decision", {session_id=context.session_id, decision_maker_id=result.asker_id,
                wearer_id=context.actor_id, partner_id=result.responder_id, status=result.status, reason=result.reason})
            converse(context, result, profiles)
        end,
        restored = function(context, chooser)
            manuallyChanged[context.session_id] = true
            sequence:cancel(context.session_id)
            if not context.focused then return end
            local lines = {{speaker_id=chooser, line="manual_restore"}}
            local responder, onDone = aftermath:restorationReply(context, chooser)
            if responder then lines[2] = {speaker_id=responder, line="reassure"} end
            sequence:play(context, lines, onDone)
        end,
    })
    local staged = StagedProtection.new({
        addonId = addonId,
        profile = Profiles.read, authority = Profiles.authority, adults = Profiles.adults, controlled = controlled,
        jitter = options.autonomyJitter or function() return math.random(-1, 1) end,
        mode = function() return settings:mode(os.time()) end,
        supports = function() return connection.supports("participant_policy_action_scope") == 1 end,
        registered = function() return connection.registered() end,
        manuallyAsked = function(id) return manuallyChanged[id] == true end,
        converse = converse,
        conceptionCapable = function(context, snapshot)
            return context.lead_in == true or SceneTrust.reviewedScene(snapshot)
        end,
        committed = function(...) aftermath:confirmed(...) end,
        request = function(...) return connection.request(...) end,
        report = report,
    })
    local observer = Observer.new(function(decision, event, automated)
        report("finish_observed", decision)
        attempts:observe(decision, event, automated)
    end, function(event, instance, actor, target)
        return staged:conceptionAuthority(event, instance, actor, target)
    end)
    connection = Connection.new(addonId, EVENTS, report,
        function(event, instance)
            sequence:onEvent(event, instance)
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
            manual:onEvent(event, instance)
            staged:onEvent(event, instance)
            if event.name == "session_ended" and event.session_id then manuallyChanged[event.session_id] = nil end
        end,
        function()
            attempts:reset()
            sequence:reset()
            manual:reset()
            aftermath:reset()
            staged:reset()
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
            aftermath:tick()
            staged:tick(now)
        end,
        function(snapshot, instance)
            staged:onEvent(snapshot, instance)
        end)

    return {
        on_tick = connection.on_tick,
        on_lua_message = function(self, component, kind, content)
            if kind == JournalLink.REPLY then
                link:receive(content, component:GetOwnerEntityId(), os.time())
            elseif kind == AutonomySettings.REPLY then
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
            return {}
        end,
    }
end

return Runtime
