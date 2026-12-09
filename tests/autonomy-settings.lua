-- SPDX-License-Identifier: GPL-3.0-only
local Settings = require("SceneZOIPregnancy.AutonomySettings")
local Relay = dofile("workspace/lua/B1/SceneZOIPregnancy/SettingsRelay.lua")

local first, other = {Value = 101}, {Value = 202}
local now, raw, cliReads = 20, nil, 0
local kitRows = {}
local dataReads = 0
local bag = "SceneZOIPregnancy_TakeEmergencyContraception"
local buff = "SceneZOIPregnancy_EmergencyContraceptionAvailable"
local storedOnRelay = true
local carrier = first
local component = {GetOwner = function()
    return {GetEntityId = function() return carrier end}
end}
local settings, lastRequest
inzoi = {
    cli = {execute = function(command)
        if command == "gameplay.get_settings" then return true, "", '{"Language":"pt_BR-MOD"}' end
        local alias, row = command:match("^data%.table_get alias=(%w+) row=([%w_]+)$")
        if alias then
            dataReads = dataReads + 1
            local response = kitRows[row]
            return response ~= nil, "", response
        end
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
assert(not settings:kitSupported(now))
settings:tick(first, now)
assert(settings:mode(now) == "npc_only" and cliReads == 1)
assert(settings:language() == "pt-br")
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
assert(settings:mode(now) == "npc_only", "A missing preference starts in NPC Only")

local function row(id, supplement)
    return '{"_row_name":"' .. id .. '"' .. (supplement or "") .. "}"
end
kitRows[bag] = row(bag)
kitRows[buff] = row(buff)
kitRows.MedicalKit01 = row("MedicalKit01", ',"interactionBagList":["' .. bag .. '"]')
kitRows.MedicalKit02 = row("MedicalKit02", ',"interactionBagList":["Object_MedicalKit01"]')
Relay = dofile("workspace/lua/B1/SceneZOIPregnancy/SettingsRelay.lua")
now = 31
settings:tick(other, now)
assert(not settings:kitSupported(now), "A kit selector left unpatched cannot activate the exposure delay")
kitRows.MedicalKit02 = row("MedicalKit02", ',"interactionBagList":["' .. bag .. '"]')
Relay = dofile("workspace/lua/B1/SceneZOIPregnancy/SettingsRelay.lua")
now, raw = 32, "full"
settings:tick(other, now)
assert(settings:kitSupported(now) and settings:mode(now) == "full")
assert(not settings:kitSupported(now + 3), "Capability is valid only while the matching relay is fresh")
assert(dataReads >= 8)

storedOnRelay = false
now = 33
settings:tick(other, now)
settings:receive(lastRequest .. "|npc_only", other, now)
assert(settings:mode(now) == "npc_only" and not settings:kitSupported(now),
    "An older relay maintains the preference but does not claim kit capability")

print("Pregnancy autonomy preference tests passed")
