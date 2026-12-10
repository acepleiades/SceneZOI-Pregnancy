-- SPDX-License-Identifier: GPL-3.0-only
local Dialogue = require("SceneZOIPregnancy.StoryDialogue")
local Bubbles = require("SceneZOIPregnancy.SpeechBubbles")
local cases = dofile("tests/fixtures/dialogue-cases.lua")
local seen = {}
for _, case in ipairs(cases) do
    for _, asker in ipairs({"101","202"}) do
        local responder = asker == "101" and "202" or "101"
        local lines
        if case.restore then
            lines = Dialogue.restoration(asker, case.restore=="together" and responder or nil)
        else
            local result = {asker_id=asker, responder_id=responder, asker_motive=case.motive,
                status=case.status, request_origin="autonomy"}
            for key, value in pairs(case.result) do result[key]=value end
            local leaving = case.leave and (case.leave=="asker" and asker or responder)
            local story = Dialogue.exchange({conception_capable=true, canLeave=function(id) return id==leaving end},
                result,{[asker]=case.asker,[responder]=case.responder})
            assert(story.endEncounter==leaving,case.name)
            lines = story.lines
        end
        assert(#lines==#case.expected,case.name)
        for i, key in ipairs(case.expected) do
            local speaker = (case.result.player_answer or i==2) and responder or asker
            assert(lines[i].line==key and lines[i].speaker_id==speaker and lines[i].seconds==Bubbles[key].seconds,case.name)
            seen[key]=true
        end
    end
end
for key in pairs(Bubbles) do assert(seen[key], "Missing dialogue case for "..key) end
