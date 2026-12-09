-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local PlayerPrompt = {}

local REQUEST = "SceneZOIPregnancy.Prompt.Request"
local OPEN_SECONDS = 8
PlayerPrompt.REPLY = "SceneZOIPregnancy.Prompt.Reply"

local function encode(row)
    return (Json.encode(row):gsub(".", function(byte) return ("%02x"):format(byte:byte()) end))
end

function PlayerPrompt.new()
    local active, serial = nil, 0
    local prompt = {}

    local function send(row, packet)
        local ok, accepted = pcall(inzoi.message.send_to_client, row.id, REQUEST, packet)
        return ok and accepted ~= false
    end

    local function close(row)
        if active ~= row then return end
        active = nil
        send(row, row.token .. "|close|" .. encode({token=row.token, open=false}))
    end

    function prompt:open(target, name, question, language, answer)
        if active or type(target) ~= "string" or not target:match("^[1-9]%d*$")
            or type(name) ~= "string" or name == "" or #name > 200
            or type(question) ~= "string" or type(answer) ~= "function" then return false end
        local id = inzoi.FB1EntityId()
        id.Value = tonumber(target)
        local now = os.time()
        serial = serial + 1
        local token = ("prompt.%d.%d.%d"):format(now, math.random(1, 2147483647), serial)
        local expires = now + OPEN_SECONDS
        local row = {id=id, token=token, answer=answer}
        local payload = {token=token, target_id=target, name=name, question_id=question,
            language=language, expires_at=expires, open=true}
        active = row
        if not send(row, token .. "|" .. expires .. "|" .. encode(payload)) then
            close(row)
            return false
        end
        return function() close(row) end
    end

    function prompt:receive(content, id)
        if not active or not id or id.Value ~= active.id.Value or type(content) ~= "string" or #content > 96 then return end
        local token, choice = content:match("^(prompt%.%d+%.%d+%.%d+)|([a-z]+)$")
        if token ~= active.token or (choice ~= "yes" and choice ~= "no" and choice ~= "dismiss") then return end
        local row = active
        close(row)
        if choice == "dismiss" then row.answer(nil) else row.answer(choice == "yes") end
    end

    function prompt:isOpen() return active ~= nil end

    function prompt:reset()
        if active then close(active) end
    end

    return prompt
end

return PlayerPrompt
