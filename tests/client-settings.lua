-- SPDX-License-Identifier: GPL-3.0-only
local Settings = require("SceneZOIPregnancy.ClientSettings")
local Relay = dofile("workspace/lua/B1/SceneZOIPregnancy/SettingsRelay.lua")

local first, other = {Value = 101}, {Value = 202}
local now, dataReads = 20, 0
os.time = function() return now end
local transmit = true
local bag = "SceneZOIPregnancy_TakeEmergencyContraception"
local buff = "SceneZOIPregnancy_EmergencyContraceptionAvailable"
local function row(id, actions)
    return '{"_row_name":"' .. id .. '"' .. (actions or "") .. "}"
end
local kitRows = {
    [bag] = row(bag), [buff] = row(buff),
    MedicalKit01 = row("MedicalKit01", ',"interactionBagList":["' .. bag .. '"]'),
    MedicalKit02 = row("MedicalKit02", ',"interactionBagList":["Object_MedicalKit01"]'),
}
local carrier, lastRequest, settings
local component = {GetOwner = function()
    return {GetEntityId = function() return carrier end}
end}
inzoi = {
    cli = {execute = function(command)
        if command == "gameplay.get_settings" then return true, "", '{"Language":"pt_BR-MOD"}' end
        local _, key = command:match("^data%.table_get alias=(%w+) row=([%w_]+)$")
        assert(key, "Unexpected client setting read: " .. command)
        dataReads = dataReads + 1
        return kitRows[key] ~= nil, "", kitRows[key]
    end},
    message = {send_to_sim = function(id, kind, reply)
        assert(kind == Settings.REPLY)
        settings:receive(reply, id, now)
    end},
}
settings = Settings.new({send = function(id, kind, payload)
    assert(kind == "SceneZOIPregnancy.Settings.Request")
    lastRequest = payload
    if transmit then
        carrier = id
        Relay.receive(component, kind, payload)
    end
end})

assert(settings:language() == "en-us" and not settings:kitSupported(now))
settings:tick(first, now)
assert(settings:language() == "pt-br" and dataReads == 4)
assert(not settings:kitSupported(now), "Both First Aid Kit rows must expose the action")
local previous = lastRequest
settings:tick(first, now)
assert(lastRequest == previous, "Poll at most once per second")
Relay.receive(component, "SceneZOIPregnancy.Settings.Request", "invalid")
assert(dataReads == 4)

kitRows.MedicalKit02 = row("MedicalKit02", ',"interactionBagList":["' .. bag .. '"]')
now = 23
settings:tick(first, now)
assert(settings:kitSupported(now) and dataReads == 8)
settings:receive(previous .. "|0|en-us", first, now)
assert(settings:kitSupported(now) and settings:language() == "pt-br", "Ignore delayed prior replies")

now, transmit = 24, false
settings:tick(first, now)
settings:receive(lastRequest .. "|0|en-us", other, now)
assert(settings:kitSupported(now), "Only the current carrier can return client settings")
assert(not settings:kitSupported(26), "A silent relay cannot extend cached kit support")
settings:receive(lastRequest .. "|1|en-us", first, 27)
assert(not settings:kitSupported(27), "Ignore an expired matching reply")

now, transmit = 28, true
settings:tick(other, now)
assert(settings:kitSupported(now) and settings:language() == "pt-br")
settings:reset()
assert(not settings:kitSupported(now) and settings:language() == "en-us")

print("Pregnancy kit and language relay tests passed")
