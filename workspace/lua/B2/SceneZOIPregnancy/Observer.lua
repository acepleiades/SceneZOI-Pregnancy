-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")
local SceneTrust = require("SceneZOIPregnancy.SceneTrust")

local BARRIER_POLICY = "barrier_protection.external"

local function validId(value)
    return type(value) == "string" and value:match("^[1-9]%d*$") ~= nil
end

local function validCompletion(value)
    return type(value) == "number" and value >= 1 and math.tointeger(value) ~= nil
end

local function protection(event, actor)
    local policies = event.participant_policies
    local policy = type(policies) == "table" and policies[BARRIER_POLICY]
    local participants = type(policy) == "table" and policy.participants
    local row = type(participants) == "table" and participants[actor]
    if type(row) ~= "table" then return "unknown_protection" end
    local visualStatus = type(row.visual_status) == "string" and row.visual_status or nil
    if row.on == true then return "protected", visualStatus end
    if row.on == false then
        if row.scope and row.auto == false then return "autonomous_unprotected", visualStatus end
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

function Observer.new(report, conceptionAuthority)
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
        local status, visualStatus
        if ambiguous then
            status = "ambiguous_finish"
        elseif task.completion_event ~= "orgasm" then
            status = "unreviewed_finish"
        else
            status, visualStatus = protection(event, actor)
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
        }, event, automated)
    end

    return observer
end

return Observer
