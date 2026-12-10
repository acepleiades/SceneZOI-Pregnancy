-- SPDX-License-Identifier: GPL-3.0-only
local Autonomy = require("SceneZOIPregnancy.Autonomy")
local Conversation = require("SceneZOIPregnancy.Conversation")
local Dialogue = require("SceneZOIPregnancy.StoryDialogue")
local Bubbles = require("SceneZOIPregnancy.SpeechBubbles")

-- Native profile inputs plus one allowed jitter draw. The recipient is
-- player-controlled with Allow Pregnancy OFF, so the opener waits for a reply.
-- Columns: expected row, asker, beat, nature, characteristic, Romance, mood,
-- active Parenting ambition, and high excitement.
local cases = {
    {"ask_conceive", "20522", "opening", "Dreamer", "Active", 55, "Sad", true, false},
    {"ask_conceive_direct", "20522", "opening", "Adventurer", "Active", 55, "Sad", true, true},
    {"ask_conceive_candid", "20522", "opening", "Dreamer", "Active", 55, "Touched", true, false},
    {"ask_closeness", "20522", "opening", "Dreamer", "Needy", 85, "Sad", false, false},
    {"ask_closeness_direct", "20522", "opening", "Adventurer", "Needy", 85, "Sad", false, true},
    {"ask_closeness_candid", "20522", "opening", "Dreamer", "Active", 85, "Touched", false, false},
    {"ask_thrill", "20526", "late", "Adventurer", "Active", 0, "Sad", false, false},
    {"ask_thrill_direct", "20522", "opening", "Cooperator", "Active", 0, "Sad", false, false},
    {"ask_sensation", "20522", "opening", "Adventurer", "Flirt", 35, "Sad", false, false},
    {"ask_sensation_direct", "20522", "opening", "Adventurer", "Active", 35, "Sad", false, true},
    {"ask_swept_up", "20522", "late", "Dreamer", "Active", 0, "Sad", false, true},
    {"ask_swept_up_direct", "20522", "late", "Adventurer", "Active", 0, "Calm", false, true},
}
local covered = {}
for _, case in ipairs(cases) do
    local key, asker, beat, nature, characteristic, romance, mood, parenting, high = table.unpack(case)
    local other = asker == "20522" and "20526" or "20522"
    local context = {instance_id="host",session_id="s",scene_id="loop",actor_id="20522",target_id="20526",
        origin="manual_picker",protection="on",active_seconds=30,conception_capable=true,beat=beat}
    local allowed = {autonomy_enabled=true,allow_pregnancy=true}
    local facts = {controlled_id=other,participants={[asker]=allowed,
        [other]={autonomy_enabled=true,allow_pregnancy=false}}}
    local profile = {available=true,traits={[nature]=true,[characteristic]=true},own_high=high,
        positive=mood=="Calm" or mood=="Touched",touched=mood=="Touched",unfamiliar=romance<30,
        closeness=romance>=60 and 2 or romance>=50 and 1 or 0,family_context=parenting and romance>=50,jitter=1}
    local profiles = {[asker]=profile}
    local result = assert(Autonomy.ask(Conversation.new(),context,facts,profiles),key)
    assert(result.status=="player_reply_required",key)
    local lines = Dialogue.exchange(context,result,profiles).lines
    assert(#lines==1 and lines[1].line==key and lines[1].speaker_id==asker,key)
    covered[key]=true
end
for key in pairs(Bubbles) do
    if key:match("^ask_") and key~="ask_remove" and key~="ask_after_oral" then
        assert(covered[key],key)
    end
end
