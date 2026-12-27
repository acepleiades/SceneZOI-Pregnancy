-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")
local M = {}

-- SceneZOI's actor and target are anatomical roles. The optional performer
-- identifies who leads the animation and can also be the target.
function M.contacts(snapshot)
    local targets, ambiguous = {}, {}
    for _, action in ipairs(Client.actions(snapshot)) do
        local actor, target = action.actor, action.target
        if actor and action.type == "vaginal_sex" then
            if not target or actor == target or (targets[actor] and targets[actor] ~= target) then
                ambiguous[actor] = true
            else
                targets[actor] = target
            end
        elseif actor and action.type == "anal_sex" then
            ambiguous[actor] = true
        end
    end
    for actor in pairs(ambiguous) do targets[actor] = nil end
    return targets, ambiguous
end

function M.key(actor, target)
    return actor .. ":" .. target
end

-- These facts belong to this particular wearer, partner and action. They
-- survive a manual choice or a different rule winning the protection vote.
function M.vaginalAuto(row, target)
    local partners = row and row.auto_by_partner
    local actions = type(partners) == "table" and partners[target]
    local entry = type(actions) == "table" and actions.vaginal_sex
    if type(entry) == "table" then return entry end
end

function M.infertile(row, target)
    local entry = M.vaginalAuto(row, target)
    return entry and type(entry.flags) == "table" and entry.flags["scenezoi.pregnancy.infertile"] == true
end

-- For these barrier actions the wearer is the target of the animation metadata.
local oral = {fellatio=true, deep_throating=true, penile_licking=true}

function M.nonCoitalBarrierContacts(snapshot)
    local contacts, conflicts, seen = {}, {}, {}
    for _, action in ipairs(Client.actions(snapshot)) do
        local kind = action.type
        if oral[kind] or kind == "anal_sex" or kind == "vaginal_sex" then
            local wearer, partner = action.actor, action.target
            if oral[kind] then wearer, partner = partner, wearer end
            if wearer then
                if kind ~= "vaginal_sex" then seen[wearer] = true end
                local old = contacts[wearer]
                if kind == "vaginal_sex" or not partner or wearer == partner or old and old.target ~= partner then
                    conflicts[wearer] = true
                elseif not old then
                    contacts[wearer] = {target=partner, action=kind}
                end
            end
        end
    end
    for wearer in pairs(conflicts) do contacts[wearer] = nil end
    return contacts, conflicts, seen
end

function M.speechTasks(snapshot)
    local ids = {}
    for _, person in ipairs(snapshot.participants or {}) do
        if Client.task(snapshot, person.id, "excitement") then ids[#ids + 1] = person.id end
    end
    return ids
end

return M
