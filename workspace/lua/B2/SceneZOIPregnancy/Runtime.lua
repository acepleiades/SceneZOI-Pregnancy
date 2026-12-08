-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local Connection = require("SceneZOIPregnancy.Connection")
local Observer = require("SceneZOIPregnancy.Observer")
local AttemptQueue = require("SceneZOIPregnancy.AttemptQueue")
local Journal = require("SceneZOIPregnancy.Journal")
local JournalLink = require("SceneZOIPregnancy.JournalLink")
local Native = require("SceneZOIPregnancy.NativePregnancy")

local Runtime = {}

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

    local connection = Connection.new(options.addonId or "scenezoi.pregnancy", {"task_completed", "session_ended"}, report,
        function(event, instance)
            if event.name == "session_ended" then
                attempts:finish(event, instance)
            else
                observer:observe(event, instance)
            end
        end,
        function() attempts:reset() end,
        function(id, now) link:tick(id, now) end)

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
            return {}
        end,
    }
end

return Runtime
