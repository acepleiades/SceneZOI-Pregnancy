-- SPDX-License-Identifier: GPL-3.0-only
local SettingsRelay = {}

local REQUEST = "SceneZOIPregnancy.Settings.Request"
local REPLY = "SceneZOIPregnancy.Settings.Reply"
local READ = "uimod.cfg_load mod_id=SceneZOIPregnancy_77FD0233 section=pregnancy_settings key=autonomy_mode"
local BAG = "SceneZOIPregnancy_TakeEmergencyContraception"
local AVAILABLE = "SceneZOIPregnancy_EmergencyContraceptionAvailable"
local kitReady, checkedAt
local language, nextLanguageRead = "en-us", 0

local function gameLanguage()
    local now = os.time()
    if now >= nextLanguageRead then
        nextLanguageRead = now + 10
        local called, ok, label, data = pcall(inzoi.cli.execute, "gameplay.get_settings")
        local raw = called and ok and (data or label)
        local value = type(raw) == "string" and raw:match('"[Ll]anguage"%s*:%s*"([%w_-]+)"')
        if value then language = value:lower():gsub("_", "-"):gsub("%-mod$", "") end
    end
    return language
end

local function tableRow(alias, row)
    local called, ok, label, data = pcall(inzoi.cli.execute, "data.table_get alias=" .. alias .. " row=" .. row)
    local raw = called and ok and (data or label)
    if type(raw) == "string" and raw:match('"_row_name"%s*:%s*"([^"]+)"') == row then return raw end
end

local function patchedKit(row)
    local raw = tableRow("ObjectSelectionSet", row)
    return raw and raw:find('"' .. BAG .. '"', 1, true) ~= nil
end

local function kitSupported()
    local now = os.time()
    if checkedAt and now >= checkedAt and now - checkedAt < (kitReady and 10 or 3) then return kitReady end
    checkedAt = now
    kitReady = tableRow("InteractionBag", BAG) ~= nil and tableRow("Buff", AVAILABLE) ~= nil
        and patchedKit("MedicalKit01") == true and patchedKit("MedicalKit02") == true
    return kitReady
end

local function storedMode()
    local called, ok, label, data = pcall(inzoi.cli.execute, READ)
    local raw = called and ok and (data or label)
    if type(raw) ~= "string" then return "npc_only" end
    local mode = raw:match('"value"%s*:%s*"([a-z_]+)"') or raw:match('^%s*([a-z_]+)%s*$')
    if mode == "off" or mode == "npc_only" or mode == "full" then return mode end
    if mode then return "off" end
    return "npc_only"
end

function SettingsRelay.receive(component, kind, content)
    if kind ~= REQUEST or type(content) ~= "string" or #content > 96
        or not content:match("^settings%.%d+%.%d+%.%d+$") then return end
    local actor = component:GetOwner()
    local id = actor and actor:GetEntityId()
    if id and id.Value > 0 then
        pcall(inzoi.message.send_to_sim, id, REPLY, table.concat({content, storedMode(), kitSupported() and "1" or "0", gameLanguage()}, "|"))
    end
end

return SettingsRelay
