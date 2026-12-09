-- SPDX-License-Identifier: GPL-3.0-only
local Relay = {REQUEST="SceneZOIPregnancy.Prompt.Request"}
local REPLY = "SceneZOIPregnancy.Prompt.Reply"
local CONFIG = " mod_id=SceneZOIPregnancy_77FD0233 section=pregnancy_prompt key="
local current

local function sendReply(id, token, result)
    pcall(inzoi.message.send_to_sim, id, REPLY, token .. "|" .. result)
end

local function writeRequest(value)
    local called, ok = pcall(inzoi.cli.execute, "uimod.cfg_save" .. CONFIG .. "request value=" .. value)
    return called and ok
end

local function close(row)
    current = nil
    local json = '{"open":false,"token":"' .. row.token .. '"}'
    writeRequest((json:gsub(".", function(byte) return ("%02x"):format(byte:byte()) end)))
end

function Relay.receive(owner, component, content)
    if type(content) ~= "string" or #content > 4096 then return end
    local token, deadline, packet = content:match("^(prompt%.%d+%.%d+%.%d+)|([a-z0-9]+)|([0-9a-f]+)$")
    if not token or #packet % 2 ~= 0 then return end
    if deadline == "close" then
        if current and current.owner == owner and current.token == token then close(current) end
        return
    end
    local zoi = component:GetOwner()
    local id = zoi and zoi:GetEntityId()
    if not id or id.Value <= 0 then return end
    deadline = tonumber(deadline)
    local now = os.time()
    if not deadline or deadline > now + 10 then return end
    if deadline <= now then return sendReply(id, token, "dismiss") end
    if current and current.token == token then return end
    if current then close(current) end
    current = {owner=owner, id=id, token=token, deadline=deadline, nextPoll=now}
    if not writeRequest(packet) then current.result = "dismiss" end
end

function Relay.tick(owner)
    local row = current
    if not row or row.owner ~= owner then return end
    local now = os.time()
    if now < row.nextPoll then return end
    row.nextPoll = now + 1
    if not row.result then
        local called, ok, label, data = pcall(inzoi.cli.execute, "uimod.cfg_load" .. CONFIG .. "reply")
        local raw = called and ok and (data or label)
        if type(raw) == "string" then
            raw = raw:match('"value"%s*:%s*"([^"]+)"') or raw
            local token, choice = raw:match("^(prompt%.%d+%.%d+%.%d+)|([a-z]+)$")
            if token == row.token then
                if choice == "shown" then row.shown = true end
                if choice == "yes" or choice == "no" or choice == "dismiss" then row.result = choice end
            end
        end
        if not row.result and not row.shown and now >= row.deadline then row.result = "dismiss" end
    end
    if row.result then sendReply(row.id, row.token, row.result) end
end

function Relay.reset(owner)
    if current and current.owner == owner then close(current) end
end

return Relay
