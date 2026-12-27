-- SPDX-License-Identifier: GPL-3.0-only
local ManualProtection = require("SceneZOIPregnancy.ManualProtection")

local MALE, FEMALE, OTHER = "101", "202", "303"
local choices, reinstated, contexts = {}, {}, {}
local pregnancyKnown
local manual = ManualProtection.new({
    adults = function(a,b) return a == MALE and (b == FEMALE or b == OTHER) end,
    pregnancyKnown = function(id) return id == pregnancyKnown end,
    profile = function(id) return {available=true, closeness=id == MALE and 2 or 0,
        traits=id == FEMALE and {["Risk-averse"]=true} or {}} end,
    removed = function(context,result)
        choices[#choices + 1] = result
        contexts[#contexts + 1] = context
    end,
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

event.participants[3] = {id=OTHER,role="guest"}
event.actions[2] = {type="anal_sex",actor="guest",target="female"}
row.policy_revision = 5
row.player_change.participant_id = OTHER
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

pregnancyKnown = FEMALE
event.actions[2] = nil
row.policy_revision = 8
manual:onEvent(event, "host")
assert(#choices == 4 and contexts[4].conception_capable == false,
    "The player can make their own choice with a discovered pregnancy and get a non-pregnancy reaction")

event.session_id = "scoped.group"
pregnancyKnown = nil
row.policy_revision = 9
row.player_change = {id=9, participant_id=MALE, mode="off", toggle="enabled", previous_on=true,
    scope={other_id=FEMALE}}
manual:onEvent(event, "host")
assert(#choices == 5 and choices[5].responder_id == FEMALE)
event.actions[1].target = "guest"
row.policy_revision = 10
manual:onEvent(event, "host")
assert(#choices == 5, "Navigation and a new revision cannot redirect a committed click")
row.player_change = {id=10, participant_id=MALE, mode="off", toggle="enabled", previous_on=true,
    scope={other_id=FEMALE}}
manual:onEvent(event, "host")
assert(#choices == 5, "Even an unseen click cannot speak for a different active partner")
row.policy_revision = 11
row.player_change = {id=11, participant_id=MALE, mode="off", toggle="enabled", previous_on=true,
    scope={other_id=OTHER}}
manual:onEvent(event, "host")
assert(#choices == 6 and choices[6].responder_id == OTHER, "An independent choice has its own response")
event.actions[1].target = "female"
row.policy_revision = 12
row.player_change = {id=12, participant_id=MALE, mode="off", toggle="enabled", previous_on=true,
    scope={other_id=FEMALE,action="fellatio"}}
manual:onEvent(event, "host")
assert(#choices == 6, "An activity-specific click does not speak for a subsequent vaginal contact")
row.auto_by_partner = {[FEMALE]={vaginal_sex={on=true, flags={["scenezoi.pregnancy.infertile"]=true}}}}
row.player_change = {id=13, participant_id=MALE, mode="off", toggle="enabled", previous_on=true,
    scope={other_id=FEMALE}}
manual:onEvent(event, "host")
assert(#choices == 6, "A manual choice cannot open a pregnancy exchange for an infertile pair")
