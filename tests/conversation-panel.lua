-- SPDX-License-Identifier: GPL-3.0-only
local Panel = require("SceneZOIPregnancy.ConversationPanel")

local HOST, ACTOR, TARGET = "host.1", "101", "202"
local calls, outcomes = {}, {}
local panel = Panel.new({
    controlled = function() return TARGET end,
    adults = function(actor, target) return actor == ACTOR and target == TARGET end,
    profile = function(who)
        if who == ACTOR then return {available = true, traits = {["Risk-averse"] = true}, intent = "avoiding"} end
        return {available = true, traits = {Adventurer = true}, closeness = 2}
    end,
    report = function(_, data) outcomes[#outcomes + 1] = data end,
    request = function(operation, arguments, callback)
        calls[#calls + 1] = {operation = operation, arguments = arguments}
        if callback then callback({ok = true}) end
        return true
    end,
})

local snapshot = {
    name = "node_entered", phase = "playing", focused = true, node_kind = "loop",
    content_rating = "EXPLICIT", node_id = "example.coital", revision = 1, session_id = "scene.1",
    start_origin = {source = "addon", operation = "start_autonomous_scene", initiator_id = TARGET,
        background = true, planned = true},
    addon_id = "example.launcher",
    participants = {{id = ACTOR, role = "giver"}, {id = TARGET, role = "receiver"}},
    actions = {{type = "vaginal_sex", actor = "giver", target = "receiver", performer = "receiver"}},
    participant_policies = {["barrier_protection.external"] = {
        participants = {[ACTOR] = {on = true, auto = true}},
    }},
}

panel:onEvent(snapshot, HOST)
assert(#calls == 0, "a launcher-owned session must not inherit the manual prompt")
snapshot.addon_id = nil
snapshot.start_origin = {source = "manual_picker", operation = "start", initiator_id = TARGET, background = false, planned = false}
panel:onEvent(snapshot, HOST)
assert(calls[1].operation == "register_integration" and calls[2].operation == "set_panel_action")
assert(calls[2].arguments.label == "Ask to remove protection" and calls[2].arguments.enabled == true)

snapshot.name = "panel_action_clicked"
snapshot.panel_action = {action_id = "protection.conversation"}
panel:onEvent(snapshot, HOST)
assert(#outcomes == 1 and outcomes[1].asker_id == TARGET and outcomes[1].responder_id == ACTOR and outcomes[1].status == "no")
assert(calls[#calls].arguments.label == "They want to keep protection on." and calls[#calls].arguments.enabled == false)
panel:onEvent(snapshot, HOST)
assert(#outcomes == 1, "a repeated click must not reopen a firm refusal")

snapshot.name = "appearance_changed"
snapshot.participant_policies["barrier_protection.external"].participants[ACTOR].on = false
panel:onEvent(snapshot, HOST)
assert(calls[#calls].operation == "clear_panel_action")
local total = #calls
snapshot.participant_policies["barrier_protection.external"].participants[ACTOR].on = true
panel:onEvent(snapshot, HOST)
assert(#calls == total, "manual policy changes cannot resurrect an earlier request")
for _, call in ipairs(calls) do
    assert(call.operation ~= "set_participant_policy", "the panel must leave control with the barrier owner")
end

print("Pregnancy conversation panel tests passed")
