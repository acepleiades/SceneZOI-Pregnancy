-- SPDX-License-Identifier: GPL-3.0-only
local StorySequence = {}

local LINE_SECONDS = 1.7
local CONTROL_TIMEOUT = 1
local TASK = "excitement"
local CAPABILITIES = {"attachments", "tasks"}

local function taskControl(session, id, hold)
    return {session_id = session, participant_id = id, task_id = TASK,
        rate_multiplier = hold and 0 or 1, completion_hold = hold}
end

local function counterpart(story, speaker)
    return speaker == story.actor and story.target or story.actor
end

function StorySequence.new(options)
    -- On the Windows game runtime this clock advances with elapsed seconds,
    -- including when the simulation speed changes.
    local clock = options.clock or os.clock
    local sequence, current = {}

    local function report(kind, story, detail, now)
        if not options.report then return end
        options.report(kind, {session_id = story.session, node_id = story.node,
            speaker_id = detail.speaker_id, line = detail.line, at = now})
    end

    local function clearLine(story)
        local line = story.visible
        story.visible = nil
        if line and options.clear then
            options.clear(line.speaker_id, counterpart(story, line.speaker_id), line.line)
        end
    end

    local function restoreControls(story)
        local fallbackSent
        local function fallback(reply)
            if reply.ok or fallbackSent or (current and current.session == story.session) then return end
            -- Task controls can outlive a node, while the task-specific write
            -- requires an active definition. Release our own layer in that case.
            fallbackSent = true
            options.request("release_overrides", {session_id = story.session})
        end
        for _, id in ipairs(story.requestedControls) do
            if not options.request("set_task_controls", taskControl(story.session, id, false), fallback) then
                fallback({ok = false})
            end
        end
    end

    local function complete(story, finished)
        local onDone = story.onDone
        story.onDone = nil
        if onDone then onDone(finished) end
    end

    local function stop()
        if not current then return end
        local story = current
        current = nil
        clearLine(story)
        restoreControls(story)
        complete(story, false)
    end

    local function acquireControls(story)
        local ids = {story.actor, story.target}
        story.awaiting = #ids
        local function resolved()
            story.awaiting = story.awaiting - 1
        end
        for _, id in ipairs(ids) do
            if current ~= story then return end
            story.requestedControls[#story.requestedControls + 1] = id
            if not options.request("set_task_controls", taskControl(story.session, id, true), resolved) then
                story.requestedControls[#story.requestedControls] = nil
                resolved()
            end
        end
    end

    function sequence:play(context, lines, onDone)
        local viewer = options.controlled()
        if current or context.focused ~= true or not viewer
            or (viewer ~= context.actor_id and viewer ~= context.target_id)
            or type(context.instance_id) ~= "string" or type(context.session_id) ~= "string"
            or type(context.node_id) ~= "string" or type(context.actor_id) ~= "string"
            or type(context.target_id) ~= "string" or context.actor_id == context.target_id then return false end
        if type(lines) ~= "table" or #lines < 1 or #lines > 2 then return false end
        for _, line in ipairs(lines) do
            if type(line.line) ~= "string" or line.line == ""
                or (line.speaker_id ~= context.actor_id and line.speaker_id ~= context.target_id) then return false end
        end
        local story = {host = context.instance_id, session = context.session_id, node = context.node_id,
            actor = context.actor_id, target = context.target_id, viewer = viewer,
            lines = lines, onDone = onDone, index = 0, requestedControls = {}, awaiting = 0,
            acquireUntil = clock() + CONTROL_TIMEOUT}
        current = story
        if not options.supports or options.supports() then
            story.awaiting = 1
            local call = options.request("register_integration", {capabilities = CAPABILITIES}, function(reply)
                if current ~= story or story.index ~= 0 or clock() >= story.acquireUntil then return end
                story.awaiting = 0
                if reply.ok then acquireControls(story) end
            end)
            if not call then story.awaiting = 0 end
        end
        return true
    end

    function sequence:active(session)
        return current ~= nil and (session == nil or current.session == session)
    end

    function sequence:cancel(session)
        if self:active(session) then stop() end
    end

    function sequence:onEvent(event, host)
        local story = current
        if not story then return end
        local session = event.session_id or event.id
        if host and host ~= story.host then return stop() end
        if session ~= story.session then return end
        local name = event.name
        if event.focused == false or event.game_scale == 0 or (event.node_id and event.node_id ~= story.node)
            or name == "node_leaving" or name == "node_preparing" or name == "plan_stage_changed"
            or name == "session_ending" or name == "session_ended" then
            stop()
        end
    end

    function sequence:tick()
        local story = current
        if not story then return end
        if options.controlled() ~= story.viewer then return stop() end
        local now = clock()
        if story.index == 0 then
            if story.awaiting > 0 and now < story.acquireUntil then return end
        elseif now < story.nextLine then
            return
        end
        local line = story.lines[story.index + 1]
        if not line then return stop() end
        clearLine(story)
        story.index = story.index + 1
        story.nextLine = now + LINE_SECONDS
        if options.say(line.speaker_id, counterpart(story, line.speaker_id), line.line) == false then return stop() end
        story.visible = line
        report("story_speech", story, line, now)
        -- The proposal can settle while the player reads the last bubble.
        if story.index == #story.lines then complete(story, true) end
    end

    function sequence:reset()
        stop()
    end

    return sequence
end

return StorySequence
