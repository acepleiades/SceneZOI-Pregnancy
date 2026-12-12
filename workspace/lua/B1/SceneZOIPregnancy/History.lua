-- SPDX-License-Identifier: GPL-3.0-only
-- cfg_load and cfg_save are client commands. Keep this log independent
-- from the save journal, even if journal verification is unavailable.
local History = {MESSAGE="SceneZOIPregnancy.History"}
local CFG = " mod_id=SceneZOIPregnancy_77FD0233 section=pregnancy_runtime key=history"
local MAX_BYTES, MAX_RECORDS = 131072, 512

local function loadHistory()
    local ok, message, data = inzoi.cli.execute("uimod.cfg_load" .. CFG)
    if not ok then
        if type(message) == "string" and message:find("Key not found", 1, true) then return "" end
        return nil
    end
    local raw = data or message
    if type(raw) == "string" and raw:sub(1,1) == "{" then
        -- The record alphabet never contains quotes or literal backslashes.
        local text = raw:match('"value"%s*:%s*"([^"]*)"')
        if text then return (text:gsub("\\n", "\n"):gsub("\\r", "")) end
        return nil
    end
    return raw
end

local function valid(line)
    return line:find(" event=", 1, true) and line:match("^[%w_ .:+%-,={}]+$")
end

-- CurrentEvent is a simulation fact. Sample the actual window separately,
-- The two portrait controls are also buttons. Keep only the counts, never
-- UI text or widget references. Unrecognized layouts still report controls.
local function choiceButtons()
    local ok, label, data = inzoi.cli.execute("ui.find window=ChoiceCardPopup role=button")
    if not ok then
        if type(label) == "string" and label:find("No visible window",1,true) then return 0, 0 end
        return nil
    end
    local raw = data or label
    if type(raw) ~= "string" or not raw:find("[", 1, true) then return nil end
    local _, controls = raw:gsub('"ui_type"%s*:%s*"ChoiceCardPopup"', "")
    local _, answers = raw:gsub('"ref"%s*:%s*"[^"]-/BW_Button_%d+"', "")
    return controls, answers
end

function History.new()
    local rows, size = {}, 0
    local loaded, dirty, warned, nextWrite = false, false, false, 0
    local log = {}
    local sample

    local function append(line)
        rows[#rows+1], size, dirty = line, size + #line + 1, true
        while size > MAX_BYTES or #rows > MAX_RECORDS do
            size = size - #table.remove(rows, 1) - 1
        end
    end

    function log.receive(packet)
        if type(packet) ~= "string" or #packet > 12000 then return end
        for line in packet:gmatch("[^\n]+") do
            if valid(line) then
                append(line)
                if line:find(" event=protection_prompt_shown ",1,true) then
                    sample = {session=line:match(" session_id=([^ ]+)"), seq=line:match(" seq=(%d+)"), count=0}
                elseif line:find(" event=protection_prompt_response ",1,true)
                    or line:find(" event=protection_prompt_dismissed ",1,true) then sample=nil end
            end
        end
    end

    local function write()
        if not loaded then
            -- Never replace previous runs when a read fails temporarily.
            local old = loadHistory()
            if type(old) ~= "string" then return false end
            local pending = rows
            rows, size = {}, 0
            for line in old:gmatch("[^\r\n]+") do
                if valid(line) then append(line) end
            end
            for _, line in ipairs(pending) do append(line) end
            loaded = true
        end
        return inzoi.cli.execute("uimod.cfg_save" .. CFG .. ' value="' .. table.concat(rows, "\n") .. '\n"')
    end

    function log.flush(now)
        if now and sample and now ~= sample.last then
            local ok, controls, answers = pcall(choiceButtons)
            sample.count, sample.last = sample.count+1, now
            local when = os.date and os.date("!%Y-%m-%dT%H:%M:%SZ", now) or now
            append(when .. " event=protection_prompt_ui session_id=" .. (sample.session or "unknown")
                .. " shown_seq=" .. (sample.seq or "unknown") .. " controls=" .. tostring(ok and controls or "unknown")
                .. " answers=" .. tostring(ok and answers or "unknown"))
            if sample.count >= 3 or (ok and answers and answers >= 2) then sample=nil end
        end
        if not dirty or (now and now < nextWrite) then return end
        local ok, saved = pcall(write)
        nextWrite = (now or os.time()) + (ok and saved and 1 or 5)
        if ok and saved then dirty, warned = false, false
        elseif not warned then
            warned = true
            print("[SceneZOI Pregnancy] Could not update pregnancy_runtime/history.cfg. Will retry.")
        end
    end

    return log
end

return History
