-- SPDX-License-Identifier: GPL-3.0-only
local SpeechBubbles = require("SceneZOIPregnancy.SpeechBubbles")
local StoryDialogue = {}

local OPENERS = {
    conceive_now = {question = "ask_conceive", direct = "ask_conceive_direct", candid = "ask_conceive_candid"},
    sensation = {question = "ask_sensation", direct = "ask_sensation_direct"},
    thrill = {question = "ask_thrill", direct = "ask_thrill_direct"},
    closeness = {question = "ask_closeness", direct = "ask_closeness_direct", candid = "ask_closeness_candid"},
    swept_up = {question = "ask_swept_up", direct = "ask_swept_up_direct"},
}
local RECORD_MOTIVE = {
    conceive_now = "conceive", sensation = "sensation", thrill = "thrill",
    closeness = "closeness", swept_up = "swept_up",
}
local function has(profile, trait)
    return profile.traits and profile.traits[trait] == true
end

local function direct(profile)
    return has(profile, "Arrogant") or has(profile, "Cooperator")
end

local function considerate(profile)
    return has(profile, "Peacemaker") or has(profile, "Helper")
end

local function line(speaker, key, language)
    local bubble = SpeechBubbles[key]
    return {speaker_id = speaker, line = key, seconds = bubble.localized and bubble.localized[language] or bubble.seconds}
end

local function opening(result, profile, motive)
    local pool = OPENERS[motive]
    if not pool then return "ask_remove" end
    if pool.candid and (result.attempt and result.attempt > 1
        or profile.worried or has(profile, "Romantic") or profile.touched) then return pool.candid end
    if direct(profile) or (has(profile, "Adventurer") and profile.own_high) then return pool.direct end
    return pool.question
end

local function answer(result, responder, manual, mutual, conceptionCapable)
    if result.status == "yes" then
        if mutual then return "yes_conceive" end
        if responder.worried then return "yes_anxious" end
        if result.hesitant then return "yes_reluctant" end
        if has(responder, "Romantic") and responder.closeness == 2 then return "yes_love" end
        if responder.positive and (direct(responder) or has(responder, "Adventurer")) then return "yes_eager" end
        if considerate(responder) or has(responder, "Romantic") then return "yes_warm" end
        if result.player_answer and result.reply_score == nil then return "yes_player" end
        return "yes"
    end
    if result.status == "hesitate" then
        if manual then return "hesitate_manual" end
        if result.reason == "fatigue" then return "hesitate_tired" end
        if responder.worried or has(responder, "Risk-averse") then return "hesitate_worried" end
        return "hesitate"
    end
    if manual then return "no_manual" end
    if conceptionCapable and (result.reason == "avoiding" or result.reason == "risk_averse") then return "no_risk" end
    return "no"
end

function StoryDialogue.prompt(result)
    if result.status ~= "player_reply_required" then return end
    if result.after_oral_removal then
        return "mod_SpeechBubble_SceneZOIPregnancy_" .. SpeechBubbles.ask_after_oral.row
    end
    local pool = OPENERS[result.asker_motive or result.motive]
    local key = pool and pool.question or "ask_remove"
    return "mod_SpeechBubble_SceneZOIPregnancy_" .. SpeechBubbles[key].row
end

local function afterOral(context, result, responder, language)
    local lines = {}
    local story = {lines = lines}
    if not result.player_answer then lines[1] = line(result.asker_id, "ask_after_oral", language) end
    if result.status == "player_reply_required" then return story end
    if result.status ~= "yes" and result.status ~= "no" and result.status ~= "hesitate" then return end

    local reply = result.status == "yes" and "after_oral_continue" or "after_oral_restore"
    lines[#lines + 1] = line(result.responder_id, reply, language)
    if result.status == "no" and responder.angry and context and context.canLeave
        and context.canLeave(result.responder_id) == true then
        story.endEncounter = result.responder_id
        lines[#lines + 1] = line(result.responder_id, "refusal_walkout", language)
    end
    return story
end

function StoryDialogue.exchange(context, result, profiles)
    local askerId, responderId = result.asker_id, result.responder_id
    if type(askerId) ~= "string" or type(responderId) ~= "string" or askerId == responderId then return end
    profiles = profiles or {}
    local asker, responder = profiles[askerId] or {}, profiles[responderId] or {}
    local language = context and context.language
    if result.after_oral_removal then return afterOral(context, result, responder, language) end
    local manual = result.decision_origin == "player" and not result.player_answer
    local motive = not manual and (result.asker_motive or result.motive) or nil
    local story = {motive = OPENERS[motive] and motive or nil, lines = {}}

    if not result.player_answer then
        story.lines[1] = line(askerId, manual and "manual_remove" or opening(result, asker, story.motive), language)
    end
    if result.status == "player_reply_required" then return story end
    if result.status ~= "yes" and result.status ~= "hesitate" and result.status ~= "no" then return end

    local mutual = not manual and result.status == "yes" and not result.hesitant and not responder.worried
        and story.motive == "conceive_now" and result.responder_motive == "conceive_now"
    story.mutualConception = mutual
    local response = #story.lines + 1
    story.lines[response] = line(responderId, answer(result, responder, manual, mutual, context and context.conception_capable), language)
    local canLeave = context and context.canLeave
    if result.status == "no" then
        if manual then
            if responder.angry and canLeave and canLeave(responderId) == true then
                story.endEncounter = responderId
                story.lines[response] = line(responderId, "no_manual_walkout", language)
            end
        elseif result.request_origin == "autonomy" then
            if asker.angry and not considerate(asker) and canLeave and canLeave(askerId) == true then
                story.endEncounter = askerId
                story.lines[response + 1] = line(askerId, "refusal_walkout", language)
            else
                story.lines[response + 1] = line(askerId, considerate(asker) and "refusal_reassure" or "refusal_accept", language)
            end
        end
    end
    return story
end

function StoryDialogue.restoration(chooser, responder, language)
    local lines = {line(chooser, "manual_restore", language)}
    if responder and responder ~= chooser then lines[2] = line(responder, "reassure", language) end
    return lines
end

-- Call after verified cleanup, using the output of the delivered exchange.
-- The caller also requires a committed OFF choice for each accepted proposal.
function StoryDialogue.memory(result, pov, story, walkedOut)
    if pov ~= "asker" and pov ~= "responder" then return end
    if walkedOut and story and story.endEncounter then
        local owner = pov == "asker" and result.asker_id or result.responder_id
        return story.endEncounter == owner and "walkout_self" or "walkout_partner"
    end

    local manual = result.decision_origin == "player" and not result.player_answer
    if result.status == "yes" then
        if manual then return "manual_agreement_" .. pov end
        if story and story.mutualConception then return "mutual_conception" end
        return ((story and RECORD_MOTIVE[story.motive]) or "neutral") .. "_agreement_" .. pov
    end
    if result.status == "no" then
        return manual and "manual_refusal_" .. pov or "protected_refusal"
    end
    if manual and result.status == "hesitate" then
        return "manual_hesitation_" .. pov
    end
end

return StoryDialogue
