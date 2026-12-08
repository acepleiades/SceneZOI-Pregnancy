-- SPDX-License-Identifier: GPL-3.0-only
local PregnancyNews = {}

local TESTS = {
    Toilet01_Use_CheckPregnant_Success = true,
    Toilet04_Use_CheckPregnant_Success = true,
}
local DISCLOSURES = {
    Co_Pregnancy_NewLifeDiscovery_Friend = true,
    Co_Pregnancy_NewLifeDiscovery_Partner_01 = true,
    Co_Pregnancy_NewLifeDiscovery_Partner_02 = true,
}
local EVENTS = {"started", "finished", "failed", "canceled"}
local HEARD_NEWS = "Pregnancy_HeardFromPartner"

local function positiveId(value)
    if type(value) == "userdata" or type(value) == "table" then value = value.Value end
    local id = math.tointeger(tonumber(value) or 0)
    if id and id > 0 then return tostring(id) end
end

function PregnancyNews.new(options)
    local attempts, subscriptions = {}, {}
    local news = {}
    local nextSubscribe = 0

    local function confirm(action)
        local state = options.pregnancy(action.receiver)
        if not state or not state.pregnant or not state.visible or state.state == "PregnancyTest"
            or state.father_id ~= action.partner then return false end
        local event = {receiver_id = action.receiver, partner_id = action.partner}
        if action.isTest then
            event.test_id = action.bag
            options.report("pregnancy_discovered", event)
        else
            local heard = options.disclosure(action.partner)
            if not heard or heard.from ~= action.receiver then return false end
            event.interaction_id = action.bag
            options.report("pregnancy_disclosed", event)
        end
        return true
    end

    function news:onInteraction(kind, data, now)
        local bag = tostring(data.interaction_bag_id)
        local isTest = TESTS[bag]
        if not isTest and not DISCLOSURES[bag] then return end
        local receiver, target = positiveId(data.entity_id), positiveId(data.target_entity_id)
        if not receiver or not target or receiver == target then return end
        local queue = positiveId(data.interaction_queue_id)
        local action = attempts[receiver]
        if kind == "started" then
            local state = options.pregnancy(receiver)
            if not state or not state.pregnant or not state.father_id then return end
            if isTest then
                if state.state ~= "PregnancyTest" or state.visible or not state.test_ready then return end
            elseif not state.visible or state.state == "PregnancyTest" or state.father_id ~= target
                or options.disclosure(target) ~= false then return end
            attempts[receiver] = {receiver = receiver, partner = state.father_id, target = target,
                bag = bag, isTest = isTest, queue = queue}
            return
        end
        if not action or action.bag ~= bag or action.target ~= target
            or (action.queue and queue and action.queue ~= queue) then return end
        if kind == "finished" then
            action.confirmUntil = now + 4
            if not confirm(action) then return end
        elseif not action.isTest then
            -- A stock conversation can deliver its line before the queue is canceled.
            -- Keep a pending read for an effect already signaled by the game.
            if not confirm(action) and action.confirmUntil then return end
        end
        attempts[receiver] = nil
    end

    function news:onBuffAdded(data, now)
        if tostring(data.buff_id) ~= HEARD_NEWS then return end
        local partner = positiveId(data.entity_id)
        if not partner then return end
        for receiver, action in pairs(attempts) do
            if not action.isTest and action.partner == partner then
                if confirm(action) then
                    attempts[receiver] = nil
                else
                    action.confirmUntil = now + 4
                end
            end
        end
    end

    local function subscribe(name, handler)
        local ok, handle = pcall(inzoi.event.on, name, function(data)
            local success, failure = pcall(handler, data, os.time())
            if not success then options.report("pregnancy_news_error", {code = tostring(failure)}) end
        end)
        if not ok or not handle or handle == 0 then return false end
        subscriptions[name] = handle
        return true
    end

    function news:close()
        for name, handle in pairs(subscriptions) do pcall(inzoi.event.off, name, handle) end
        attempts, subscriptions, nextSubscribe = {}, {}, 0
    end

    function news:tick(now)
        if not next(subscriptions) and now >= nextSubscribe and inzoi.event
            and type(inzoi.event.on) == "function" and type(inzoi.event.off) == "function" then
            nextSubscribe = now + 5
            for _, kind in ipairs(EVENTS) do
                if not subscribe("interaction." .. kind, function(data, time) self:onInteraction(kind, data, time) end) then
                    self:close()
                    nextSubscribe = now + 5
                    return
                end
            end
            -- Terminal interaction notifications still verify the native marker
            -- on builds where this separate effect notification is unavailable.
            subscribe("buff.added", function(data, time) self:onBuffAdded(data, time) end)
        end
        for receiver, action in pairs(attempts) do
            if action.confirmUntil and (now >= action.confirmUntil or confirm(action)) then attempts[receiver] = nil end
        end
    end

    return news
end

return PregnancyNews
