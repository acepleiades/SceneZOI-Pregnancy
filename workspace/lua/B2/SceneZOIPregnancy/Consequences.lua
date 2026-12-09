-- SPDX-License-Identifier: GPL-3.0-only
local Consequences = {}

Consequences.RECONSIDER_MINUTES = 10
local REGRET_THRESHOLD = 4
local ROMANCE_CHANGE = 2

local function flag(value)
    return value == true and 1 or 0
end

local function hasTrait(profile, trait)
    return type(profile.traits) == "table" and profile.traits[trait] == true
end

local function profileAvailable(profile)
    return type(profile) == "table" and profile.available == true
end

local function participantId(value)
    return type(value) == "string" and value:match("^[1-9][0-9]*$") ~= nil
end

-- A dose is a private decision. Read the taker's own ambition and outlook;
-- one dose can cover encounters with more than one partner.
function Consequences.doseReaction(profile)
    if not profileAvailable(profile) then return end
    local cautious = hasTrait(profile, "Risk-averse") or hasTrait(profile, "Perfectionist")
    if profile.parenting then
        if cautious or profile.worried then return "DoseMixed" end
        return "DoseRegret"
    end
    if cautious or profile.worried then return "DoseRelief" end
    if hasTrait(profile, "Romantic") or hasTrait(profile, "Adventurer") then return "DoseReflect" end
end

local function exchangeReady(result, facts)
    return type(result) == "table" and participantId(result.asker_id) and participantId(result.responder_id)
        and result.asker_id ~= result.responder_id and type(facts) == "table" and facts.cleanup_succeeded == true
end

function Consequences.regret(result, facts)
    if not exchangeReady(result, facts) or result.status ~= "yes" or result.hesitant ~= true
        or facts.removal_committed ~= true then
        return nil
    end
    local elapsed = facts.minutes_since_cleanup
    if type(elapsed) ~= "number" or not (elapsed >= Consequences.RECONSIDER_MINUTES and elapsed < math.huge) then
        return nil
    end
    local before, now = facts.responder_at_decision, facts.responder_now
    if not profileAvailable(before) or not profileAvailable(now) then return nil end

    local late = facts.beat == "late"
    local heatFell = (before.own_high == true or late) and now.own_high == false
    -- Only the responding Zoi has a recorded hesitant answer in this conversation.
    local score = 2 + flag(hasTrait(before, "Risk-averse")) + flag(hasTrait(before, "Perfectionist"))
        + 2 * flag(now.worried) + flag(heatFell) + flag(late) - flag(now.positive)
    if score >= REGRET_THRESHOLD then
        return {participant_id = result.responder_id, reaction = "second_thoughts", score = score}
    end
end

local function refusalStung(result, facts)
    local asker = facts.asker_at_decision
    if result.status ~= "no" or facts.refusal_shared ~= true or result.asker_motive ~= "closeness"
        or not profileAvailable(asker) then
        return false
    end
    local romantic, needy = hasTrait(asker, "Romantic"), hasTrait(asker, "Needy")
    if not romantic and not needy then return false end
    local closeness = asker.closeness
    if closeness ~= 1 and closeness ~= 2 then closeness = 0 end
    local motive = 1 + 2 * flag(romantic) + flag(needy) + closeness + flag(asker.touched)
    return motive >= 5
end

local function acceptedReassurance(facts)
    local exchange = facts.reassurance
    return type(exchange) == "table" and exchange.concern_expressed == true and exchange.offered == true
        and exchange.accepted == true
end

function Consequences.relationship(result, facts)
    if not exchangeReady(result, facts) then return nil end
    if result.status ~= "yes" and result.status ~= "no" and result.status ~= "hesitate" then return nil end

    local delta, reason
    if acceptedReassurance(facts) then
        delta, reason = ROMANCE_CHANGE, "reassured"
    elseif refusalStung(result, facts) then
        delta, reason = -ROMANCE_CHANGE, "refusal_stung"
    else
        return nil
    end
    return {actor_id = result.asker_id, target_id = result.responder_id, stat = "Romance", delta = delta, reason = reason}
end

return Consequences
