-- SPDX-License-Identifier: GPL-3.0-only
local StorySequence = {}

local SPEAKER_GAP = 0.325
local CONTROL_TIMEOUT = 1
local TASK = "excitement"
local CAPABILITIES = {"attachments", "tasks", "interrupt"}

local function taskControl(session, id, hold)
    return {session_id = session, participant_id = id, task_id = TASK,
        rate_multiplier = hold and 0 or 1, completion_hold = hold}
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
            options.clear(line.speaker_id, line.partner_id, line.line)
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

    local function stop(finished)
        if not current then return end
        local story = current
        current = nil
        clearLine(story)
        restoreControls(story)
        complete(story, finished == true)
    end

    local function acquireControls(story)
        local ids = story.participantIds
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

    function sequence:play(context, lines, onDone, onDelivered)
        local viewer = options.controlled()
        if current or context.focused ~= true or not viewer
            or type(context.instance_id) ~= "string" or type(context.session_id) ~= "string"
            or type(context.node_id) ~= "string" or type(lines) ~= "table" or #lines == 0 then return false end
        local roster, member = {}, {}
        for _, id in ipairs(context.participant_ids or {context.actor_id, context.target_id}) do
            if type(id) ~= "string" or id == "" or member[id] then return false end
            roster[#roster + 1], member[id] = id, true
        end
        if #roster < 2 then return false end
        local queue = {}
        for _, line in ipairs(lines) do
            if type(line) ~= "table" or type(line.line) ~= "string" or line.line == ""
                or not member[line.speaker_id] then return false end
            local partner = line.partner_id or (line.speaker_id == roster[1] and roster[2] or roster[1])
            local seconds = line.seconds
            if not member[partner] or partner == line.speaker_id or type(seconds) ~= "number"
                or not (seconds > 0 and seconds < math.huge) then return false end
            queue[#queue + 1] = {speaker_id = line.speaker_id, partner_id = partner, line = line.line, seconds = seconds}
        end
        local story = {host = context.instance_id, session = context.session_id, node = context.node_id,
            participantIds = context.task_holds or roster, viewer = viewer, lines = queue,
            onDone = onDone, onDelivered = onDelivered, index = 0, requestedControls = {}, awaiting = 0,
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
        if not line then return stop(true) end
        if story.visible then
            clearLine(story)
            story.nextLine = clock() + SPEAKER_GAP
            return
        end
        story.index = story.index + 1
        if options.say(line.speaker_id, line.partner_id, line.line) == false then return stop() end
        story.visible = line
        local sent = clock()
        story.nextLine = sent + line.seconds
        report("story_speech", story, line, sent)
        if story.onDelivered then story.onDelivered(story.index) end
    end

    function sequence:reset()
        stop()
    end

    return sequence
end

return StorySequence
