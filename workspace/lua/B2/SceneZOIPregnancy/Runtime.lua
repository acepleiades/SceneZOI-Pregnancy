-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local Connection = require("SceneZOIPregnancy.Connection")
local Observer = require("SceneZOIPregnancy.Observer")
local AttemptQueue = require("SceneZOIPregnancy.AttemptQueue")
local Journal = require("SceneZOIPregnancy.Journal")
local JournalLink = require("SceneZOIPregnancy.JournalLink")
local Native = require("SceneZOIPregnancy.NativePregnancy")
local ConversationPanel = require("SceneZOIPregnancy.ConversationPanel")
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")
local Aftermath = require("SceneZOIPregnancy.Aftermath")
local NativeConsequences = require("SceneZOIPregnancy.NativeConsequences")

local Runtime = {}

local EVENTS = {
    "session_started", "session_ending", "session_ended", "node_entered", "node_leaving",
    "appearance_changed", "addon_control_changed", "task_completed", "panel_action_clicked",
}

local function log(kind, data)
    print("[SceneZOI Pregnancy] " .. kind .. " " .. Json.encode(data))
end

function Runtime.new(options)
    options = options or {}
    local report = options.report or log
    local link
    local attempts = AttemptQueue.new({
        inspect = Native.inspect,
        roll = options.roll or math.random,
        begin = options.begin,
        authorizeHandoff = function(_, _, complete) return link:authorize(complete, os.time()) end,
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
    local observer = Observer.new(function(decision, event)
        report("finish_observed", decision)
        attempts:observe(decision, event)
    end)

    local connection
    local addonId = options.addonId or "scenezoi.pregnancy"
    local aftermath = Aftermath.new({
        profile = Profiles.read,
        minutes = NativeConsequences.minutes,
        mood = NativeConsequences.mood,
        relationship = NativeConsequences.relationship,
        report = report,
    })
    local panel = ConversationPanel.new({
        addonId = addonId,
        canDelegate = function() return connection.supports("participant_policy_delegation") == 1 end,
        profile = Profiles.read,
        adults = Profiles.adults,
        controlled = function()
            local id = inzoi.FB2ControllerSystem.GetPossessEntityId()
            return id and tostring(id.Value)
        end,
        report = report,
        exchanged = function(...) aftermath:exchanged(...) end,
        confirmed = function(...) aftermath:confirmed(...) end,
        reassured = function(...) aftermath:reassured(...) end,
        request = function(...) return connection.request(...) end,
    })
    connection = Connection.new(addonId, EVENTS, report,
        function(event, instance)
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
            panel:onEvent(event, instance)
        end,
        function()
            attempts:reset()
            panel:reset()
            aftermath:reset()
        end,
        function(id, now)
            link:tick(id, now)
            panel:tick(now)
            aftermath:tick()
        end,
        function(snapshot, instance) panel:onEvent(snapshot, instance) end)

    return {
        on_tick = connection.on_tick,
        on_lua_message = function(self, component, kind, content)
            if kind == JournalLink.REPLY then
                link:receive(content, component:GetOwnerEntityId(), os.time())
            else
                connection.on_lua_message(self, component, kind, content)
            end
        end,
        on_end = function(self)
            if connection.on_end(self) then link:close() end
        end,
        on_savegame = function()
            attempts:interruptForSave()
            link:interruptForSave()
            aftermath:reset()
            return {}
        end,
    }
end

return Runtime
