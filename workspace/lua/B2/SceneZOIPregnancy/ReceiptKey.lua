-- SPDX-License-Identifier: GPL-3.0-only
local Key = {}
local FORMAT = ">s1s1s1s1I4I4s1ds1s1"

-- FName ignores case. Hex preserves the original IDs and all bits of the draw.
function Key.encode(row)
    if type(row.draw) ~= "number" or not (row.draw >= 0 and row.draw < 1) then return end
    local bytes = string.pack(FORMAT, row.instance_id, row.session_id, row.actor_id, row.target_id,
        row.completion_index, row.event_index, row.exposed_at, row.draw + 0.0,
        row.native_origin, row.automated or "")
    if #bytes <= 256 then return (bytes:gsub(".", function(byte) return ("%02x"):format(byte:byte()) end)) end
end

function Key.decode(hex)
    if #hex > 512 or #hex % 2 ~= 0 or not hex:match("^%x+$") then return end
    local bytes = hex:gsub("%x%x", function(pair) return string.char(tonumber(pair, 16)) end)
    local ok, host, session, actor, target, completion, event, ticks, draw, origin, automatic, tail =
        pcall(string.unpack, FORMAT, bytes)
    if ok and tail == #bytes + 1 then
        return {status="exposure_open", instance_id=host, session_id=session, actor_id=actor, target_id=target,
            completion_index=completion, event_index=event, exposed_at=ticks, draw=draw,
            native_origin=origin, automated=automatic ~= "" and automatic or nil}
    end
end

return Key
