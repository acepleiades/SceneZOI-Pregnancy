-- SPDX-License-Identifier: GPL-3.0-only
local Client = require("SceneZOIAddon.Client")

local CHECK_INTERVAL = 15
local RETRY_INTERVAL = 5

local Connection = {}

function Connection.new(addonId, events, report, onEvent, onReset, onCarrierTick, onSubscribed)
    local run

    local function request(state, operation, arguments)
        state.serial = state.serial + 1
        local id = operation .. "." .. state.serial
        state.pending = {id = id, operation = operation}
        state.client:request(state.owner, id, operation, arguments)
    end

    local function fail(state, code)
        state.verifiedHost, state.subscribedHost, state.features = nil, nil, nil
        state.exchanges, state.registering = {}, nil
        state.nextCheck = os.time() + RETRY_INTERVAL
        onReset()
        if state.lastError ~= code then
            state.lastError = code
            report("observer_waiting", {code = code})
        end
    end

    local function response(state, reply)
        local pending = state.pending
        if not pending or reply.request_id ~= pending.id then
            local callback = state.exchanges[reply.request_id]
            state.exchanges[reply.request_id] = nil
            if state == run and callback then callback(reply) end
            return
        end
        state.pending = nil
        if not reply.ok then
            fail(state, reply.code or "invalid_response")
            return
        end

        local result = reply.result
        if pending.operation == "get_version" then
            local features = type(result) == "table" and result.features
            if type(features) ~= "table" or not features.event_scopes or not features.participant_policies
                or type(features.events) ~= "number" or features.events < 2
                or type(reply.instance_id) ~= "string" or reply.instance_id == "" then
                fail(state, "unsupported_scenezoi_api")
                return
            end
            state.verifiedHost, state.features = reply.instance_id, features
            if not state.subscribedHost then
                report("observer_features", {instance_id=reply.instance_id, api=result.api_version,
                    framework_build=result.runtime_build, history_schema=1,
                    speech=features.session_speech, action_scope=features.participant_policy_action_scope,
                    pair_scope=features.participant_policy_pair_scope, pair_default=features.participant_policy_pair_default,
                    auto_rules=features.participant_auto_rules})
            end
            state.nextCheck = os.time() + CHECK_INTERVAL
        elseif type(result) == "table" and result.subscribed == true and result.scope == "all"
            and reply.instance_id == state.verifiedHost then
            state.subscribedHost = reply.instance_id
            state.lastError = nil
            report("observer_ready", {instance_id = reply.instance_id, scope = result.scope})
            if onSubscribed and type(result.session) == "table" then onSubscribed(result.session, reply.instance_id) end
        else
            fail(state, "subscription_not_confirmed")
        end
    end

    local function connect(owner, id, binding, now)
        local state = {
            owner = owner,
            entityId = id,
            binding = binding,
            lastTick = now,
            nextCheck = now,
            serial = 0,
            exchanges = {},
        }
        state.client = Client.new(addonId, {
            response = function(reply) response(state, reply) end,
            event = function(event, host)
                if state == run and host == state.subscribedHost then onEvent(event, host) end
            end,
            instance_changed = function()
                state.verifiedHost, state.subscribedHost, state.features = nil, nil, nil
                state.exchanges, state.registering = {}, nil
                state.nextCheck = os.time()
                onReset()
            end,
        })
        return state
    end

    local function findZoi(id)
        local manager = inzoi.getB2Manager("FB2EntityManager")
        return manager and manager:FindCharacter(id)
    end

    local M = {}

    function M.request(operation, arguments, callback)
        local state = run
        if not state or not state.subscribedHost then return false end
        if operation == "register_integration" then
            if state.client.integration then
                if callback then callback({ok = true}) end
                return true
            end
            if state.registering then
                if callback then state.registering[#state.registering + 1] = callback end
                return true
            end
            local waiting = callback and {callback} or {}
            state.registering = waiting
            callback = function(reply)
                state.registering = nil
                report("integration_registration", {ok=reply.ok, code=reply.code, instance_id=reply.instance_id})
                for _, listener in ipairs(waiting) do listener(reply) end
            end
        end
        state.serial = state.serial + 1
        local id = state.client.client_id .. "." .. state.serial
        state.exchanges[id] = callback
        state.client:request(state.owner, id, operation, arguments)
        return id
    end

    function M.supports(feature)
        return run and run.features and run.features[feature]
    end

    function M.registered()
        return run and run.client.integration ~= nil
    end

    function M.on_tick(self, component)
        local id = component:GetOwnerEntityId()
        if not id or id.Value <= 0 then return end
        if run then
            if run.entityId ~= id.Value then return end
        else
            local controlled = inzoi.FB2ControllerSystem.GetPossessEntityId()
            if not controlled or controlled.Value ~= id.Value then return end
        end

        local owner = findZoi(id)
        if not owner then return end
        local now = os.time()
        run = run or connect(owner, id.Value, self, now)
        run.owner, run.binding = owner, self
        run.client:tick(math.max(0, now - run.lastTick), owner)
        run.lastTick = now
        if onCarrierTick then onCarrierTick(id, now) end

        if run.pending then return end
        if run.verifiedHost and not run.subscribedHost then
            request(run, "subscribe", {scope = "all", events = events})
        elseif now >= run.nextCheck then
            request(run, "get_version", {})
        end
    end

    function M.on_lua_message(self, component, kind, content)
        if run and (kind == "SceneZOI.API.Response" or kind == "SceneZOI.API.Event") then
            -- The SDK filters by client ID even if the host changes the delivery carrier.
            run.client:on_message(kind, content)
        end
    end

    function M.on_end(self)
        if not run or run.binding ~= self then return end
        local previous = run
        run = nil
        onReset()
        if previous.subscribedHost or (previous.pending and previous.pending.operation == "subscribe") then
            request(previous, "unsubscribe", {})
        end
        return true
    end
    return M
end

return Connection
