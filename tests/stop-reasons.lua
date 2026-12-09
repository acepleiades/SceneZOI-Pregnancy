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

names.a, names.b = "민아", "Jaewoo"
local function noName() end
for _, language in ipairs({"en-us", "ko-kr", "de-de", "es-es", "fr-fr", "it-it", "ja-jp", "nl-nl", "pl-pl",
    "pt-br", "pt-pt", "ru-ru", "tr-tr", "zh-cn", "zh-tw"}) do
    local refused = Reasons.describe(language, false, "a", "b", find)
    local removed = Reasons.describe(language, true, "a", "b", find)
    for _, notice in ipairs({refused, removed}) do
        assert(not notice:find("{", 1, true) and notice:find(names.a, 1, true) and notice:find(names.b, 1, true), language)
    end
    assert(refused ~= removed, language)
    for _, manual in ipairs({false, true}) do
        local generic = Reasons.describe(language, manual, "a", "b", noName)
        assert(not generic:find("{", 1, true) and #generic > 0, language)
        if language ~= "en-us" then
            assert(generic ~= Reasons.describe("en-us", manual, "a", "b", noName), language)
            assert(Reasons.describe(language, manual, "a", "b", find) ~=
                Reasons.describe("en-us", manual, "a", "b", find), language)
        end
    end
end
for alias, language in pairs({en="en-us", ko="ko-kr", zh="zh-cn", ["zh-hans"]="zh-cn", ["zh-hant"]="zh-tw"}) do
    assert(Reasons.describe(alias, false, "a", "b", find) == Reasons.describe(language, false, "a", "b", find))
end
