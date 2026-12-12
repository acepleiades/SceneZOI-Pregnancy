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

local function busy(cards, row)
    row.current_card = eventId(cards.CurrentEvent)
    if row.current_card then return true end
    local queue = cards.ChoiceCardEventQueue
    row.queued = queue.Num and queue:Num() or #queue
    return row.queued > 0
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
    if yes and no then return "dismiss", "conflicting_receipts" end
    if yes then return "accept" end
    if no then return "decline" end
end

local function diagnosticId(value)
    if type(value) == "string" and value:match("^[1-9]%d*$") then return value end
end

function PlayerPrompt.new(report)
    local active
    local prompt = {}

    local function emit(kind, row, reason)
        if not report then return end
        pcall(report, "protection_prompt_" .. kind, {
            asker_id=diagnosticId(row.asker), responder_id=diagnosticId(row.responder),
            session_id=row.session, node_id=row.node, stage=row.stage, card_id=row.card, reason=reason,
            current_card=row.current_card, queued=row.queued, became_current=row.shown,
        })
    end

    local function reject(row, reason)
        emit("rejected", row, reason)
        return false, reason
    end

    local function close(row, kind, reason)
        if active ~= row then return end
        active = nil
        pcall(function()
            local responder = Profiles.findAdult(row.responder)
            if responder then clear(responder) end
        end)
        emit(kind, row, reason)
    end

    function prompt:open(askerId, responderId, question, answer, context)
        local row = {asker=askerId, responder=responderId, session=context and context.session_id,
            node=context and context.node_id, stage=context and context.stage}
        if active then return reject(row, "already_open") end
        if type(askerId) ~= "string" or type(responderId) ~= "string" or askerId == responderId
            or type(question) ~= "string" or type(answer) ~= "function" then return reject(row, "invalid_request") end
        local suffix = question:match("^" .. QUESTION_PREFIX .. "(Ask%a+)$")
        if not suffix then return reject(row, "invalid_question_key") end
        row.card, row.answer, row.expires = CARD_PREFIX .. suffix, answer, os.time() + DELIVERY_SECONDS
        local called, opened, reason = pcall(function()
            local cards = manager()
            if not cards then return false, "manager_unavailable" end
            if busy(cards, row) then return false, "native_card_busy" end
            local asker, responder = endpoints(row)
            if not asker or not responder then return false, "participants_unavailable" end
            if not clear(responder) then return false, "receipt_cleanup_failed" end
            row.sender, row.receiver = asker:GetEntityId(), responder:GetEntityId()
            if cards:AddChoiceCardEventByChoiceCardId(row.card, row.sender, row.receiver) == false then
                return false, "native_enqueue_rejected"
            end
            return true
        end)
        if not called then return reject(row, "native_enqueue_failed") end
        if not opened then return reject(row, reason) end
        active = row
        emit("enqueued", row)
        return function() close(row, "dismissed", "cancelled") end
    end

    function prompt:tick()
        local row = active
        if not row then return end
        local now = os.time()
        local ok, visible, result, reason = pcall(function()
            local asker, responder = endpoints(row)
            if not asker or not responder then return false, "dismiss", "participants_unavailable" end
            local cards = manager()
            local current = cards and cards.CurrentEvent
            return owns(current, row), readAnswer(responder)
        end)
        if ok and visible then
            if not row.shown then row.shown = true; emit("shown", row) end
            row.absentBy = nil
        elseif row.shown then
            row.absentBy = row.absentBy or now + FINISH_SECONDS
        end
        if not result and (row.absentBy and now >= row.absentBy or not row.shown and now >= row.expires) then
            result = "dismiss"
            reason = row.shown and "no_receipt_after_close" or "delivery_timeout"
        end
        if result then
            if result == "dismiss" then
                close(row, "dismissed", reason)
                row.answer(nil)
            else
                close(row, "response", result == "accept" and "accepted" or "declined")
                row.answer(result == "accept")
            end
        end
    end

    function prompt:isOpen() return active ~= nil end

    function prompt:reset()
        if active then close(active, "dismissed", "reset") end
    end

    return prompt
end

return PlayerPrompt
