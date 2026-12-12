-- SPDX-License-Identifier: GPL-3.0-only
-- A rolling, human-readable report separate from the save journal.
local Json = require("SceneZOIAddon.Json")
local Diagnostics = {}
local MESSAGE = "SceneZOIPregnancy.History"
local MAX_PENDING = 128

-- Only emit identifiers and numeric facts. No free text, paths, native
-- errors, save payloads, or characters that can terminate a CLI argument.
local function format(value, depth)
    if value == Json.null then return "null" end
    local kind = type(value)
    if kind == "boolean" or kind == "number" then return tostring(value) end
    if kind == "string" then
        if #value <= 160 and value:match("^[%w_.:+%-]+$") then return value end
        return "redacted"
    end
    if kind ~= "table" or depth > 5 then return "unavailable" end
    local fields = {}
    for key, item in pairs(value) do
        if type(key) == "number" or type(key) == "string" and key:match("^[%w_.%-]+$")
            and key ~= "name" and key ~= "error" and key ~= "message" then
            local label = depth==0 and key=="event" and "scene_event" or tostring(key)
            fields[#fields+1] = label .. "=" .. format(item, depth+1)
        end
    end
    table.sort(fields)
    if depth == 0 then return table.concat(fields, " ") end
    return "{" .. table.concat(fields, ",") .. "}"
end

function Diagnostics.new()
    local rows, serial, carrier, retryAt = {}, 0, nil, 0
    local log = {}

    local function record(kind, data)
        local stamp = os.time()
        local when = os.date and os.date("!%Y-%m-%dT%H:%M:%SZ", stamp) or stamp
        serial = serial + 1
        local head = when .. " seq=" .. serial .. " event=" .. format(kind, 0)
        local detail = format(data, 0)
        rows[#rows+1] = head .. " " .. (#detail <= 8192 and detail or "detail=oversized")
        if #rows > MAX_PENDING then table.remove(rows, 1) end
    end

    function log.report(kind, data)
        pcall(record, kind, data)
        pcall(function() print("[SceneZOI Pregnancy] " .. kind .. " " .. Json.encode(data)) end)
    end

    function log.flush(now, id)
        if id then carrier = id end
        if not carrier or #rows == 0 or (now and now < retryAt) then return end
        while #rows > 0 do
            local last, bytes = 1, #rows[1]
            while rows[last+1] and bytes + 1 + #rows[last+1] <= 12000 do
                last = last + 1
                bytes = bytes + 1 + #rows[last]
            end
            local ok, sent = pcall(function()
                return inzoi.message.send_to_client(carrier, MESSAGE, table.concat(rows, "\n", 1, last))
            end)
            if not ok or sent == false then
                retryAt = os.time()+1
                return
            end
            for i=1,last do table.remove(rows, 1) end
        end
    end

    return log
end

return Diagnostics
