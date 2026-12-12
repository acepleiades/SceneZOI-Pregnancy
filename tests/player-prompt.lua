-- SPDX-License-Identifier: GPL-3.0-only
local now = 100
os.time = function() return now end

local accepted = "SceneZOIPregnancy_PromptAccepted"
local declined = "SceneZOIPregnancy_PromptDeclined"
local cardId = "SceneZOIPregnancy_Protection_AskConceive"
local function adult(id)
    local tags = {}
    local person = {id={Value=id}, tags=tags}
    function person:GetEntityId() return self.id end
    function person:HasTag(tag) return self.tags[tag] == true end
    function person:RemoveTag_WithLock(tag) self.tags[tag] = nil end
    return person
end

local asker, responder, unrelated = adult(100), adult(101), adult(202)
local people = {["100"]=asker, ["101"]=responder, ["202"]=unrelated}
package.loaded["SceneZOIPregnancy.ConversationProfiles"] = {findAdult=function(id) return people[id] end}
local cards = {CurrentEvent={ChoiceCardId="None"}, ChoiceCardEventQueue={}}
function cards:AddChoiceCardEventByChoiceCardId(id, sender, receiver)
    assert(id == cardId and sender.Value == asker.id.Value and receiver.Value == responder.id.Value)
    self.event = {ChoiceCardId=id, SenderEntityId=sender, ReceiverEntityId=receiver}
end
function cards:OnFinishChoiceCardEvent()
    error("The add-on must not close arbitrary native cards.")
end

inzoi = {getB2Manager=function(id)
    assert(id == "FB2ChoiceCardManager")
    return cards
end}

local answers, diagnostics = {}, {}
local PlayerPrompt = require("SceneZOIPregnancy.PlayerPrompt")
local prompt = PlayerPrompt.new(function(kind, data)
    assert(data.asker_id == "100" and data.responder_id == "101")
    assert(data.card_id == nil or data.card_id == cardId)
    diagnostics[#diagnostics+1] = kind .. ":" .. (data.reason or "")
end)
local function request()
    return prompt:open("100", "101", "mod_SpeechBubble_SceneZOIPregnancy_AskConceive", function(answer)
        answers[#answers+1] = answer == nil and "dismiss" or answer
    end)
end

cards.CurrentEvent = {ChoiceCardId="Stock_Relationship"}
local opened, reason = request()
assert(opened == false and reason == "native_card_busy" and not prompt:isOpen(),
    "An active stock card takes precedence")
cards.CurrentEvent = {ChoiceCardId="None"}
cards.ChoiceCardEventQueue = {{}}
assert(request() == false and not prompt:isOpen(), "A queued stock card takes precedence")
cards.ChoiceCardEventQueue = {Num=function() return 1 end}
assert(request() == false and not prompt:isOpen(), "Native wrapped queues take precedence")
cards.ChoiceCardEventQueue = {}

responder.tags[accepted] = true
local closeFirst = assert(request())
assert(not responder:HasTag(accepted), "Reopening clears stale receipt tags")
assert(request() == false and prompt:isOpen())
cards.CurrentEvent = cards.event
prompt:tick()
now = now + 9
prompt:tick()
assert(#answers == 0 and prompt:isOpen(), "Visible cards use the native timer")

cards.CurrentEvent = {ChoiceCardId="None"}
responder.tags[declined] = true
prompt:tick()
assert(answers[1] == false and not prompt:isOpen(), "A native decline or negative timeout keeps protection")
assert(not responder:HasTag(declined))

assert(request())
closeFirst()
assert(prompt:isOpen(), "A retired cancel callback cannot cancel a newer card")
responder.tags[accepted] = true
prompt:tick()
assert(answers[2] == true and not prompt:isOpen(), "A receipt arriving before the first presentation tick is accepted")
assert(not responder:HasTag(accepted))

assert(request())
asker.tags[accepted], unrelated.tags[accepted] = true, true
now = now + 8
prompt:tick()
assert(answers[3] == "dismiss" and not prompt:isOpen(), "A failed delivery or other person's receipt cannot accept")

assert(request())
cards.CurrentEvent = cards.event
prompt:tick()
cards.CurrentEvent = {ChoiceCardId="Stock_Visitor"}
prompt:tick()
assert(prompt:isOpen(), "Native completion gets time to commit its receipt")
now = now + 2
prompt:tick()
assert(answers[4] == "dismiss" and not prompt:isOpen(), "A popup closed without an answer leaves no decision")
assert(cards.CurrentEvent.ChoiceCardId == "Stock_Visitor")
cards.CurrentEvent = {ChoiceCardId="None"}

assert(request())
responder.tags[accepted], responder.tags[declined] = true, true
prompt:tick()
assert(answers[5] == "dismiss" and not prompt:isOpen(), "Conflicting receipts cannot accept")

assert(request())
prompt:reset()
responder.tags[accepted] = true
prompt:tick()
assert(not prompt:isOpen() and #answers == 5, "A late answer to a cancelled request cannot resolve it")
assert(request() and not responder:HasTag(accepted))
prompt:reset()

cardId = "SceneZOIPregnancy_Protection_AskAfterOral"
assert(prompt:open("100", "101", "mod_SpeechBubble_SceneZOIPregnancy_AskAfterOral", function(answer)
    answers[#answers+1] = answer
end))
responder.tags[accepted] = true
prompt:tick()
assert(answers[6] == true and not prompt:isOpen(), "The transition card uses the same recipient-only answer receipt")

local enqueue = cards.AddChoiceCardEventByChoiceCardId
cards.AddChoiceCardEventByChoiceCardId = function() return false end
local afterOral = "mod_SpeechBubble_SceneZOIPregnancy_AskAfterOral"
opened, reason = prompt:open("100", "101", afterOral, function() error("An unqueued card cannot answer") end)
assert(opened == false and reason == "native_enqueue_rejected" and not prompt:isOpen())
cards.AddChoiceCardEventByChoiceCardId = function() error("Native failure text") end
opened, reason = prompt:open("100", "101", afterOral, function() error("An unqueued card cannot answer") end)
assert(opened == false and reason == "native_enqueue_failed" and not prompt:isOpen())
cards.AddChoiceCardEventByChoiceCardId = enqueue

local cancel = assert(prompt:open("100", "101", afterOral, function() error("A cancelled card cannot answer") end))
cancel()
assert(not prompt:isOpen())

local prefix = "protection_prompt_"
local expected = {
    "rejected:native_card_busy", "rejected:native_card_busy", "rejected:native_card_busy",
    "enqueued:", "rejected:already_open", "shown:", "response:declined",
    "enqueued:", "response:accepted",
    "enqueued:", "dismissed:delivery_timeout",
    "enqueued:", "shown:", "dismissed:no_receipt_after_close",
    "enqueued:", "dismissed:conflicting_receipts",
    "enqueued:", "dismissed:reset",
    "enqueued:", "dismissed:reset",
    "enqueued:", "response:accepted",
    "rejected:native_enqueue_rejected", "rejected:native_enqueue_failed",
    "enqueued:", "dismissed:cancelled",
}
assert(#diagnostics == #expected)
for index, event in ipairs(expected) do
    assert(diagnostics[index] == prefix .. event, diagnostics[index])
end

local noisyPrompt = PlayerPrompt.new(function() error("Logging unavailable") end)
local close = assert(noisyPrompt:open("100", "101", afterOral, function() end))
close()
assert(not noisyPrompt:isOpen(), "Logging failures cannot affect native prompt lifecycle")
print("Pregnancy native ChoiceCard tests passed")
