-- SPDX-License-Identifier: GPL-3.0-only
local Settings = require("SceneZOIPregnancy.AutonomySettings")
local Relay = dofile("workspace/lua/B1/SceneZOIPregnancy/SettingsRelay.lua")

local first, other = {Value = 101}, {Value = 202}
local now, raw, cliReads = 20, nil, 0
local storedOnRelay = true
local carrier = first
local component = {GetOwner = function()
    return {GetEntityId = function() return carrier end}
end}
local settings, lastRequest
inzoi = {
    cli = {execute = function(command)
        assert(command == "uimod.cfg_load mod_id=SceneZOIPregnancy_77FD0233 section=pregnancy_settings key=autonomy_mode")
        cliReads = cliReads + 1
        return raw ~= nil, "", raw
    end},
    message = {send_to_sim = function(id, kind, reply)
        assert(kind == Settings.REPLY)
        settings:receive(reply, id, now)
    end},
}
settings = Settings.new({send = function(id, kind, payload)
    assert(kind == "SceneZOIPregnancy.Settings.Request")
    lastRequest = payload
    if storedOnRelay then
        carrier = id
        Relay.receive(component, kind, payload)
    end
end})

assert(settings:mode(now) == "off")
settings:tick(first, now)
assert(settings:mode(now) == "off" and cliReads == 1)
settings:tick(first, now)
assert(cliReads == 1, "Poll at most once per second")

now, raw = 21, '{"value":"full"}'
settings:tick(first, now)
assert(settings:mode(now) == "full")
local previous = lastRequest
now, raw = 22, ' npc_only\n'
settings:tick(first, now)
assert(settings:mode(now) == "npc_only")
settings:receive(previous .. "|full", first, now)
assert(settings:mode(now) == "npc_only", "Delayed prior replies cannot change the mode")

now, raw = 23, '{"value":"unexpected"}'
settings:tick(first, now)
assert(settings:mode(now) == "off")
Relay.receive(component, "SceneZOIPregnancy.Settings.Request", "invalid")
assert(cliReads == 4, "Invalid requests cannot run a config command")

now, raw = 24, "full"
settings:tick(first, now)
assert(settings:mode(now) == "full")
now, storedOnRelay = 25, false
settings:tick(first, now)
assert(settings:mode(now) == "full")
settings:receive(lastRequest .. "|off", other, now)
assert(settings:mode(now) == "full", "Only the current carrier can return a setting")
assert(settings:mode(27) == "off", "A silent relay cannot extend the cached permission")
settings:receive(lastRequest .. "|full", first, 28)
assert(settings:mode(28) == "off", "An old matching response cannot renew permission after a pause")

now, storedOnRelay = 29, true
settings:tick(other, now)
assert(settings:mode(now) == "full")
settings:reset()
assert(settings:mode(now) == "off")
now, raw = 30, nil
settings:tick(other, now)
assert(settings:mode(now) == "off", "A missing preference after remount stays off")

print("Pregnancy autonomy preference tests passed")
