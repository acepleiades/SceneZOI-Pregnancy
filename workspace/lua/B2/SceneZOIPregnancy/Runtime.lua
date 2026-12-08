-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local Connection = require("SceneZOIPregnancy.Connection")
local Observer = require("SceneZOIPregnancy.Observer")
local AttemptQueue = require("SceneZOIPregnancy.AttemptQueue")
local Native = require("SceneZOIPregnancy.NativePregnancy")

local Runtime = {}

local function log(kind, data)
    print("[SceneZOI Pregnancy] " .. kind .. " " .. Json.encode(data))
end

function Runtime.new(options)
    options = options or {}
    local report = options.report or log
    local attempts = AttemptQueue.new({
        inspect = Native.inspect,
        roll = options.roll or math.random,
        begin = options.begin,
        report = report,
    })
    local observer = Observer.new(function(decision, event)
        report("finish_observed", decision)
        attempts:observe(decision, event)
    end)

    return Connection.new(options.addonId or "scenezoi.pregnancy", {"task_completed", "session_ended"}, report,
        function(event, instance)
            if event.name == "session_ended" then
                attempts:finish(event, instance)
            else
                observer:observe(event, instance)
            end
        end,
        function() attempts:reset() end)
end

return Runtime
