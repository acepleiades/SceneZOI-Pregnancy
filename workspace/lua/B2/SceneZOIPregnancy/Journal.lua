-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")

local Journal = {}
Journal.__index = Journal

local VERSION = 1
local MAX_RECORDS = 128
local MAX_INDEX = 2147483647
local PENDING = "pending_cleanup"
local CLAIMED = "handoff_claimed"
local reclaimableStatuses = {
    cleanup_rejected = true,
    eligibility_rejected = true,
    invalid_draw = true,
    journal_unconfirmed = true,
    origin_unverified = true,
    roll_missed = true,
    save_interrupted = true,
    started = true,
    superseded = true,
    would_start = true,
}

local rowFields = {
    instance_id = true,
    session_id = true,
    actor_id = true,
    target_id = true,
    completion_index = true,
    event_index = true,
    status = true,
    draw = true,
}

local function validToken(value)
    return type(value) == "string" and #value <= 64 and value:match("^[A-Za-z0-9_.-]+$") ~= nil
end

local function validZoi(value)
    return type(value) == "string" and #value <= 20 and value:match("^[1-9][0-9]*$") ~= nil
end

local function validIndex(value)
    return type(value) == "number" and value >= 1 and value <= MAX_INDEX and value % 1 == 0
end

local function validStatus(value)
    return type(value) == "string" and #value <= 64 and value:match("^[a-z][a-z0-9_]*$") ~= nil
end

local function validDraw(status, value)
    if value == nil then
        return status ~= PENDING and status ~= CLAIMED and status ~= "roll_missed"
    end
    return type(value) == "number" and value >= 0 and value < 1
end

local function keyFor(attempt)
    if type(attempt) ~= "table" or not validToken(attempt.instance_id) or not validToken(attempt.session_id)
        or not validZoi(attempt.actor_id) or not validZoi(attempt.target_id)
        or attempt.actor_id == attempt.target_id or not validIndex(attempt.completion_index) then
        return nil
    end
    return table.concat({attempt.instance_id, attempt.session_id, attempt.actor_id, attempt.target_id,
        math.tointeger(attempt.completion_index)}, ":")
end

local function reclaimableIndex(journal, currentHost)
    for index, row in ipairs(journal.records) do
        if row.instance_id ~= currentHost and reclaimableStatuses[row.status] and not journal.live[keyFor(row)] then
            return index
        end
    end
end

local function copyRow(row)
    local result = {}
    for field in pairs(rowFields) do
        result[field] = row[field]
    end
    return result
end

local function isTableKind(value, kind)
    if type(value) ~= "table" then
        return false
    end
    local metatable = getmetatable(value)
    return metatable == nil or (type(metatable) == "table" and metatable.__jsonkind == kind)
end

local function readSnapshot(snapshot)
    if not isTableKind(snapshot, "object") or snapshot.version ~= VERSION
        or not isTableKind(snapshot.records, "array") then
        return nil
    end
    for field in pairs(snapshot) do
        if field ~= "version" and field ~= "records" then
            return nil
        end
    end

    local count, highest = 0, 0
    for index in pairs(snapshot.records) do
        if not validIndex(index) or index > MAX_RECORDS then
            return nil
        end
        count = count + 1
        highest = math.max(highest, index)
    end
    if count ~= highest then
        return nil
    end

    local records, byKey = {}, {}
    for index, row in ipairs(snapshot.records) do
        if not isTableKind(row, "object") then
            return nil
        end
        local key = keyFor(row)
        if not key or byKey[key] or not validIndex(row.event_index) or not validStatus(row.status)
            or not validDraw(row.status, row.draw) then
            return nil
        end
        for field in pairs(row) do
            if not rowFields[field] then
                return nil
            end
        end
        records[index] = copyRow(row)
        byKey[key] = records[index]
    end
    return records, byKey
end

function Journal.new()
    return setmetatable({records = {}, byKey = {}, live = {}, blocked = "unknown"}, Journal)
end

function Journal:reset()
    self.records, self.byKey, self.live, self.blocked = {}, {}, {}, nil
    return true
end

function Journal:discardLiveAttempts()
    self.live = {}
end

function Journal:restore(snapshot)
    self:reset()
    if snapshot == nil then
        self.blocked = "unknown"
        return false, self.blocked
    end

    local records, byKey = readSnapshot(snapshot)
    if not records then
        self.blocked = "corrupt"
        return false, self.blocked
    end
    self.records, self.byKey = records, byKey
    return true
end

function Journal:snapshot()
    if self.blocked then
        return nil, self.blocked
    end
    local records = {}
    for index, row in ipairs(self.records) do
        records[index] = copyRow(row)
    end
    return {version = VERSION, records = Json.array(records)}
end

function Journal:find(attempt)
    if self.blocked then
        return nil, self.blocked
    end
    local key = keyFor(attempt)
    if not key or not validIndex(attempt.event_index) then
        return nil, "invalid"
    end
    local row = self.byKey[key]
    if row then
        return copyRow(row)
    end
    if #self.records == MAX_RECORDS and not reclaimableIndex(self, attempt.instance_id) then
        return nil, "full"
    end
    return nil
end

function Journal:record(attempt, status, draw)
    if self.blocked then
        return false, self.blocked
    end
    local key = keyFor(attempt)
    if not key or not validIndex(attempt.event_index) or not validStatus(status) or status == CLAIMED
        or not validDraw(status, draw) then
        return false, "invalid"
    end
    if self.byKey[key] then
        return false, "duplicate"
    end
    if #self.records == MAX_RECORDS then
        -- The connection only submits finishes from its verified current host.
        -- A previous host's settled receipt cannot replay on that connection.
        local index = reclaimableIndex(self, attempt.instance_id)
        if not index then return false, "full" end
        local removed = table.remove(self.records, index)
        self.byKey[keyFor(removed)] = nil
    end

    local row = copyRow(attempt)
    row.status, row.draw = status, draw
    self.records[#self.records + 1] = row
    self.byKey[key] = row
    if status == PENDING then
        self.live[key] = true
    end
    return true
end

function Journal:resolve(attempt, status)
    if self.blocked then
        return false, self.blocked
    end
    local key = keyFor(attempt)
    if not key or not validStatus(status) or status == PENDING then
        return false, "invalid"
    end
    local row = self.byKey[key]
    if not row then
        return false, "missing"
    end
    -- Only observations from this runtime may claim or complete a handoff.
    if not self.live[key] or (row.status == CLAIMED and status == CLAIMED) then
        return false, "not_pending"
    end
    if row.event_index ~= attempt.event_index then
        return false, "invalid"
    end

    row.status = status
    if status ~= CLAIMED then
        self.live[key] = nil
    end
    return true
end

return Journal
