-- SPDX-License-Identifier: GPL-3.0-only
local Consequences = require("SceneZOIPregnancy.Consequences")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")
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

    function self:exchanged(context, result, asker, responder)
        if not SceneTrust.playerOrigin(context.origin) and context.origin ~= "hzoi_npc" then return end
        exchanges[context.session_id] = {
            context = context, result = result,
            facts = {asker_at_decision = asker, responder_at_decision = responder, beat = context.beat,
                refusal_shared = result.status == "no"},
        }
    end

    function self:confirmed(context, result)
        local entry = exchanges[context.session_id]
        if entry and entry.result == result and entry.context.instance_id == context.instance_id then
            entry.facts.removal_committed = true
        end
    end

    function self:restorationReply(context, chooser)
        local entry = exchanges[context.session_id]
        if not entry or entry.context.instance_id ~= context.instance_id or entry.context.node_id ~= context.node_id then return end
        local result, responder = entry.result, entry.facts.responder_at_decision
        if result.decision_origin ~= "player" or result.asker_id ~= chooser
            or (result.status ~= "no" and result.status ~= "hesitate")
            or not responder or (responder.closeness ~= 1 and responder.closeness ~= 2) then return end
        return result.responder_id, function(completed)
            if completed and exchanges[context.session_id] == entry then
                entry.facts.reassurance = {concern_expressed = true, offered = true, accepted = true}
            end
        end
    end

    function self:finish(event, instance)
        local entry = exchanges[event.session_id]
        if not entry or entry.context.instance_id ~= instance then return end
        exchanges[event.session_id] = nil
        local result = event.result_facts
        if event.phase ~= "ended" or SceneTrust.origin(event) ~= entry.context.origin or not result
            or result.cleanup_complete ~= true or result.cleanup_code ~= "ok" or result.stop_reason ~= "ok"
            or not result.stop_origin or result.stop_origin.source ~= "framework" then return end
        entry.facts.cleanup_succeeded = true
        local effect = Consequences.relationship(entry.result, entry.facts)
        if effect then apply("protection_relationship", options.relationship, entry, effect) end
        if options.remember then
            local decision = entry.result
            local key
            if decision.status == "yes" and entry.facts.removal_committed then
                key = decision.asker_motive == "conceive_now" and "conceive_agreement" or "agreed"
            elseif decision.status == "no" then
                key = "refused"
            end
            if key then
                options.remember(decision.asker_id, decision.responder_id, key)
                options.remember(decision.responder_id, decision.asker_id, key)
            end
        end
        if entry.facts.removal_committed and entry.result.hesitant then
            entry.finishedAt = options.minutes()
            if entry.finishedAt then delayed[#delayed + 1] = entry end
        end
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
