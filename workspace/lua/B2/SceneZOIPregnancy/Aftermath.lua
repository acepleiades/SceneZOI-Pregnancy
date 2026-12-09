-- SPDX-License-Identifier: GPL-3.0-only
local Consequences = require("SceneZOIPregnancy.Consequences")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")
local StoryDialogue = require("SceneZOIPregnancy.StoryDialogue")
local Pairs = require("SceneZOIPregnancy.ContactPairs")
local Aftermath = {}

function Aftermath.new(options)
    local exchanges, delayed = {}, {}
    local self = {}

    local function apply(kind, operation, entry, effect, ...)
        local ok, native = pcall(operation, effect, ...)
        options.report(kind, {
            session_id = entry.context.session_id, encounter_origin = entry.context.origin,
            effect = effect, native = ok and native or {status = "native_error", error = tostring(native)},
        })
    end

    function self:exchanged(context, result, asker, responder, story)
        if not SceneTrust.playerOrigin(context.origin) and context.origin ~= "hzoi_npc" then return end
        local session = exchanges[context.session_id] or {}
        exchanges[context.session_id] = session
        session[Pairs.key(context.actor_id, context.target_id)] = {
            context = context, result = result, story = story,
            facts = {asker_at_decision = asker, responder_at_decision = responder, beat = context.beat,
                refusal_shared = result.status == "no"},
        }
    end

    function self:confirmed(context, result)
        local session = exchanges[context.session_id]
        local entry = session and session[Pairs.key(context.actor_id, context.target_id)]
        if entry and entry.result == result and entry.context.instance_id == context.instance_id then
            entry.facts.removal_committed = true
        end
    end

    function self:restorationReply(context, chooser)
        local session = exchanges[context.session_id]
        local key = Pairs.key(context.actor_id, context.target_id)
        local entry = session and session[key]
        if not entry or entry.context.instance_id ~= context.instance_id or entry.context.node_id ~= context.node_id then return end
        local result, responder = entry.result, entry.facts.responder_at_decision
        if result.decision_origin ~= "player" or result.asker_id ~= chooser
            or (result.status ~= "no" and result.status ~= "hesitate")
            or not responder or (responder.closeness ~= 1 and responder.closeness ~= 2) then return end
        return result.responder_id, function(completed)
            if completed and exchanges[context.session_id] == session and session[key] == entry then
                entry.facts.reassurance = {concern_expressed = true, offered = true, accepted = true}
            end
        end
    end

    local function settle(entry, event, instance)
        if entry.context.instance_id ~= instance then return end
        local result = event.result_facts
        local walkedOut = SceneTrust.protectionWalkout(event, options.addonId)
        local ordinaryExit = result and result.stop_reason == "ok" and result.cleanup_code == "ok"
            and result.stop_origin and result.stop_origin.source == "framework"
        if event.phase ~= "ended" or SceneTrust.origin(event) ~= entry.context.origin or not result
            or result.cleanup_complete ~= true
            or not (ordinaryExit or walkedOut and (result.cleanup_code == "ok" or result.cleanup_code == "addon_requested")) then return end
        walkedOut = walkedOut and entry.story and entry.story.endEncounter ~= nil
        entry.facts.cleanup_succeeded = true
        local effect = Consequences.relationship(entry.result, entry.facts)
        if effect then apply("protection_relationship", options.relationship, entry, effect) end
        if options.remember then
            local decision = entry.result
            if decision.status == "no" or entry.facts.removal_committed then
                local first = StoryDialogue.memory(decision, "asker", entry.story, walkedOut)
                local second = StoryDialogue.memory(decision, "responder", entry.story, walkedOut)
                if first then options.remember(decision.asker_id, decision.responder_id, first) end
                if second then options.remember(decision.responder_id, decision.asker_id, second) end
            end
        end
        if entry.facts.removal_committed and entry.result.hesitant then
            entry.finishedAt = options.minutes()
            if entry.finishedAt then delayed[#delayed + 1] = entry end
        end
    end

    function self:finish(event, instance)
        local session = exchanges[event.session_id]
        if not session then return end
        for key, entry in pairs(session) do
            if entry.context.instance_id == instance then
                settle(entry, event, instance)
                session[key] = nil
            end
        end
        if not next(session) then exchanges[event.session_id] = nil end
    end

    function self:tick()
        if #delayed == 0 then return end
        local now = options.minutes()
        if not now then return end
        for index = #delayed, 1, -1 do
            local entry = delayed[index]
            local elapsed = now - entry.finishedAt
            if elapsed >= Consequences.RECONSIDER_MINUTES or elapsed < 0 then
                table.remove(delayed, index)
                if elapsed >= Consequences.RECONSIDER_MINUTES then
                    local result, facts = entry.result, entry.facts
                    facts.minutes_since_cleanup = elapsed
                    facts.responder_now = options.profile(result.responder_id, result.asker_id)
                    local effect = Consequences.regret(result, facts)
                    if effect then
                        apply("protection_regret", options.mood, entry, effect, result.asker_id)
                        if options.remember then options.remember(effect.participant_id, result.asker_id, "regret") end
                    end
                end
            end
        end
    end

    function self:reset()
        exchanges, delayed = {}, {}
    end

    return self
end

return Aftermath
