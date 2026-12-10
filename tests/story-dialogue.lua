-- SPDX-License-Identifier: GPL-3.0-only
local Dialogue = require("SceneZOIPregnancy.StoryDialogue")

local function checkLine(story, index, speakerId, key)
    local line = assert(story.lines[index])
    assert(line.speaker_id == speakerId and line.line == key, line.line)
end

local function exchange(status, motive)
    return {status = status, asker_id = "101", responder_id = "202", asker_motive = motive,
        request_origin = "autonomy", decision_origin = "autonomy"}
end

local pending = exchange("player_reply_required", "conceive_now")
assert(Dialogue.prompt(pending) == "mod_SpeechBubble_SceneZOIPregnancy_AskConceive")
assert(Dialogue.prompt(exchange("player_reply_required", "closeness")) == "mod_SpeechBubble_SceneZOIPregnancy_AskCloseness")
assert(Dialogue.prompt(exchange("player_reply_required", nil)) == "mod_SpeechBubble_SceneZOIPregnancy_AskRemove")
local story = Dialogue.exchange({}, pending)
checkLine(story, 1, "101", "ask_conceive")
assert(#story.lines == 1 and story.motive == "conceive_now" and not story.endEncounter)
assert(not Dialogue.memory(pending, "asker", story), "An unanswered request made no decision")
local french = Dialogue.exchange({language = "fr-fr"}, pending)
checkLine(french, 1, "101", "ask_conceive")
assert(french.lines[1].seconds > story.lines[1].seconds)
assert(Dialogue.exchange({language = "en-us"}, pending).lines[1].seconds == story.lines[1].seconds)
story = Dialogue.exchange({}, pending, {["101"] = {traits = {Arrogant = true}}})
checkLine(story, 1, "101", "ask_conceive_direct")
story = Dialogue.exchange({}, pending, {["101"] = {traits = {Romantic = true}}})
checkLine(story, 1, "101", "ask_conceive_candid")
assert(story.lines[1].seconds > Dialogue.exchange({}, pending).lines[1].seconds)

local player = exchange("yes", "conceive_now")
player.player_answer, player.decision_origin = true, "player"
story = Dialogue.exchange({}, player)
checkLine(story, 1, "202", "yes_player")
assert(#story.lines == 1 and not story.mutualConception)
assert(Dialogue.memory(player, "asker", story) == "conceive_agreement_asker")
assert(Dialogue.memory(player, "responder", story) == "conceive_agreement_responder")
assert(not Dialogue.prompt(player))
player.reply_score, player.responder_motive = 8, "conceive_now"
story = Dialogue.exchange({}, player)
checkLine(story, 1, "202", "yes_conceive")
assert(#story.lines == 1 and story.mutualConception)
player.hesitant = true
story = Dialogue.exchange({}, player)
checkLine(story, 1, "202", "yes_reluctant")
assert(#story.lines == 1 and not story.mutualConception)

local accepted = exchange("yes", "conceive_now")
accepted.responder_motive = "conceive_now"
story = Dialogue.exchange({}, accepted)
checkLine(story, 2, "202", "yes_conceive")
assert(Dialogue.memory(accepted, "responder", story) == "mutual_conception")
accepted.hesitant = true
story = Dialogue.exchange({}, accepted)
checkLine(story, 2, "202", "yes_reluctant")
assert(Dialogue.memory(accepted, "responder", story) == "conceive_agreement_responder")

local affectionate = exchange("yes", "closeness")
story = Dialogue.exchange({}, affectionate, {["202"] = {worried = true, closeness = 2, traits = {Romantic = true}}})
checkLine(story, 2, "202", "yes_anxious")
assert(story.lines[2].seconds > Dialogue.exchange({}, player).lines[1].seconds)
story = Dialogue.exchange({}, affectionate, {["202"] = {closeness = 2, traits = {Romantic = true}}})
checkLine(story, 2, "202", "yes_love")
story = Dialogue.exchange({}, affectionate, {["202"] = {closeness = 1, traits = {Romantic = true}}})
checkLine(story, 2, "202", "yes_warm")
story = Dialogue.exchange({}, affectionate, {["202"] = {positive = true, traits = {Adventurer = true}}})
checkLine(story, 2, "202", "yes_eager")
story = Dialogue.exchange({}, affectionate, {["202"] = {closeness = 2}})
checkLine(story, 2, "202", "yes")

local manual = exchange("yes", "conceive_now")
manual.decision_origin = "player"
story = Dialogue.exchange({}, manual)
checkLine(story, 1, "101", "manual_remove")
assert(story.motive == nil, "A player's motive may not be inferred")
assert(Dialogue.memory(manual, "asker", story) == "manual_agreement_asker")
assert(Dialogue.memory(manual, "responder", story) == "manual_agreement_responder")
manual.status = "hesitate"
story = Dialogue.exchange({}, manual)
checkLine(story, 2, "202", "hesitate_manual")
assert(Dialogue.memory(manual, "responder", story) == "manual_hesitation_responder")
manual.status = "no"
local angry = {["202"] = {angry = true}}
story = Dialogue.exchange({}, manual, angry)
checkLine(story, 2, "202", "no_manual")
assert(#story.lines == 2 and not story.endEncounter, "Only the NPC responds to a manual choice")
local canLeave = {conception_capable = true, canLeave = function(id) return id == "202" end}
story = Dialogue.exchange(canLeave, manual, angry)
checkLine(story, 2, "202", "no_manual_walkout")
assert(#story.lines == 2 and story.endEncounter == "202")
assert(Dialogue.memory(manual, "responder", story) == "manual_refusal_responder")
assert(Dialogue.memory(manual, "asker", story, true) == "walkout_partner")
assert(Dialogue.memory(manual, "responder", story, true) == "walkout_self")

local refused = exchange("no", "thrill")
refused.reason = "risk_averse"
checkLine(Dialogue.exchange({conception_capable=true},refused), 2, "202", "no_risk")
checkLine(Dialogue.exchange({conception_capable=false},refused), 2, "202", "no")
refused.reason = "avoiding"
checkLine(Dialogue.exchange({conception_capable=false},refused), 2, "202", "no")
local personalities = {["101"] = {angry = true}, ["202"] = {traits = {Helper = true}}}
story = Dialogue.exchange(canLeave, refused, personalities)
checkLine(story, 2, "202", "no_risk")
checkLine(story, 3, "101", "refusal_accept")
assert(not story.endEncounter and Dialogue.memory(refused, "asker", story) == "protected_refusal")
local askerMayLeave = {conception_capable = true, canLeave = function(id) return id == "101" end}
story = Dialogue.exchange(askerMayLeave, refused, personalities)
checkLine(story, 3, "101", "refusal_walkout")
assert(story.endEncounter == "101")
refused.player_answer, refused.decision_origin = true, "player"
story = Dialogue.exchange(askerMayLeave, refused, personalities)
checkLine(story, 1, "202", "no_risk")
checkLine(story, 2, "101", "refusal_walkout")
assert(#story.lines == 2 and story.endEncounter == "101")
assert(Dialogue.memory(refused, "asker", story) == "protected_refusal")
refused.player_answer, refused.decision_origin = nil, "autonomy"
personalities["101"].traits = {Peacemaker = true}
story = Dialogue.exchange(askerMayLeave, refused, personalities)
checkLine(story, 3, "101", "refusal_reassure")
assert(not story.endEncounter)

for _, motive in ipairs({"sensation", "thrill", "closeness", "swept_up"}) do
    accepted = exchange("yes", motive)
    story = Dialogue.exchange({}, accepted)
    checkLine(story, 1, "101", "ask_" .. motive)
    assert(Dialogue.memory(accepted, "asker", story) == motive .. "_agreement_asker")
    assert(Dialogue.memory(accepted, "responder", story) == motive .. "_agreement_responder")
end

story = {lines = Dialogue.restoration("202", "101")}
checkLine(story, 1, "202", "manual_restore")
checkLine(story, 2, "101", "reassure")
assert(#Dialogue.restoration("202") == 1)

local transition = exchange("player_reply_required", nil)
transition.after_oral_removal = true
assert(Dialogue.prompt(transition) == "mod_SpeechBubble_SceneZOIPregnancy_AskAfterOral")
transition.status, transition.decision_origin = "no", "player"
story = Dialogue.exchange(canLeave, transition, angry)
checkLine(story, 1, "101", "ask_after_oral")
checkLine(story, 2, "202", "after_oral_restore")
checkLine(story, 3, "202", "refusal_walkout")
assert(#story.lines == 3 and story.endEncounter == "202")
