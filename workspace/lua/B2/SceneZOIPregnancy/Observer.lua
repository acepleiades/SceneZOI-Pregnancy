-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")
local Pairs = require("SceneZOIPregnancy.ContactPairs")

local BARRIER_POLICY = "barrier_protection.external"

local function validId(value)
    return type(value) == "string" and value:match("^[1-9]%d*$") ~= nil
end

local function validCompletion(value)
    return type(value) == "number" and value >= 1 and math.tointeger(value) ~= nil
end

local function protection(event, actor, target)
    local policies = event.participant_policies
    local policy = type(policies) == "table" and policies[BARRIER_POLICY]
    local participants = type(policy) == "table" and policy.participants
    local row = type(participants) == "table" and participants[actor]
    if type(row) ~= "table" then return "unknown_protection" end
    local visualStatus = type(row.visual_status) == "string" and row.visual_status or nil
    if Pairs.infertile(row, target) then return "infertile_pair", visualStatus end
    if row.on == true then return "protected", visualStatus end
    if row.on == false then
        if row.active_pair_scopes ~= nil or (row.pair_scopes ~= nil and row.auto ~= true) then
            local pair = type(row.pair_scopes) == "table" and row.pair_scopes[target]
            local active = type(row.active_pair_scopes) == "table" and row.active_pair_scopes[target]
            local receipt = type(pair) == "table" and pair.change
            local click = type(pair) == "table" and pair.player_change
            local scope = type(click) == "table" and click.scope
            if row.auto == false and active == true and type(pair) == "table" and pair.mode == "off"
                and type(scope) == "table" and scope.other_id == target and scope.action == nil
                and type(click.id) == "number" and click.mode == "off" and click.toggle == "enabled"
                and (click.participant_id == actor or click.participant_id == target) then
                return "player_approved_unprotected", visualStatus
            end
            -- A committed agreement can be dormant for this activity or belong
            -- to another partner. The runtime still has to verify its owner.
            if row.auto == false and active == true and type(receipt) == "table" and pair.mode == "off"
                and type(receipt.addon_id) == "string" and receipt.addon_id ~= ""
                and type(receipt.request_id) == "string" and receipt.request_id ~= "" then
                return "autonomous_unprotected", visualStatus
            end
            return "unknown_protection", visualStatus
        end
        if row.scope and row.auto == false then
            if type(row.scope) == "table" and row.scope.action == "vaginal_sex" and row.scope.other_id == target then
                return "autonomous_unprotected", visualStatus
            end
            return "unknown_protection", visualStatus
        end
        local rule = Pairs.vaginalAuto(row, target)
        if row.auto == true and rule then
            if policy.auto_rules ~= true or rule.on ~= false
                or type(rule.addon_id) ~= "string" or rule.addon_id == ""
                or type(rule.rule_id) ~= "string" or rule.rule_id == "" then
                return "unknown_protection", visualStatus
            end
            return "auto_rule_unprotected", visualStatus, rule
        end
        return "unprotected_candidate", visualStatus
    end
    return "unknown_protection", visualStatus
end

local function finishTarget(actions, actor)
    local target, conflictingAction
    for _, action in ipairs(actions) do
        if action.actor == actor then
            if action.type == "vaginal_sex" then
                local recipient = action.target
                if not validId(recipient) or recipient == actor then
                    conflictingAction = true
                elseif target and target ~= recipient then
                    return nil, true
                else
                    target = recipient
                end
            elseif action.type == "anal_sex" then
                conflictingAction = true
            end
        end
    end
    if target and conflictingAction then return nil, true end
    return target, false
end

local Observer = {}

function Observer.new(report, conceptionAuthority, pendingProtection)
    -- Completion indices increase per participant and task for the entire session.
    -- A completion belongs to its actor and task, even if a replay changes the action list.
    local lastCompletion = {}
    local observer = {}

    function observer:observe(event, instance)
        if type(event) ~= "table" or event.name ~= "task_completed"
            or event.phase ~= "playing" or event.node_kind ~= "loop"
            or type(event.node_id) ~= "string" or type(event.session_id) ~= "string"
            or type(instance) ~= "string" or instance == "" or event.session_id == ""
            or not validId(event.participant_id)
            or type(event.participants) ~= "table" or type(event.actions) ~= "table" then
            return
        end

        local task = event.task
        if type(task) ~= "table" or task.id ~= "excitement" or task.completed ~= true
            or not validCompletion(task.completion_index) then
            return
        end

        local actor, completion = event.participant_id, task.completion_index
        local key = table.concat({instance, event.session_id, actor, task.id}, "\0")
        if completion <= (lastCompletion[key] or 0) then return end
        lastCompletion[key] = completion

        local target, ambiguous = finishTarget(Client.actions(event, actor), actor)
        if not target and not ambiguous then return end
        local status, visualStatus, rule
        if ambiguous then
            status = "ambiguous_finish"
        elseif task.completion_event ~= "orgasm" then
            status = "unreviewed_finish"
        else
            status, visualStatus, rule = protection(event, actor, target)
            if status ~= "protected" and status ~= "infertile_pair" and pendingProtection
                and pendingProtection(event, instance, actor, target) then
                status = "pending_protection_review"
            end
        end
        local automated
        if status == "autonomous_unprotected" and conceptionAuthority then
            local playerApproved
            automated, playerApproved = conceptionAuthority(event, instance, actor, target)
            if playerApproved == true then status = "player_approved_unprotected" end
        end
        report({
            status = status,
            instance_id = instance,
            session_id = event.session_id,
            node_id = event.node_id,
            actor_id = actor,
            target_id = target,
            completion_index = completion,
            origin = SceneTrust.origin(event),
            visual_status = visualStatus,
            auto_rule_id = rule and rule.rule_id,
            auto_rule_owner = rule and rule.addon_id,
        }, event, automated)
    end

    return observer
end

return Observer
