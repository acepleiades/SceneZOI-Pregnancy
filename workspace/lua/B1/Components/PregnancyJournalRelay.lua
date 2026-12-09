-- SPDX-License-Identifier: GPL-3.0-only
local SettingsRelay = require("SceneZOIPregnancy.SettingsRelay")
local PromptRelay = require("SceneZOIPregnancy.PromptRelay")
local M = {}
local CONFIG = " mod_id=SceneZOIPregnancy_77FD0233 section=pregnancy_journal key="
local REQUEST = "SceneZOIPregnancy.Journal.Request"
local REPLY = "SceneZOIPregnancy.Journal.Reply"
local MAX_PACKET = 140000
local POLL_WINDOW = 10

local function safePacket(value)
    if type(value) == "string" and #value <= MAX_PACKET and #value % 2 == 0 and value:match("^[0-9a-f]+$") then
        return value
    end
end

local function replyValue(raw)
    if type(raw) ~= "string" then return end
    return safePacket(raw) or safePacket(raw:match('"value"%s*:%s*"([0-9a-f]+)"'))
end

function M.on_lua_message(self, component, kind, content)
    if kind == PromptRelay.REQUEST then return PromptRelay.receive(self, component, content) end
    if kind ~= REQUEST then return SettingsRelay.receive(component, kind, content) end
    if not safePacket(content) then return end
    local called, ok = pcall(inzoi.cli.execute, "uimod.cfg_save" .. CONFIG .. "request value=" .. content)
    if called and ok then
        local now = os.time()
        self.journalRelay = {nextPoll = now, expires = now + POLL_WINDOW}
    end
end

function M.on_tick(self, component)
    PromptRelay.tick(self)
    local relay = self.journalRelay
    if not relay then return end
    local now = os.time()
    if now >= relay.expires then
        self.journalRelay = nil
        return
    end
    -- The UI answers while simulation time stands still in paused gameplay.
    if now < relay.nextPoll then return end
    relay.nextPoll = now + 1
    local called, ok, label, data = pcall(inzoi.cli.execute, "uimod.cfg_load" .. CONFIG .. "reply")
    local reply = called and ok and replyValue(data or label)
    if not reply then return end
    local actor = component:GetOwner()
    local receiver = actor and actor:GetEntityId()
    if receiver and receiver.Value > 0 then
        -- Dispatch does not guarantee delivery while the world is paused.
        -- The receiver only consumes the matching sender and sequence.
        pcall(inzoi.message.send_to_sim, receiver, REPLY, reply)
    end
end

function M.on_end(self)
    PromptRelay.reset(self)
    self.journalRelay = nil
end

return M
