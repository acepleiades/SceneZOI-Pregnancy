-- SPDX-License-Identifier: GPL-3.0-only
local ClientSettings = {}

local REQUEST = "SceneZOIPregnancy.Settings.Request"
local READ_INTERVAL = 1
local FRESH_SECONDS = 3
ClientSettings.REPLY = "SceneZOIPregnancy.Settings.Reply"

function ClientSettings.new(options)
    options = options or {}
    local send = options.send or function(id, kind, content)
        return inzoi.message.send_to_client(id, kind, content)
    end
    local carrier, sender, expected, requestedAt, kitReady, readAt
    local sequence, nextRead = 0, 0
    local settings = {}
    local language

    function settings:language() return language or "en-us" end

    function settings:reset()
        carrier, sender, expected, requestedAt, kitReady, readAt = nil, nil, nil, nil, nil, nil
        nextRead = 0
        language = nil
    end

    local function fresh(now)
        return readAt ~= nil and now >= readAt and now - readAt < FRESH_SECONDS
    end

    function settings:kitSupported(now)
        return fresh(now) and kitReady == true
    end

    function settings:tick(id, now)
        if not id or id.Value <= 0 then return self:reset() end
        if carrier ~= id.Value then
            self:reset()
            carrier = id.Value
            sender = ("settings.%d.%d"):format(now, math.random(1, 2147483647))
        end
        if readAt and now < readAt then nextRead = now end
        if now < nextRead then return end
        sequence = sequence + 1
        expected, requestedAt, nextRead = sender .. "." .. sequence, now, now + READ_INTERVAL
        local ok, sent = pcall(send, id, REQUEST, expected)
        if not ok or sent == false then
            expected, kitReady, readAt = nil, nil, nil
        end
    end

    function settings:receive(content, id, now)
        if not expected or not id or id.Value ~= carrier or type(content) ~= "string" or #content > 112 then return end
        local token, kit, culture = content:match("^([^|]+)|([01])|([%w-]+)$")
        if token ~= expected then return end
        expected = nil
        if now < requestedAt or now - requestedAt >= FRESH_SECONDS then return end
        kitReady = kit == "1"
        language = culture
        readAt = requestedAt
    end

    return settings
end

return ClientSettings
