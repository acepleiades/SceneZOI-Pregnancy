-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")

local Journal = {}
Journal.__index = Journal

local VERSION = 1
local MAX_RECORDS = 128
local MAX_INDEX = 2147483647
local PENDING = "pending_cleanup"
local CLAIMED = "handoff_claimed"
local EXPOSURE = "exposure_open"
local WINDOW_TICKS = 720 * 600000000
Journal.WINDOW_TICKS = WINDOW_TICKS
local reclaimableStatuses = {
    clock_rewound = true,
    clock_unavailable = true,
    cleanup_rejected = true,
    eligibility_rejected = true,
    invalid_draw = true,
    journal_unconfirmed = true,
    origin_unverified = true,
    prevented_by_dose = true,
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
    exposed_at = true,
    native_origin = true,
    automated = true,
    treated = true,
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
        return status ~= PENDING and status ~= CLAIMED and status ~= EXPOSURE and status ~= "roll_missed"
    end
    return type(value) == "number" and value >= 0 and value < 1
end

local function exposureTick(value)
    if type(value) ~= "string" or #value > 19 or (value ~= "0" and not value:match("^[1-9]%d*$")) then return end
    local tick = math.tointeger(tonumber(value))
    if tick and tick >= 0 and tick <= math.maxinteger - WINDOW_TICKS then return tick end
end

local function validExposure(row)
    if row.status == "prevented_by_dose" and row.treated ~= true then return false end
    if row.exposed_at == nil then
        return row.status ~= EXPOSURE and row.native_origin == nil and row.automated == nil and row.treated == nil
    end
    if not exposureTick(row.exposed_at) or not validDraw(EXPOSURE, row.draw)
        or (row.treated ~= nil and type(row.treated) ~= "boolean") then return false end
    if row.native_origin == "player" then return row.automated == nil end
    return row.native_origin == "autonomy"
        and (row.automated == "actor" or row.automated == "target" or row.automated == "both")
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
            or not validDraw(row.status, row.draw) or not validExposure(row) then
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
    if not key or not validIndex(attempt.event_index) or not validStatus(status) or status == CLAIMED or status == EXPOSURE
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
    row.exposed_at, row.native_origin, row.automated, row.treated = nil, nil, nil, nil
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

    if status == EXPOSURE then
        -- A finish becomes eligible for treatment or delayed settlement only
        -- after its current scene has completed normal cleanup.
        local timed = {
            status = EXPOSURE,
            exposed_at = attempt.exposed_at,
            native_origin = attempt.native_origin,
            automated = attempt.automated,
            draw = row.draw,
        }
        if row.status ~= PENDING or not validExposure(timed) then return false, "invalid" end
        row.exposed_at, row.native_origin, row.automated = timed.exposed_at, timed.native_origin, timed.automated
    end
    row.status = status
    if status ~= CLAIMED then
        self.live[key] = nil
    end
    return true
end

function Journal:exposures()
    if self.blocked then return nil, self.blocked end
    local exposures = {}
    for _, row in ipairs(self.records) do
        if row.status == EXPOSURE then exposures[#exposures + 1] = copyRow(row) end
    end
    return exposures
end

-- A native clean-Exit receipt can fill a missing row or advance its exact
-- pending copy. An interrupted, claimed or settled row keeps its decision.
function Journal:recoverExposure(receipt)
    if self.blocked or receipt.status ~= EXPOSURE or receipt.treated ~= nil
        or not validIndex(receipt.event_index) or not validExposure(receipt) then return false end
    local key = keyFor(receipt)
    if not key or self.live[key] then return false end
    local row = self.byKey[key]
    if row then
        if row.status ~= PENDING or row.draw ~= receipt.draw or row.event_index ~= receipt.event_index then
            return false
        end
    elseif not self:record(receipt, PENDING, receipt.draw) then
        return false
    end
    row = self.byKey[key]
    row.status, row.exposed_at, row.native_origin, row.automated =
        EXPOSURE, receipt.exposed_at, receipt.native_origin, receipt.automated
    self.live[key] = nil
    return true
end

function Journal:treatExposures(targetId, now, stamp)
    if self.blocked then return nil, self.blocked end
    if not validZoi(targetId) or type(now) ~= "number" or not math.tointeger(now) or now < 0 then
        return nil, "invalid"
    end
    local count = 0
    for _, row in ipairs(self.records) do
        if row.status == EXPOSURE and row.target_id == targetId and not row.treated and not self.live[keyFor(row)] then
            local exposed = exposureTick(row.exposed_at)
            if exposed <= now and now < exposed + WINDOW_TICKS and stamp(copyRow(row)) then
                row.treated = true
                count = count + 1
            end
        end
    end
    return count
end

local function openExposure(journal, attempt)
    if journal.blocked then return nil, journal.blocked end
    local key = keyFor(attempt)
    local row = key and journal.byKey[key]
    if not row or row.status ~= EXPOSURE or journal.live[key] then return nil, "not_pending" end
    if row.event_index ~= attempt.event_index or row.exposed_at ~= attempt.exposed_at
        or row.native_origin ~= attempt.native_origin or row.automated ~= attempt.automated
        or row.treated ~= attempt.treated or row.draw ~= attempt.draw then return nil, "invalid" end
    return row, key
end

function Journal:recoverTreatment(attempt)
    local row = openExposure(self, attempt)
    if not row or row.treated then return false end
    row.treated = true
    return true
end

function Journal:grantExposure(attempt, now)
    local row, key = openExposure(self, attempt)
    if not row then return false, key end
    if type(now) ~= "number" or not math.tointeger(now) or now < exposureTick(row.exposed_at) + WINDOW_TICKS then
        return false, "not_due"
    end
    self.live[key] = true
    return true
end

function Journal:closeExposure(attempt)
    local row, key = openExposure(self, attempt)
    if not row then return false, key end
    row.status = "eligibility_rejected"
    return true
end

return Journal
