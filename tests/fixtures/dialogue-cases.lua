-- SPDX-License-Identifier: GPL-3.0-only
-- Inputs at the dialogue selector boundary. The same exchanges can be run
-- through SceneZOI's retail speech queue with two adult test participants.
local function scenario(name, motive, status, expected, options)
    local o = options or {}
    return {name=name, motive=motive, status=status, expected=expected, asker=o.asker or {},
        responder=o.responder or {}, result=o.result or {}, leave=o.leave, restore=o.restore}
end

return {
    scenario("shared_parenting", "conceive_now", "yes", {"ask_conceive","yes_conceive"},
        {result={responder_motive="conceive_now"}}),
    scenario("direct_parenting", "conceive_now", "yes", {"ask_conceive_direct","yes_reluctant"},
        {asker={traits={Arrogant=true}},result={hesitant=true}}),
    scenario("candid_parenting", "conceive_now", "yes", {"ask_conceive_candid","yes_love"},
        {asker={touched=true},responder={closeness=2,traits={Romantic=true}}}),
    scenario("sensation", "sensation", "yes", {"ask_sensation","yes"}),
    scenario("direct_sensation", "sensation", "yes", {"ask_sensation_direct","yes_eager"},
        {asker={traits={Adventurer=true},own_high=true},responder={positive=true,traits={Cooperator=true}}}),
    scenario("thrill", "thrill", "hesitate", {"ask_thrill","hesitate_worried"}, {responder={worried=true}}),
    scenario("direct_thrill", "thrill", "no", {"ask_thrill_direct","no","refusal_walkout"},
        {asker={traits={Cooperator=true},angry=true},leave="asker"}),
    scenario("closeness", "closeness", "yes", {"ask_closeness","yes_warm"}, {responder={traits={Helper=true}}}),
    scenario("direct_closeness", "closeness", "hesitate", {"ask_closeness_direct","hesitate_tired"},
        {asker={traits={Arrogant=true}},result={reason="fatigue"}}),
    scenario("candid_closeness", "closeness", "no", {"ask_closeness_candid","no_risk","refusal_reassure"},
        {asker={traits={Peacemaker=true},touched=true},result={reason="avoiding"}}),
    scenario("swept_up", "swept_up", "yes", {"ask_swept_up","yes_anxious"}, {responder={worried=true}}),
    scenario("direct_swept_up", "swept_up", "no", {"ask_swept_up_direct","no","refusal_accept"},
        {asker={traits={Adventurer=true},own_high=true}}),
    scenario("unknown_motive", nil, "hesitate", {"ask_remove","hesitate"}),
    scenario("player_is_asked", "conceive_now", "player_reply_required", {"ask_conceive"}),
    scenario("player_accepts", "conceive_now", "yes", {"yes_player"}, {result={player_answer=true,decision_origin="player"}}),
    scenario("manual_hesitation", nil, "hesitate", {"manual_remove","hesitate_manual"}, {result={decision_origin="player"}}),
    scenario("manual_refusal", nil, "no", {"manual_remove","no_manual"}, {result={decision_origin="player"}}),
    scenario("manual_walkout", nil, "no", {"manual_remove","no_manual_walkout"},
        {result={decision_origin="player"},responder={angry=true},leave="responder"}),
    scenario("after_oral_acceptance", nil, "yes", {"ask_after_oral","after_oral_continue"},
        {result={after_oral_removal=true,decision_origin="player"}}),
    scenario("after_oral_hesitation", nil, "hesitate", {"ask_after_oral","after_oral_restore"},
        {result={after_oral_removal=true,decision_origin="player"}}),
    scenario("after_oral_player_is_asked", nil, "player_reply_required", {"ask_after_oral"},
        {result={after_oral_removal=true}}),
    scenario("after_oral_player_accepts", nil, "yes", {"after_oral_continue"},
        {result={after_oral_removal=true,player_answer=true,decision_origin="player"}}),
    scenario("after_oral_player_declines", nil, "no", {"after_oral_restore"},
        {result={after_oral_removal=true,player_answer=true,decision_origin="player"}}),
    scenario("put_back_alone", nil, nil, {"manual_restore"}, {restore="alone"}),
    scenario("put_back_together", nil, nil, {"manual_restore","reassure"}, {restore="together"}),
}
