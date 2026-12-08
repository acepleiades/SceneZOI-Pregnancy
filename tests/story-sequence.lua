-- SPDX-License-Identifier: GPL-3.0-only
local StorySequence = require("SceneZOIPregnancy.StorySequence")

local context = {
    instance_id = "host.1", session_id = "session.1", node_id = "scene.1", actor_id = "11", target_id = "12",
    focused = true,
}
local lines = {
    {speaker_id = "12", line = "ask"},
    {speaker_id = "11", line = "answer"},
}

local function fixture()
    local state = {now = 10, viewer = "11", operations = {}, lines = {}, outcomes = {}}
    local sequence = StorySequence.new({
        clock = function() return state.now end,
        controlled = function() return state.viewer end,
        request = function(operation, args, callback)
            state.operations[#state.operations + 1] = {operation = operation, args = args}
            if operation == "register_integration" then
                callback({ok = not state.legacy})
            elseif operation == "set_task_controls" and args.completion_hold and state.defer then
                state.holdReply = callback
            elseif callback then
                callback({ok = not state.releaseFails})
            end
            return tostring(#state.operations)
        end,
        say = function(speaker, other, text)
            if state.failedLine == text then return false end
            state.lines[#state.lines + 1] = {"say", speaker, other, text}
        end,
        clear = function(speaker, other, text)
            state.lines[#state.lines + 1] = {"clear", speaker, other, text}
        end,
    })
    function state:play(dialogue)
        return sequence:play(context, dialogue or lines, function(result)
            self.outcomes[#self.outcomes + 1] = result
        end)
    end
    return sequence, state
end

do
    local sequence, state = fixture()
    state.failedLine = "answer"
    assert(state:play())
    sequence:tick()
    state.now = 11.8
    sequence:tick()
    assert(not sequence:active() and state.outcomes[1] == false, "A failed reply cannot commit the exchange")
    assert(#state.lines == 2 and state.lines[2][1] == "clear")
    assert(#state.operations == 5 and not state.operations[5].args.completion_hold)
end

do
    local sequence, state = fixture()
    assert(state:play())
    assert(not state:play() and sequence:active(context.session_id))
    assert(state.operations[1].operation == "register_integration")
    for index, id in ipairs({"11", "12"}) do
        local hold = state.operations[index + 1]
        assert(hold.operation == "set_task_controls" and hold.args.participant_id == id
            and hold.args.task_id == "excitement" and hold.args.rate_multiplier == 0 and hold.args.completion_hold)
    end
    sequence:tick()
    assert(table.concat(state.lines[1], "|") == "say|12|11|ask")
    state.now = 11.6
    sequence:tick()
    assert(#state.lines == 1 and #state.outcomes == 0)
    state.now = 11.8
    sequence:tick()
    assert(table.concat(state.lines[2], "|") == "clear|12|11|ask")
    assert(table.concat(state.lines[3], "|") == "say|11|12|answer")
    assert(#state.outcomes == 1 and state.outcomes[1] == true)
    assert(#state.operations == 3 and sequence:active())
    state.now = 13.6
    sequence:tick()
    assert(table.concat(state.lines[4], "|") == "clear|11|12|answer")
    assert(not sequence:active() and #state.outcomes == 1)
    for index, id in ipairs({"11", "12"}) do
        local release = state.operations[index + 3]
        assert(release.operation == "set_task_controls" and release.args.participant_id == id
            and release.args.rate_multiplier == 1 and release.args.completion_hold == false)
    end
end

do
    local sequence, state = fixture()
    assert(state:play())
    sequence:tick()
    sequence:onEvent({name = "node_leaving", session_id = "unrelated"}, context.instance_id)
    assert(sequence:active())
    state.releaseFails = true
    sequence:onEvent({name = "node_leaving", session_id = context.session_id}, context.instance_id)
    state.now = 15
    sequence:tick()
    assert(not sequence:active() and #state.lines == 2 and state.outcomes[1] == false)
    local fallbacks = 0
    for _, row in ipairs(state.operations) do
        if row.operation == "release_overrides" then
            assert(row.args.session_id == context.session_id)
            fallbacks = fallbacks + 1
        end
    end
    assert(fallbacks == 1)
end

do
    local sequence, state = fixture()
    state.legacy = true
    assert(state:play({lines[1]}))
    sequence:tick()
    assert(#state.lines == 1 and state.outcomes[1] == true and #state.operations == 1)
    sequence:reset()
    assert(not sequence:active() and #state.lines == 2 and #state.outcomes == 1)
end

do
    local sequence, state = fixture()
    state.defer = true
    assert(state:play())
    sequence:tick()
    assert(#state.lines == 0, "Allow SceneZOI to acknowledge the task hold first")
    state.now = 11
    sequence:tick()
    assert(#state.lines == 1, "A slow host cannot prevent the dialogue indefinitely")
    state.viewer = "12"
    sequence:tick()
    assert(not sequence:active() and #state.lines == 2 and state.outcomes[1] == false)
    state.holdReply({ok = true})
    assert(#state.lines == 2, "A late hold acknowledgement cannot revive a canceled story")
end
