-- SPDX-License-Identifier: GPL-3.0-only
local Json = require("SceneZOIAddon.Json")
local Pregnancy = require("Components.SceneZOIPregnancy")

local now = 100
local controlled = 101
local sends, finishes = {}, {}
local originalTime, originalPrint, originalInzoi = os.time, print, inzoi
os.time = function() return now end
print = function(line)
    local data = line:match("^%[SceneZOI Pregnancy%] finish_observed (.+)$")
    if data then finishes[#finishes + 1] = Json.decode(data) end
end

local function carrier(id)
    local nativeId = { Value = id }
    return {
        GetOwnerEntityId = function() return nativeId end,
        GetEntityId = function() return nativeId end,
    }
end

local original, other = carrier(101), carrier(202)
local originalBinding, otherBinding = {}, {}
local carriers = { [101] = original, [202] = other }
local managers = {
    FB2EntityManager = {
        FindCharacter = function(_, id)
            return carriers[id.Value]
        end,
    },
}
inzoi = {
    FB2ControllerSystem = { GetPossessEntityId = function() return { Value = controlled } end },
    getB2Manager = function(name) return managers[name] end,
    message = {
        send_to_client = function(id, channel, payload)
            sends[#sends + 1] = { id = id.Value, channel = channel, request = Json.decode(payload) }
        end,
    },
}

local function checkSend(count, operation, instance, senderId)
    assert(#sends == count, "expected " .. count .. " total requests, got " .. #sends)
    local sent = sends[count]
    local request = sent.request
    assert(sent.id == (senderId or 101) and sent.channel == "SceneZOI.API.Request", "wrong transport")
    assert(request.operation == operation, "expected operation " .. operation .. ", got " .. request.operation)
    assert(request.expected_instance_id == instance, "wrong expected host")
    assert(request.api_version == 1 and request.addon_id == "scenezoi.pregnancy", "wrong client identity")
    return request
end

local function deliver(kind, request, host, message)
    message.api_version = request.api_version
    message.addon_id = request.addon_id
    message.client_id = request.client_id
    message.instance_id = host
    -- The host may deliver the SDK reply through another native carrier.
    Pregnancy.on_lua_message(otherBinding, other, kind, Json.encode(message))
end

local function reply(request, host, code, result)
    deliver("SceneZOI.API.Response", request, host, {
        request_id = request.request_id, ok = code == "ok", code = code, result = result,
    })
end

local function finish(request, host)
    deliver("SceneZOI.API.Event", request, host, {
        event = {
            name = "task_completed", session_id = "session.1", node_id = "hzoi.standing_rear",
            phase = "playing", node_kind = "loop", event_cursor = 2, event_index = 2,
            scene_identity = {owner = "hzoi", fingerprint = "fnv1a64:f4c5b6159b98f2e0"},
            participant_id = "101",
            task = { id = "excitement", completed = true, completion_index = 1, completion_event = "orgasm" },
            participants = { { role = "actor", id = "101" }, { role = "target", id = "202" } },
            actions = { { type = "vaginal_sex", actor = "actor", target = "target" } },
            participant_policies = { ["barrier_protection.external"] = { participants = { ["101"] = { on = false } } } },
        },
    })
end

local VERSION = {features = {event_scopes = true, participant_policies = true, events = 2}}
local SUBSCRIBED = {subscribed = true, scope = "all", event_cursor = 1}
local HOST_A, HOST_B = "test.host_a", "test.host_b"

Pregnancy.on_tick(otherBinding, other)
assert(#sends == 0, "uncontrolled actor created an observer")
Pregnancy.on_tick(originalBinding, original)
local initial = checkSend(1, "get_version")
reply(initial, HOST_A, "ok", VERSION)

Pregnancy.on_tick(originalBinding, original)
local subscribe = checkSend(2, "subscribe", HOST_A)
assert(subscribe.arguments.scope == "all")
local subscribedNames = {}
for _, name in ipairs(subscribe.arguments.events) do subscribedNames[name] = true end
assert(subscribedNames.task_completed and subscribedNames.session_ended and subscribedNames.addon_control_changed)
assert(not subscribedNames.panel_action_clicked, "The add-on only observes committed policy changes")
reply(subscribe, HOST_A, "ok", SUBSCRIBED)
finish(subscribe, HOST_A)
finish(subscribe, HOST_A)
assert(#finishes == 1 and finishes[1].status == "unprotected_candidate", "finish was lost or repeated")

now = now + 30
controlled = 202
Pregnancy.on_tick(otherBinding, other)
assert(#sends == 2, "switching possession started a second connection")
Pregnancy.on_tick(originalBinding, original)
local heartbeat = checkSend(3, "get_version", HOST_A)
reply(heartbeat, HOST_B, "host_changed")
Pregnancy.on_tick(originalBinding, original)
assert(#sends == 3, "host error did not honor retry interval")

now = now + 5
Pregnancy.on_tick(originalBinding, original)
local renegotiate = checkSend(4, "get_version", HOST_B)
reply(renegotiate, HOST_B, "ok", VERSION)
Pregnancy.on_tick(originalBinding, original)
local resubscribe = checkSend(5, "subscribe", HOST_B)
reply(resubscribe, HOST_B, "ok", SUBSCRIBED)
finish(resubscribe, HOST_B)
assert(#finishes == 2 and finishes[2].instance_id == HOST_B, "host changed without restoring observation")

Pregnancy.on_end(otherBinding)
assert(#sends == 5, "unrelated component unsubscribed the observer")
Pregnancy.on_end(originalBinding)
checkSend(6, "unsubscribe", HOST_B)
Pregnancy.on_tick(otherBinding, other)
local reconnected = checkSend(7, "get_version", nil, 202)
assert(reconnected.client_id ~= initial.client_id, "new carrier reused an old client identity")

os.time, print, inzoi = originalTime, originalPrint, originalInzoi
print("Pregnancy observer connection tests passed")
