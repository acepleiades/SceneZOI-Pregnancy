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

for _, commit in ipairs({"ours", "barrier", "navigated", "rejected"}) do
    local mutation, respond, committed, label
    local widgets = {}
    local ui = Panel.new({
        addonId = "scenezoi.pregnancy",
        canDelegate = function() return true end,
        controlled = function() return TARGET end,
        adults = function() return true end,
        profile = function()
            return {available = true, traits = {Romantic = true}, closeness = 2, own_high = true}
        end,
        report = function(kind, data)
            if kind == "protection_change" and data.status == "committed" then committed = data end
        end,
        request = function(operation, args, callback)
            if operation == "set_participant_policy" then
                assert(not mutation, "the same agreement must not be sent twice")
                mutation, respond = args, callback
                return "set_participant_policy.9"
            end
            if operation == "clear_panel_action" then widgets[args.action_id] = nil end
            if operation == "set_panel_action" then widgets[args.action_id], label = args.enabled, args.label end
            if callback then callback({ok = true}) end
            return operation .. ".1"
        end,
    })
    local policy = snapshot.participant_policies["barrier_protection.external"]
    local live = {on = true, auto = true, policy_revision = 1}
    policy.delegates, policy.participants[ACTOR] = {"scenezoi.pregnancy"}, live
    snapshot.revision, snapshot.phase, snapshot.name = 1, "playing", "node_entered"
    ui:onEvent(snapshot, HOST)
    assert(widgets["protection.conversation"])
    snapshot.name = "panel_action_clicked"
    snapshot.panel_action.action_id = "protection.conversation"
    ui:onEvent(snapshot, HOST)
    assert(widgets["protection.conversation"] == nil and widgets["protection.confirm"] and not mutation)
    ui:onEvent(snapshot, HOST)
    assert(not mutation, "a queued second Ask click cannot confirm removal")

    snapshot.panel_action.action_id = "protection.confirm"
    ui:onEvent(snapshot, HOST)
    ui:onEvent(snapshot, HOST)
    assert(mutation.mode == "off" and mutation.policy_id == "barrier_protection.external"
        and mutation.participant_id == ACTOR and mutation.expected_revision == 1
        and mutation.expected_policy_revision == 1 and mutation.expected_on and mutation.expected_auto)
    assert(widgets["protection.confirm"] == false and label == "Removing protection…")
    respond({ok = commit ~= "rejected", result = {accepted = true, phase = "pending"},
        code = "participant_policy_conflict", request_id = "set_participant_policy.9"})
    assert(not committed, "an accepted request is not a committed change")
    if commit == "rejected" then
        assert(label == "They agreed. Use the barrier toggle if you choose.")
    else
        snapshot.name, snapshot.revision, snapshot.phase = "appearance_changing", 2, "preparing"
        if commit == "navigated" then snapshot.name = "node_leaving" end
        ui:onEvent(snapshot, HOST)
        live.on, live.auto, live.policy_revision = false, false, 2
        live.change = {addon_id = "scenezoi.pregnancy", request_id = "set_participant_policy.9"}
        if commit == "barrier" then live.change = nil end
        snapshot.name, snapshot.phase = "appearance_changed", "playing"
        ui:onEvent(snapshot, HOST)
        if commit == "ours" then
            assert(committed and committed.decision_origin == "player" and committed.encounter_origin == "manual_picker")
            assert(committed.wearer_id == ACTOR and committed.decision_maker_id == TARGET)
            assert(label == "Protection removed" and widgets["protection.confirm"] == false)
        else
            assert(not committed and widgets["protection.confirm"] == nil)
        end
    end
end

print("Pregnancy conversation panel tests passed")
