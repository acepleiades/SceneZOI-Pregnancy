-- SPDX-License-Identifier: GPL-3.0-only
local M = {}
-- Translators may move either placeholder. SceneZOI supplies the heading.
local translations = {
    ["en-us"] = {
        refused = "{leaver} ended the encounter after {partner} asked to keep the condom on.",
        removed = "{leaver} ended the encounter after {partner} removed the condom.",
        refused_generic = "The partners could not agree about keeping the condom on.",
        removed_generic = "One partner ended the encounter after the condom came off.",
    },
}

local function firstName(find, id)
    local ok, name = pcall(function() return find(id):GetFirstName() end)
    if ok and type(name) == "string" and not name:find("%c") and not name:find("[\226][\128][\168\169]") then
        name = name:match("^%s*(.-)%s*$")
        if #name > 0 and #name <= 160 then return name end
    end
end

function M.describe(language, manual, leaver, partner, find)
    local words = translations[language] or translations["en-us"]
    local kind = manual and "removed" or "refused"
    local names = {leaver=firstName(find, leaver), partner=firstName(find, partner)}
    if names.leaver and names.partner then
        local text = words[kind]:gsub("{(%a+)}", names)
        if #text <= 512 then return text end
    end
    return words[kind .. "_generic"]
end

return M
