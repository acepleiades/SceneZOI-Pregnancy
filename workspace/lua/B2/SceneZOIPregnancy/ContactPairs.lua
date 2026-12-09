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

function M.speechTasks(snapshot)
    local ids = {}
    for _, person in ipairs(snapshot.participants or {}) do
        if Client.task(snapshot, person.id, "excitement") then ids[#ids + 1] = person.id end
    end
    return ids
end

return M
