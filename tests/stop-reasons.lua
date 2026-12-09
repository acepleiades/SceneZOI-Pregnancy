-- SPDX-License-Identifier: GPL-3.0-only
local Reasons = require("SceneZOIPregnancy.StopReasons")
local names = {a=" Minah ", b="Jaewoo"}
local function find(id) return {GetFirstName=function() return names[id] end} end
assert(Reasons.describe("en-us", true, "a", "b", find) ==
    "Minah ended the encounter after Jaewoo removed the condom.")
assert(Reasons.describe("unknown", false, "b", "a", find) ==
    "Jaewoo ended the encounter after Minah asked to keep the condom on.")
for _, name in ipairs({"", "   ", "bad\nname", "bad\u{2028}name", string.rep("x",161)}) do
    names.b = name
    assert(Reasons.describe("en-us", true, "a", "b", find) == "One partner ended the encounter after the condom came off.")
end
names.b = "100% {leaver}"
assert(Reasons.describe("en-us", false, "a", "b", find):find(names.b, 1, true))
