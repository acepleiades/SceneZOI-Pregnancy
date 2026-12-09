-- SDK adapter for the optional host scheduler. Older SceneZOI builds keep the
-- existing presentation path. A queue rejection never starts a second bubble.
local Bubbles = require("SceneZOIPregnancy.SpeechBubbles")
local Legacy = require("SceneZOIPregnancy.StorySequence")
local M = {}
function M.new(options)
    local legacy=Legacy.new(options)
    local self,serial,current={},0,nil
    local waiting, currentWearer = {}, nil

    local function update(story,row)
        if current~=story or row.key~=story.key then return end
        for i=story.delivered+1,row.line_index or 0 do
            local line=story.lines[i]
            if not line then return end
            story.delivered=i
            options.report("story_speech",{session_id=story.session,node_id=story.node,
                speaker_id=line.speaker_id,line=line.line,at=os.clock()})
            if story.onDelivered then story.onDelivered(i) end
        end
        if row.state=="handoff" then
            if story.handing then return end
            story.handing=true
            local function release()
                if story.released then return end
                story.released=true
                options.request("finish_speech",{session_id=story.session,key=story.key})
            end
            story.done(true,release,story.key)
        elseif row.state=="finished" or row.state=="cancelled" or row.state=="expired" or row.state=="failed" then
            current=nil
            if not story.handing then story.done(row.state=="finished") end
            if row.reason then options.report("story_speech_ended",{session_id=story.session,reason=row.reason}) end
        end
    end

    local function start(ctx,lines,done,delivered,handoff)
        currentWearer = ctx.actor_id
        if not options.shared() then return legacy:play(ctx,lines,done,delivered) end
        if current or not ctx.focused or not ctx.revision then return false end
        serial=serial+1
        local story={key="exchange."..serial,session=ctx.session_id,node=ctx.node_id,host=ctx.instance_id,
            viewer=options.controlled(),lines=lines,delivered=0,done=done or function() end,onDelivered=delivered}
        local args={session_id=story.session,revision=ctx.revision,key=story.key,priority=100,
            hold_tasks={},lines={},handoff_seconds=handoff and 5 or nil}
        for _,id in ipairs(ctx.task_holds or ctx.participant_ids or {ctx.actor_id,ctx.target_id}) do
            args.hold_tasks[#args.hold_tasks+1]={participant_id=id,task_id="excitement"}
        end
        for i,line in ipairs(lines) do
            args.lines[i]={speaker_id=line.speaker_id,target_id=line.partner_id or
                (line.speaker_id==ctx.actor_id and ctx.target_id or ctx.actor_id),
                row="SceneZOIPregnancy_"..Bubbles[line.line].row,seconds=line.seconds}
        end
        current=story
        local function failed()
            update(story,{key=story.key,state="failed",reason="request_failed"})
        end
        local registered=options.request("register_integration",{capabilities={"tasks","attachments","interrupt","presentation"}},function(reply)
            if current~=story then return end
            if not reply.ok then return failed() end
            story.submitted=true
            if not options.request("queue_speech",args,function(response)
                if response.ok then update(story,response.result) else failed() end
            end) then failed() end
        end)
        if not registered then failed() end
        return true
    end

    local function playing()
        return current ~= nil or legacy:active()
    end

    function self:active()
        return playing() or #waiting > 0
    end

    function self:play(ctx,lines,done,delivered,handoff)
        if self:active() then
            waiting[#waiting+1] = {ctx=ctx, lines=lines, done=done, delivered=delivered,
                handoff=handoff, viewer=options.controlled()}
            return true
        end
        return start(ctx,lines,done,delivered,handoff)
    end

    function self:cancel(id, wearer)
        for i=#waiting,1,-1 do
            local item=waiting[i]
            if (not id or item.ctx.session_id==id) and (not wearer or item.ctx.actor_id==wearer) then
                table.remove(waiting,i)
                if item.done then item.done(false) end
            end
        end
        if wearer and wearer~=currentWearer then return end
        legacy:cancel(id)
        local story=current
        if not story or (id and story.session~=id) then return end
        current=nil
        if story.submitted then options.request("cancel_speech",{session_id=story.session,key=story.key}) end
        if not story.handing then story.done(false) end
    end

    function self:onEvent(event,host)
        if event.name=="node_leaving" or event.name=="node_preparing" or event.name=="session_ending"
            or event.name=="session_ended" or event.name=="plan_stage_changed" or event.focused==false then
            if event.session_id then self:cancel(event.session_id) end
        end
        legacy:onEvent(event,host)
        local story=current
        if not story then return end
        if host~=story.host then return self:cancel() end
        if event.session_id~=story.session then return end
        if event.name=="speech_changed" then update(story,event)
        elseif event.name=="node_leaving" or event.name=="session_ending" or event.name=="session_ended"
            or event.name=="plan_stage_changed" or event.focused==false then self:cancel() end
    end

    function self:tick()
        legacy:tick()
        if not playing() and #waiting>0 then
            local nextItem=table.remove(waiting,1)
            if nextItem.viewer~=options.controlled() or not start(nextItem.ctx,nextItem.lines,nextItem.done,
                nextItem.delivered,nextItem.handoff) then
                if nextItem.done then nextItem.done(false) end
            end
        end
        local s=current
        if not s then return end
        if options.controlled()~=s.viewer then return self:cancel() end
        -- Recover a dropped owner event, including the terminal acknowledgement.
        local now=os.clock()
        if s.submitted and not s.polling and now>=(s.nextPoll or now+1) then
            s.polling=true
            local sent=options.request("get_speech",{session_id=s.session,key=s.key},function(reply)
                s.polling=false
                if current~=s then return end
                if reply.ok then update(s,reply.result)
                elseif reply.code~="transport_timeout" then self:cancel(s.session) end
            end)
            if not sent then s.polling=false end
            s.nextPoll=now+1
        end
        s.nextPoll=s.nextPoll or now+1
    end
    function self:reset() self:cancel() end
    return self
end
return M
