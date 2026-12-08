-- SPDX-License-Identifier: GPL-3.0-only
local SettingsRelay = {}

local REQUEST = "SceneZOIPregnancy.Settings.Request"
local REPLY = "SceneZOIPregnancy.Settings.Reply"
local READ = "uimod.cfg_load mod_id=SceneZOIPregnancy_77FD0233 section=pregnancy_settings key=autonomy_mode"

local function storedMode()
    local called, ok, label, data = pcall(inzoi.cli.execute, READ)
    local raw = called and ok and (data or label)
    if type(raw) ~= "string" then return "off" end
    local mode = raw:match('"value"%s*:%s*"([a-z_]+)"') or raw:match('^%s*([a-z_]+)%s*$')
    if mode == "npc_only" or mode == "full" then return mode end
    return "off"
end

function SettingsRelay.receive(component, kind, content)
    if kind ~= REQUEST or type(content) ~= "string" or #content > 96
        or not content:match("^settings%.%d+%.%d+%.%d+$") then return end
    local actor = component:GetOwner()
    local id = actor and actor:GetEntityId()
    if id and id.Value > 0 then
        pcall(inzoi.message.send_to_sim, id, REPLY, content .. "|" .. storedMode())
    end
end

return SettingsRelay
