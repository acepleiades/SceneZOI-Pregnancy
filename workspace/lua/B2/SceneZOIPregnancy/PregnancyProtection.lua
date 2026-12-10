-- SPDX-License-Identifier: GPL-3.0-only
local Protection = {}
local POLICY = "barrier_protection.external"
local CHANGE_TIMEOUT = 5

function Protection.new(options)
    local sessions = {}
    local self = {}

    local function refresh(state, snapshot)
        if snapshot.phase ~= "playing" or type(snapshot.revision) ~= "number" then return end
        local policy = (snapshot.participant_policies or {})[POLICY]
        if not policy or not policy.participants or not snapshot.participants then return end
        local authorized
        for _, delegate in ipairs(policy.delegates or {}) do
            if delegate == options.addonId then authorized = true; break end
        end
        if not authorized then return end

        local pending = state.pending
        if pending then
            local wearer = policy.participants[pending.wearer]
            local receipt = wearer and wearer.pair_defaults and wearer.pair_defaults[pending.partner]
            if receipt and receipt.mode == "off" and receipt.change and receipt.change.addon_id == options.addonId
                and receipt.change.request_id == pending.requestId then
                state.pending = nil
                options.report("known_pregnancy_protection_default", {
                    session_id=state.id, wearer_id=pending.wearer, partner_id=pending.partner,
                })
            elseif options.now() < pending.untilTime then
                return
            else
                state.pending = nil
            end
        end

        state.needed = false
        -- A choice may be recorded on a lead-in without affecting its attachment.
        -- SceneZOI resolves the default only for the wearer's actual policy contacts.
        for _, partner in ipairs(snapshot.participants) do
            if state.known[partner.id] or options.pregnancyKnown(partner.id) then
                state.known[partner.id] = true
                for _, wearer in ipairs(snapshot.participants) do
                    local row = policy.participants[wearer.id]
                    if wearer.id ~= partner.id and row and type(row.policy_revision) == "number"
                        and type(row.on) == "boolean" and type(row.auto) == "boolean"
                        and not (row.pair_defaults and row.pair_defaults[partner.id]) then
                        state.needed = true
                        if not options.registered() then
                            if not state.registering then
                                state.registering = true
                                if not options.request("register_integration", {
                                    capabilities={"attachments","tasks","interrupt","presentation"},
                                }, function() state.registering = false end) then state.registering = false end
                            end
                            return
                        end
                        if snapshot.game_scale == 0 then return end
                        local write = {wearer=wearer.id, partner=partner.id, untilTime=options.now() + CHANGE_TIMEOUT}
                        state.pending = write
                        local requested = options.request("set_participant_policy", {
                            session_id=state.id, policy_id=POLICY, participant_id=wearer.id, mode="off",
                            scope={other_id=partner.id, default=true}, expected_revision=snapshot.revision,
                            expected_policy_revision=row.policy_revision, expected_on=row.on, expected_auto=row.auto,
                        }, function(reply)
                            if state.pending == write and not reply.ok then state.pending = nil end
                        end)
                        write.requestId = requested
                        if not requested and state.pending == write then state.pending = nil end
                        return
                    end
                end
            end
        end
    end

    function self:onEvent(snapshot, host)
        local id = snapshot.session_id or snapshot.id
        if type(id) ~= "string" then return end
        if snapshot.name == "session_ending" or snapshot.name == "session_ended" then
            sessions[id] = nil
            return
        end
        if not options.supports() or snapshot.phase ~= "playing" then return end
        local state = sessions[id]
        if not state then
            state = {id=id, host=host, known={}}
            sessions[id] = state
        end
        if state.host == host then refresh(state, snapshot) end
    end

    function self:tick(now)
        for id, state in pairs(sessions) do
            if (state.needed or state.pending) and not state.polling and now ~= state.polledAt then
                state.polledAt, state.polling = now, true
                if not options.request("get_session", {session_id=id}, function(reply)
                    if sessions[id] ~= state then return end
                    state.polling = false
                    if not reply.ok and reply.code == "session_not_found" then
                        sessions[id] = nil
                        return
                    end
                    local snapshot = reply.ok and reply.instance_id == state.host and reply.result and reply.result.session
                    if snapshot and (snapshot.session_id or snapshot.id) == id then refresh(state, snapshot) end
                end) then state.polling = false end
            end
        end
    end

    function self:reset()
        sessions = {}
    end

    return self
end

return Protection
