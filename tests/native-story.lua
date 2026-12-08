-- SPDX-License-Identifier: GPL-3.0-only
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local NativeStory = require("SceneZOIPregnancy.NativeStory")

local characters, speech = {}, {}
local function character(id)
    local records = {}
    local relationship = {}
    function relationship:TryAddRelationshipRecordData(target, key)
        records[#records + 1] = {target.Value, key}
        return true
    end
    local zoi = {}
    function zoi:GetEntityId() return {Value = tonumber(id)} end
    function zoi:GetComponent(component)
        assert(component == "Relationship", "Protection history belongs to the relationship")
        return relationship
    end
    characters[id] = zoi
    return records
end

local function line(kind)
    return function(context, command)
        assert(command.Command == kind and command.BaseObject == "Self")
        assert(context.reason == "Howling" and command.F1 == 0)
        speech[#speech + 1] = {kind, context.speaker, context.partner, command.S1}
    end
end

Profiles.findAdult = function(id) return characters[id] end
inzoi = {
    FB1EntityId = function() return {} end,
    FB1Execute = function() return {} end,
    FB2ScriptContext = function(a, b, reason) return {speaker = a.Value, partner = b.Value, reason = reason} end,
    EB1ScriptReason = {Howling = "Howling"},
    EB1BaseObject = {Self = "Self"},
    EB1ExecuteType = {AddSpeechBubble = "AddSpeechBubble", RemoveSpeechBubble = "RemoveSpeechBubble"},
    FB2Script_SpeechBubble = {Execute_AddSpeechBubble = line("AddSpeechBubble"),
        Execute_RemoveSpeechBubble = line("RemoveSpeechBubble")},
    EB2ComponentType = {Relationship = "Relationship"},
}

local aRecords = character("101")
local bRecords = character("202")
local outsider = character("303")
assert(NativeStory.speak("101", "202", "ask_conceive"))
assert(speech[1][2] == 101 and speech[1][3] == 202 and speech[1][4] == "SceneZOIPregnancy_AskConceive")
assert(NativeStory.speak("202", "101", "no"))
assert(speech[2][2] == 202 and speech[2][4] == "SceneZOIPregnancy_No")
assert(not NativeStory.speak("101", "202", "unregistered") and #speech == 2)

assert(NativeStory.remember("101", "202", "agreed"))
assert(NativeStory.remember("202", "101", "agreed"))
assert(aRecords[1][1] == 202 and bRecords[1][1] == 101)
assert(aRecords[1][2] == "SceneZOIPregnancy_ProtectionAgreed" and bRecords[1][2] == aRecords[1][2])
assert(NativeStory.remember("202", "101", "regret"))
assert(#aRecords == 1 and bRecords[2][2] == "SceneZOIPregnancy_ProtectionRegret")
assert(NativeStory.remember("101", "202", "conceive_agreement"))
assert(aRecords[2][2] == "SceneZOIPregnancy_ProtectionConceiveAgreement")
assert(NativeStory.remember("101", "202", "conceive_agreement_asker"))
assert(NativeStory.remember("202", "101", "conceive_agreement_responder"))
assert(aRecords[3][2] == "SceneZOIPregnancy_ProtectionConceiveAgreementAsker")
assert(bRecords[3][2] == "SceneZOIPregnancy_ProtectionConceiveAgreementResponder")
assert(not NativeStory.remember("303", "303", "agreed") and not next(outsider))
assert(not NativeStory.remember("101", "202", "discovered"), "Discovery is the game's own moment to record")

assert(NativeStory.speak("101", "202", "ask_conceive_candid"))
assert(speech[3][4] == "SceneZOIPregnancy_AskConceiveCandid")

characters["202"] = nil
assert(NativeStory.clearSpeech("101", "202", "ask_conceive_candid"))
assert(speech[4][1] == "RemoveSpeechBubble" and speech[4][4] == speech[3][4])
assert(not NativeStory.speak("101", "202", "yes") and #speech == 4)
