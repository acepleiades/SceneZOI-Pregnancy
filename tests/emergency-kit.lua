-- SPDX-License-Identifier: GPL-3.0-only
local BAG = "SceneZOIPregnancy_TakeEmergencyContraception"
local AVAILABLE = "SceneZOIPregnancy_EmergencyContraceptionAvailable"
local now, controller, installed = 100, 101, true
local marker, persons, listeners, completed, results = {}, {}, {}, {}, {}
local kits = {[801] = "MedicalKit01", [802] = "MedicalKit02", [803] = "NotAKit"}
local canTreat = {["101"] = true, ["102"] = false}
local current, queued

os.time = function() return now end
local function person(id)
    local who = {pregnancy = "None"}
    persons[tostring(id)] = who
    local buffs = {}
    function buffs:HasBuff(buff) assert(buff == AVAILABLE); return marker[id] == true end
    function buffs:AddBuffImmediately(buff, detail, context)
        assert(buff == AVAILABLE and detail.Initiator.Value == id and context == "None")
        marker[id] = true
    end
    function buffs:RemoveBuff(buff, canceled)
        assert(buff == AVAILABLE and canceled == true)
        marker[id] = nil
    end
    local ix = {}
    function ix:GetCurrentInteractionQueueId() return current and current.interaction_queue_id end
    function ix:GetCurrentInteractionBagId() return current and current.interaction_bag_id end
    function ix:GetCurrentInteractionPickedEntityId() return current and current.target_entity_id end
    function ix:GetCurrentInteractionPlayReason() return current and current.reason end
    setmetatable(ix, {__index = function(_, key)
        if key == "InteractionQueue" then return queued end
    end})
    function who:GetEntityId() return {Value = id} end
    function who:GetComponent(kind) return ({Buff = buffs, Interaction = ix})[kind] end
    return who
end
person(101)
person(102)

package.loaded["SceneZOIPregnancy.ConversationProfiles"] = {findAdult = function(id) return persons[id] end}
package.loaded["SceneZOIPregnancy.NativePregnancy"] = {receiverState = function(id)
    return persons[id].pregnancy == "None" and "available" or "already_pregnant"
end}
inzoi = {
    FB2ControllerSystem = {GetPossessEntityId = function() return {Value = controller} end},
    FB1EntityId = function() return {} end,
    FB1BuffDetail = function() return {} end,
    EB1ScriptReason = {Coop = "Coop"},
    EB1GenderType = {Female = "Female"},
    EB1InteractionPlayReason = {User = "User"},
    EB2ComponentType = {Bio = "Bio", Buff = "Buff", Interaction = "Interaction"},
    getB2Manager = function(id)
        assert(id == "FB2EntityManager")
        return {FindGameObject = function(_, id)
            local template = kits[id.Value]
            if template then return {GetObjectTableId = function() return template end} end
        end}
    end,
    event = {
        on = function(name, callback)
            assert(listeners[name] == nil)
            listeners[name] = callback
            return name
        end,
        off = function(name, handle)
            assert(name == handle)
            listeners[name] = nil
        end,
    },
}
local Kit = require("SceneZOIPregnancy.EmergencyKit")
local kit = Kit.new({
    supported = function() return installed end,
    available = function(id) return canTreat[id] and persons[id].pregnancy == "None" end,
    completed = function(id, action)
        completed[#completed + 1] = {actor_id = id, target_id = action.target_id, queue_id = action.queue_id}
        return canTreat[id] and "treated" or "no_open_window"
    end,
    report = function(kind, payload)
        if kind == "kit_action_error" then error(payload.code) end
        if kind == "kit_action_finished" then results[#results + 1] = payload.status end
    end,
})

local function event(queueId, target, actor)
    return {entity_id = actor or 101, target_entity_id = target, interaction_bag_id = BAG, interaction_queue_id = queueId}
end
local function running(id, target, reason)
    current = event(id, target)
    current.reason = reason or "User"
end
local function trigger(kind, info) listeners["interaction." .. kind](info) end
local function tick()
    now = now + 1
    kit:tick()
end

assert(not kit:supported())
tick()
assert(kit:supported() and marker[101], "An eligible controlled Zoi gets the native menu marker")
running(1, 801)
trigger("finished", event(1, 801))
assert(#completed == 0, "Finish without a matching native start")
trigger("started", event(1, 801))
trigger("finished", event(2, 801))
assert(#completed == 0, "Wrong queue")
trigger("finished", event(1, 801))
assert(#completed == 1 and completed[1].target_id == 801 and results[1] == "treated")
trigger("started", event(1, 801))
trigger("finished", event(1, 801))
assert(#completed == 1, "A replayed interaction is not a second dose")

-- Native start can precede promotion, in which case the exact live queue carries User.
current = nil
trigger("started", event(nil, 802))
queued = {{InteractionBagId = BAG, InteractionQueueId = 2, PickedEntityId = {Value = 802}, PlayReason = "User"}}
tick()
queued = nil
trigger("finished", event(nil, 802))
assert(#completed == 2 and completed[2].target_id == 802)

running(3, 802, "Autonomy")
trigger("started", event(3, 802))
trigger("finished", event(3, 802))
assert(#completed == 2 and results[#results] == "invalid_kit_action")
running(4, 803)
trigger("started", event(4, 803))
trigger("finished", event(4, 803))
assert(#completed == 2, "Unregistered objects cannot supply a dose")

running(5, 801)
trigger("started", event(5, 801))
trigger("canceled", event(5, 801))
trigger("started", event(5, 801))
trigger("finished", event(5, 801))
assert(#completed == 2, "Canceled actions stay inactive")
running(6, 801)
trigger("started", event(6, 801))
controller = 102
tick()
assert(not marker[101] and not marker[102], "The kit option follows an eligible controlled Zoi")
controller = 101
tick()
trigger("finished", event(6, 801))
assert(#completed == 2, "An interaction loses authority across a control handoff")

running(7, 801)
trigger("started", event(7, 801))
persons["101"].pregnancy = "PregnancyTest"
trigger("finished", event(7, 801))
assert(#completed == 2 and results[#results] == "already_pregnant", "Hidden native pregnancy blocks even a queued dose")
tick()
assert(not marker[101])

persons["101"].pregnancy = "None"
running(8, 802)
trigger("started", event(8, 802))
canTreat["101"] = false
trigger("finished", event(8, 802))
assert(#completed == 3 and results[#results] == "no_open_window", "The runtime decides the window at finish time")
running(9, 802)
trigger("started", event(9, 802))
kit:reset()
trigger("finished", event(9, 802))
assert(#completed == 3 and not marker[101], "A world reset invalidates the pending interaction")

installed, canTreat["101"] = false, true
tick()
assert(not marker[101] and not kit:supported())
kit:close()
assert(not next(listeners))

print("Pregnancy First Aid Kit tests passed")
