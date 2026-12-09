-- SPDX-License-Identifier: GPL-3.0-only
local ManualProtection = require("SceneZOIPregnancy.ManualProtection")

local MALE, FEMALE = "101", "202"
local choices, reinstated = {}, {}
local manual = ManualProtection.new({
    adults = function(a,b) return a == MALE and b == FEMALE end,
    profile = function(id) return {available=true, closeness=id == MALE and 2 or 0,
        traits=id == FEMALE and {["Risk-averse"]=true} or {}} end,
    removed = function(context,result) choices[#choices + 1] = result end,
    restored = function(context,chooser) reinstated[#reinstated + 1] = chooser end,
})
local row = {on=false, auto=false, policy_revision=1}
local event = {name="appearance_changed", session_id="session", node_id="scene", phase="playing",
    node_kind="loop", content_rating="EXPLICIT", focused=true,
    start_origin={source="manual_picker",operation="start",background=false,planned=false,initiator_id=MALE},
    participants={{id=MALE,role="male"},{id=FEMALE,role="female"}},
    actions={{type="vaginal_sex",actor="male",target="female"}},
    participant_policies={["barrier_protection.external"]={visible=true,participants={[MALE]=row}}},
}
manual:onEvent(event, "host")
assert(#choices == 0, "Policy state by itself does not identify a player choice")
row.player_change = {participant_id=FEMALE, mode="off", toggle="auto", previous_on=true}
manual:onEvent(event, "host")
assert(#choices == 0, "AUTO is a policy preference, not an explicit decision to remove it")
row.policy_revision, row.player_change.toggle = 2, "enabled"
manual:onEvent(event, "host")
manual:onEvent(event, "host")
assert(#choices == 1 and choices[1].asker_id == FEMALE and choices[1].responder_id == MALE)
assert(choices[1].decision_origin == "player" and choices[1].asker_motive == nil)
row.policy_revision, row.on = 3, true
row.player_change.mode, row.player_change.previous_on = "on", false
manual:onEvent(event, "host")
assert(#reinstated == 1 and reinstated[1] == FEMALE and #choices == 1)
row.policy_revision, row.on = 4, false
row.player_change = {participant_id=MALE, mode="off", toggle="enabled", previous_on=true}
manual:onEvent(event, "host")
assert(#choices == 2 and choices[2].responder_id == FEMALE and choices[2].status ~= choices[1].status)

event.participants[3] = {id="303",role="guest"}
event.actions[2] = {type="anal_sex",actor="guest",target="female"}
row.policy_revision = 5
row.player_change.participant_id = "303"
manual:onEvent(event, "host")
assert(#choices == 2, "Clicking as a bystander cannot invent dialogue for the bystander")
row.player_change.participant_id = FEMALE
manual:onEvent(event, "host")
assert(#choices == 2, "A bystander's previous click cannot become an answer on a later snapshot")
row.policy_revision = 6
manual:onEvent(event, "host")
assert(#choices == 3 and choices[3].responder_id == MALE)
row.policy_revision = 7
event.actions[2] = {type="vaginal_sex",actor="male",target="guest"}
manual:onEvent(event, "host")
assert(#choices == 3, "Do not assign one wearer's choice to two possible partners")
