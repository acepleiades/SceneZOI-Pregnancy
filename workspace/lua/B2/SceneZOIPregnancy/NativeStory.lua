-- SPDX-License-Identifier: GPL-3.0-only
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local NativeStory = {}

local BUBBLES = {
    ask_conceive = "AskConceive",
    ask_conceive_direct = "AskConceiveDirect",
    ask_conceive_candid = "AskConceiveCandid",
    ask_remove = "AskRemove",
    ask_sensation = "AskSensation",
    ask_sensation_direct = "AskSensationDirect",
    ask_thrill = "AskThrill",
    ask_thrill_direct = "AskThrillDirect",
    ask_closeness = "AskCloseness",
    ask_closeness_direct = "AskClosenessDirect",
    ask_closeness_candid = "AskClosenessCandid",
    ask_swept_up = "AskSweptUp",
    ask_swept_up_direct = "AskSweptUpDirect",
    manual_remove = "ManualRemove",
    manual_restore = "ManualRestore",
    yes = "Yes",
    yes_player = "YesPlayer",
    yes_conceive = "YesConceive",
    yes_reluctant = "YesReluctant",
    yes_anxious = "YesAnxious",
    yes_love = "YesLove",
    yes_eager = "YesEager",
    yes_warm = "YesWarm",
    hesitate = "Hesitate",
    hesitate_manual = "HesitateManual",
    hesitate_tired = "HesitateTired",
    hesitate_worried = "HesitateWorried",
    no = "No",
    no_manual = "NoManual",
    no_manual_walkout = "NoManualWalkout",
    no_risk = "NoRisk",
    refusal_accept = "RefusalAccept",
    refusal_reassure = "RefusalReassure",
    refusal_walkout = "RefusalWalkout",
    reassure = "Reassure",
}
local RELATIONSHIP_RECORDS = {
    agreed = "Agreed",
    conceive_agreement = "ConceiveAgreement",
    refused = "Refused",
    regret = "Regret",
    conceive_agreement_asker = "ConceiveAgreementAsker",
    conceive_agreement_responder = "ConceiveAgreementResponder",
    sensation_agreement_asker = "SensationAgreementAsker",
    sensation_agreement_responder = "SensationAgreementResponder",
    thrill_agreement_asker = "ThrillAgreementAsker",
    thrill_agreement_responder = "ThrillAgreementResponder",
    closeness_agreement_asker = "ClosenessAgreementAsker",
    closeness_agreement_responder = "ClosenessAgreementResponder",
    swept_up_agreement_asker = "SweptUpAgreementAsker",
    swept_up_agreement_responder = "SweptUpAgreementResponder",
    mutual_conception = "MutualConception",
    neutral_agreement_asker = "NeutralAgreementAsker",
    neutral_agreement_responder = "NeutralAgreementResponder",
    manual_agreement_asker = "ManualAgreementAsker",
    manual_agreement_responder = "ManualAgreementResponder",
    manual_hesitation_asker = "ManualHesitationAsker",
    manual_hesitation_responder = "ManualHesitationResponder",
    manual_refusal_asker = "ManualRefusalAsker",
    manual_refusal_responder = "ManualRefusalResponder",
    protected_refusal = "ProtectedRefusal",
    walkout_self = "WalkoutSelf",
    walkout_partner = "WalkoutPartner",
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
