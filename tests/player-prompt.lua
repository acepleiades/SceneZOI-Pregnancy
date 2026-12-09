-- SPDX-License-Identifier: GPL-3.0-only
local PlayerPrompt = require("SceneZOIPregnancy.PlayerPrompt")
local Json = require("SceneZOIAddon.Json")
local Relay = dofile("workspace/lua/B1/SceneZOIPregnancy/PromptRelay.lua")

local now = 100
os.time = function() return now end
local mailbox, answers, owner = {}, {}, {}
local actor = {Value=101}
local component = {GetOwner=function()
    return {GetEntityId=function() return actor end}
end}
local prompt = PlayerPrompt.new()
inzoi = {
    FB1EntityId = function() return {} end,
    cli = {execute=function(command)
        local action, key, arg = command:match("^uimod%.cfg_(%a+) .* key=(%a+)(.*)$")
        if action == "save" then
            mailbox[key] = assert(arg:match("^ value=(.+)$"))
            return true
        end
        if action == "load" then return true, "", Json.encode({value=mailbox[key]}) end
        error(command)
    end},
    message = {
        send_to_client=function(id, kind, content)
            assert(id.Value == actor.Value and kind == Relay.REQUEST)
            Relay.receive(owner, component, content)
        end,
        send_to_sim=function(id, kind, content)
            assert(kind == PlayerPrompt.REPLY)
            prompt:receive(content, id)
        end,
    },
}

local function request()
    return Json.decode((mailbox.request:gsub("..", function(pair) return string.char(tonumber(pair, 16)) end)))
end

local function open()
    return assert(prompt:open("101", "민아 구", "mod_SpeechBubble_SceneZOIPregnancy_AskConceive", "ko-kr", function(choice)
        answers[#answers+1] = choice == nil and "dismiss" or choice
    end))
end

local close = open()
local first = request()
assert(first.open and first.name == "민아 구" and first.expires_at > now and first.language == "ko-kr")
assert(first.target_id == "101" and first.question_id == "mod_SpeechBubble_SceneZOIPregnancy_AskConceive")
prompt:receive(first.token .. "|yes", {Value=202})
assert(#answers == 0)
mailbox.reply = first.token .. "|shown"
Relay.tick(owner)
now = first.expires_at + 1
Relay.tick(owner)
assert(#answers == 0 and request().open, "A visible prompt can wait beyond its delivery timeout")
mailbox.reply = first.token .. "|no"
now = now + 1
Relay.tick(owner)
assert(answers[1] == false and not request().open)
prompt:receive(first.token .. "|yes", actor)
assert(#answers == 1)

open()
local second = request()
assert(second.token ~= first.token)
close()
assert(request().open and request().token == second.token, "An older close cannot remove a later prompt")
mailbox.reply = second.token .. "|yes"
Relay.tick(owner)
assert(answers[2] == true and not request().open)

open()
now = request().expires_at
Relay.tick(owner)
assert(answers[3] == "dismiss" and not request().open, "An undelivered prompt expires without a choice")

open()
prompt:reset()
assert(not request().open and #answers == 3)
print("Pregnancy prompt relay tests passed")
