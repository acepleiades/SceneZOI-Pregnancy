-- SPDX-License-Identifier: GPL-3.0-only
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local PlayerPrompt = {}

local QUESTION_PREFIX = "mod_SpeechBubble_SceneZOIPregnancy_"
local CARD_PREFIX = "SceneZOIPregnancy_Protection_"
local ACCEPTED = "SceneZOIPregnancy_PromptAccepted"
local DECLINED = "SceneZOIPregnancy_PromptDeclined"
local DELIVERY_SECONDS = 8
local FINISH_SECONDS = 2

local function manager()
    return inzoi.getB2Manager("FB2ChoiceCardManager")
end

local function eventId(event)
    local id = event and event.ChoiceCardId
    if type(id) == "string" and id ~= "" and id ~= "None" then return id end
end

local function busy(cards)
    if eventId(cards.CurrentEvent) then return true end
    local queue = cards.ChoiceCardEventQueue
    if queue.Num then return queue:Num() > 0 end
    return #queue > 0
end

local function owns(event, row)
    return eventId(event) == row.card
        and event.SenderEntityId.Value == row.sender.Value and event.ReceiverEntityId.Value == row.receiver.Value
end

local function clear(person)
    for _, tag in ipairs({ACCEPTED, DECLINED}) do
        if person:HasTag(tag) then person:RemoveTag_WithLock(tag) end
        if person:HasTag(tag) ~= false then return false end
    end
    return true
end

local function endpoints(row)
    return Profiles.findAdult(row.asker), Profiles.findAdult(row.responder)
end

local function readAnswer(responder)
    local yes = responder:HasTag(ACCEPTED)
    local no = responder:HasTag(DECLINED)
    if yes and no then return "dismiss" end
    if yes then return "accept" end
    if no then return "decline" end
end

function PlayerPrompt.new()
    local active
    local prompt = {}

    local function close(row)
        if active ~= row then return end
        active = nil
        pcall(function()
            local responder = Profiles.findAdult(row.responder)
            if responder then clear(responder) end
        end)
    end

    function prompt:open(askerId, responderId, question, answer)
        if active or type(askerId) ~= "string" or type(responderId) ~= "string" or askerId == responderId
            or type(question) ~= "string" or type(answer) ~= "function" then return false end
        local suffix = question:match("^" .. QUESTION_PREFIX .. "(Ask%a+)$")
        if not suffix then return false end
        local row = {asker=askerId, responder=responderId, card=CARD_PREFIX .. suffix,
            answer=answer, expires=os.time() + DELIVERY_SECONDS}
        local called, opened = pcall(function()
            local cards = manager()
            if not cards or busy(cards) then return false end
            local asker, responder = endpoints(row)
            if not asker or not responder or not clear(responder) then return false end
            row.sender, row.receiver = asker:GetEntityId(), responder:GetEntityId()
            return cards:AddChoiceCardEventByChoiceCardId(row.card, row.sender, row.receiver) ~= false
        end)
        if not called or not opened then return false end
        active = row
        return function() close(row) end
    end

    function prompt:tick()
        local row = active
        if not row then return end
        local now = os.time()
        local ok, visible, result = pcall(function()
            local asker, responder = endpoints(row)
            if not asker or not responder then return false, "dismiss" end
            local cards = manager()
            local current = cards and cards.CurrentEvent
            return owns(current, row), readAnswer(responder)
        end)
        if ok and visible then
            row.absentBy, row.shown = nil, true
        elseif row.shown then
            row.absentBy = row.absentBy or now + FINISH_SECONDS
        end
        if not result and (row.absentBy and now >= row.absentBy or not row.shown and now >= row.expires) then
            result = "dismiss"
        end
        if result then
            close(row)
            if result == "dismiss" then row.answer(nil) else row.answer(result == "accept") end
        end
    end

    function prompt:isOpen() return active ~= nil end

    function prompt:reset()
        if active then close(active) end
    end

    return prompt
end

return PlayerPrompt
