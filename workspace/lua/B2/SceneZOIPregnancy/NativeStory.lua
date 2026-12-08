-- SPDX-License-Identifier: GPL-3.0-only
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local NativeStory = {}

local BUBBLES = {
    ask_conceive = "AskConceive",
    ask_remove = "AskRemove",
    ask_sensation = "AskSensation",
    ask_thrill = "AskThrill",
    ask_closeness = "AskCloseness",
    ask_swept_up = "AskSweptUp",
    manual_remove = "ManualRemove",
    manual_restore = "ManualRestore",
    yes = "Yes",
    hesitate = "Hesitate",
    no = "No",
    reassure = "Reassure",
}
local RELATIONSHIP_RECORDS = {
    agreed = "Agreed",
    conceive_agreement = "ConceiveAgreement",
    refused = "Refused",
    regret = "Regret",
}

local function entityId(value)
    if type(value) ~= "string" or not value:match("^[1-9]%d*$") then return end
    local number = math.tointeger(tonumber(value))
    if not number or number <= 0 then return end
    local id = inzoi.FB1EntityId()
    id.Value = number
    return id
end

local function speech(kind, speaker, partner, suffix)
    local context = inzoi.FB2ScriptContext(speaker, partner, inzoi.EB1ScriptReason.Howling)
    local command = inzoi.FB1Execute()
    command.BaseObject = inzoi.EB1BaseObject.Self
    command.Command = inzoi.EB1ExecuteType[kind]
    command.S1, command.S2, command.F1, command.Prob = "SceneZOIPregnancy_" .. suffix, "None", 0, 1
    local execute = inzoi.FB2Script_SpeechBubble["Execute_" .. kind]
    execute(context, command)
end

function NativeStory.speak(speakerId, otherId, key)
    local suffix = BUBBLES[key]
    if not suffix or speakerId == otherId then return false end
    local ok, shown = pcall(function()
        local speaker, partner = Profiles.findAdult(speakerId), Profiles.findAdult(otherId)
        if not speaker or not partner then return false end
        speech("AddSpeechBubble", speaker:GetEntityId(), partner:GetEntityId(), suffix)
        return true
    end)
    return ok and shown == true
end

function NativeStory.clearSpeech(speakerId, otherId, key)
    local suffix = BUBBLES[key]
    if not suffix then return false end
    -- Cleanup can run after the participants unload. Address only our own bubble.
    local ok, cleared = pcall(function()
        local speaker = entityId(speakerId)
        if not speaker then return false end
        speech("RemoveSpeechBubble", speaker, entityId(otherId) or speaker, suffix)
        return true
    end)
    return ok and cleared == true
end

function NativeStory.remember(ownerId, otherId, key)
    local record = RELATIONSHIP_RECORDS[key]
    if not record or ownerId == otherId then return false end
    local ok, added = pcall(function()
        local owner, partner = Profiles.findAdult(ownerId), entityId(otherId)
        if not owner or not partner then return false end
        local relationship = owner:GetComponent(inzoi.EB2ComponentType.Relationship)
        return relationship and relationship:TryAddRelationshipRecordData(partner,
            "SceneZOIPregnancy_Protection" .. record) == true
    end)
    return ok and added == true
end

return NativeStory
