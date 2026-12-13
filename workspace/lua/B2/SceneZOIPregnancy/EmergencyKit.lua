-- SPDX-License-Identifier: GPL-3.0-only
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local Native = require("SceneZOIPregnancy.NativePregnancy")

local EmergencyKit = {}
local BAG = "SceneZOIPregnancy_TakeEmergencyContraception"
local AVAILABLE = "SceneZOIPregnancy_EmergencyContraceptionAvailable"
local KITS = {MedicalKit01 = true, MedicalKit02 = true}
local EVENTS = {"started", "finished", "failed", "canceled"}

local function positiveInteger(value)
    if type(value) == "table" or type(value) == "userdata" then value = value.Value end
    local number = math.tointeger(tonumber(value))
    if number and number > 0 then return number end
end

local function entity(value)
    local id = inzoi.FB1EntityId()
    id.Value = value
    return id
end

local function controlled()
    return positiveInteger(inzoi.FB2ControllerSystem.GetPossessEntityId())
end

local function kitTemplate(target)
    local manager = inzoi.getB2Manager("FB2EntityManager")
    local object = manager and manager:FindGameObject(entity(target))
    local template = object and object:GetObjectTableId()
    if KITS[template] then return template end
end

local function setAvailability(person, available)
    local buffs = person and person:GetComponent(inzoi.EB2ComponentType.Buff)
    if not buffs then return nil end
    if buffs:HasBuff(AVAILABLE) then
        if not available then buffs:RemoveBuff(AVAILABLE, true) end
    elseif available then
        local detail = inzoi.FB1BuffDetail()
        detail.Initiator, detail.Reason = person:GetEntityId(), inzoi.EB1ScriptReason.Coop
        buffs:AddBuffImmediately(AVAILABLE, detail, "None")
    end
    -- Unknown state must not be mistaken for a confirmed removal.
    return buffs:HasBuff(AVAILABLE)
end

local function inspectInteraction(person, action)
    local actions = person and person:GetComponent(inzoi.EB2ComponentType.Interaction)
    if not actions then return end
    local function matches(queue, target)
        return queue ~= nil and target ~= nil and (action.queue_id == nil or action.queue_id == queue)
            and (action.target_id == nil or action.target_id == target)
    end
    local queue = positiveInteger(actions:GetCurrentInteractionQueueId())
    local target = positiveInteger(actions:GetCurrentInteractionPickedEntityId())
    if actions:GetCurrentInteractionBagId() == BAG and matches(queue, target) then
        return queue, target, actions:GetCurrentInteractionPlayReason()
    end
    -- The native started callback can run before promotion to the current action.
    for _, row in ipairs(actions.InteractionQueue or {}) do
        local queued = positiveInteger(row.InteractionQueueId)
        local picked = positiveInteger(row.PickedEntityId)
        if row.InteractionBagId == BAG and matches(queued, picked) then
            return queued, picked, row.PlayReason
        end
    end
end

function EmergencyKit.new(options)
    local kit, subscriptions = {}, {}
    local ready, nextSubscribe, current, lastSync
    local marked = {}
    local active, lastTerminal

    function kit:supported()
        return ready == true and options.supported() == true
    end

    local function log(kind, data)
        if options.report then options.report(kind, data) end
    end

    local function revoke(id)
        local ok, present = pcall(function()
            -- An actor can be temporarily unavailable or no longer eligible.
            local manager = inzoi.getB2Manager("FB2EntityManager")
            local person = manager and manager:FindCharacter(entity(id))
            return setAvailability(person, false)
        end)
        if ok and present == false then marked[id] = nil end
    end

    function kit:reset()
        for id in pairs(marked) do revoke(id) end
        -- Entity IDs may be reused in a different world.
        marked = {}
        current, lastSync, active, lastTerminal = nil, nil, nil, nil
    end

    local function identify(action)
        if action.identified then return end
        local queue, target, reason = inspectInteraction(Profiles.findAdult(action.actor_id), action)
        if not queue or not reason then return end
        local template = kitTemplate(target)
        if not template or lastTerminal == queue then return end
        action.queue_id, action.target_id, action.reason, action.kit = queue, target, reason, template
        action.identified = true
        log("kit_action_started", {actor_id = action.actor_id, target_id = tostring(target), queue_id = queue, kit = template})
    end

    local function onEvent(kind, event)
        if not event or tostring(event.interaction_bag_id) ~= BAG then return end
        local actor = positiveInteger(event.entity_id)
        local target = positiveInteger(event.target_entity_id)
        local queue = positiveInteger(event.interaction_queue_id)
        if not actor or actor ~= controlled() then return end
        local who = tostring(actor)
        if kind == "started" then
            if not kit:supported() or actor == target or (queue and lastTerminal == queue)
                or (target and not kitTemplate(target)) then return end
            if active and active.actor_id == who and (not queue or active.queue_id == queue)
                and (not target or active.target_id == target) then return end
            active = {actor_id = who, target_id = target, queue_id = queue}
            identify(active)
            return
        end
        if not active or active.actor_id ~= who or (queue and active.queue_id and active.queue_id ~= queue)
            or (target and active.target_id and active.target_id ~= target) then return end
        local action = active
        active = nil
        if kind ~= "finished" then
            lastTerminal = action.queue_id or queue or lastTerminal
            return
        end
        identify(action)
        if not action.identified or (queue and action.queue_id ~= queue)
            or (target and action.target_id ~= target) then return end
        lastTerminal = action.queue_id

        local status = "invalid_kit_action"
        if kit:supported() and action.reason == inzoi.EB1InteractionPlayReason.User
            and kitTemplate(action.target_id) == action.kit then
            status = Native.receiverState(who)
            if status == "available" then status = options.completed(who, action) end
        end
        lastSync = nil
        local outcome = type(status) == "table" and status.status or status
        log("kit_action_finished", {actor_id = who, target_id = tostring(action.target_id),
            queue_id = action.queue_id, kit = action.kit, status = outcome})
        if options.notice then options.notice(who, outcome) end
    end

    local function unsubscribe()
        for name, handle in pairs(subscriptions) do
            pcall(inzoi.event.off, name, handle)
        end
        subscriptions, ready = {}, false
    end

    local function subscribe(now)
        if ready or now < (nextSubscribe or 0) then return end
        nextSubscribe = now + 5
        if not inzoi.event or type(inzoi.event.on) ~= "function" or type(inzoi.event.off) ~= "function" then return end
        for _, kind in ipairs(EVENTS) do
            local name = "interaction." .. kind
            local ok, handle = pcall(inzoi.event.on, name, function(info)
                local success, failure = pcall(onEvent, kind, info)
                if not success then log("kit_action_error", {code = tostring(failure)}) end
            end)
            if not ok or not handle or handle == 0 then
                unsubscribe()
                return
            end
            subscriptions[name] = handle
        end
        ready = true
    end

    function kit:tick()
        local now = os.time()
        subscribe(now)
        local id = controlled()
        if id ~= current then
            current, lastSync, active, lastTerminal = id, nil, nil, nil
        end
        if active then identify(active) end
        if now == lastSync then return end
        lastSync = now

        -- Retry old markers on the normal sync cadence, even with no controller.
        -- A reselected actor gets its current availability evaluated below.
        for previous in pairs(marked) do
            if previous ~= id then revoke(previous) end
        end
        if not id then return end
        local who = tostring(id)
        local person = Profiles.findAdult(who)
        if not person then
            revoke(id)
            return
        end
        local available = kit:supported() and options.available(who) == true
        local present = setAvailability(person, available)
        if present ~= nil then marked[id] = present or nil end
    end

    function kit:close()
        self:reset()
        unsubscribe()
        nextSubscribe = nil
    end

    return kit
end

return EmergencyKit
