-- SPDX-License-Identifier: GPL-3.0-only
local PregnancyNews = require("SceneZOIPregnancy.PregnancyNews")
local TEST = "Toilet04_Use_CheckPregnant_Success"
local TELL = "Co_Pregnancy_NewLifeDiscovery_Friend"
local RECEIVER, PARTNER, TOILET, FRIEND = "101", "202", "303", "404"

local function fixture()
    local state = {
        pregnancy = {state="PregnancyTest", pregnant=true, visible=false, father_id=PARTNER, test_ready=true},
        heard = false,
        reports = {},
        now = 100,
    }
    local news = PregnancyNews.new({
        pregnancy = function(id) if id == RECEIVER then return state.pregnancy end end,
        disclosure = function(id) if id == PARTNER then return state.heard end end,
        report = function(kind, data) state.reports[#state.reports + 1] = {kind=kind, data=data} end,
    })
    function state.event(kind, bag, target, queue)
        news:onInteraction(kind, {entity_id=tonumber(RECEIVER), target_entity_id={Value=tonumber(target)},
            interaction_bag_id=bag, interaction_queue_id=queue}, state.now)
    end
    function state.reveal()
        state.pregnancy.state, state.pregnancy.visible, state.pregnancy.test_ready = "PregnancyEarly", true, false
    end
    return news, state
end

inzoi = {}
do
    local news, state = fixture()
    state.event("started", TELL, PARTNER, "6")
    state.reveal()
    state.event("finished", TELL, PARTNER, "6")
    news:tick(101)
    assert(#state.reports == 0, "A disclosure queued while pregnancy is hidden cannot reveal it")
end

do
    local news, state = fixture()
    state.reveal()
    state.event("started", TELL, PARTNER, 2)
    state.heard = {from=RECEIVER}
    news:onBuffAdded({entity_id=tonumber(FRIEND), buff_id="Pregnancy_HeardFromPartner"}, 101)
    assert(#state.reports == 0, "An unrelated recipient cannot confirm the partner's conversation")
    news:onBuffAdded({entity_id=tonumber(PARTNER), buff_id="Pregnancy_HeardFromPartner"}, 101)
    state.event("canceled", TELL, PARTNER, 2)
    assert(#state.reports == 1 and state.reports[1].kind == "pregnancy_disclosed",
        "The native notice arrived before the conversation was canceled")
end

do
    local news, state = fixture()
    state.reveal()
    state.event("started", TELL, PARTNER, 2)
    state.event("canceled", TELL, PARTNER, 2)
    state.heard = {from=RECEIVER}
    news:onBuffAdded({entity_id=tonumber(PARTNER), buff_id="Pregnancy_HeardFromPartner"}, 101)
    assert(#state.reports == 0, "Cancellation before delivery leaves no active disclosure")
end

do
    local news, state = fixture()
    state.reveal()
    state.event("started", TELL, PARTNER, 2)
    news:onBuffAdded({entity_id=tonumber(PARTNER), buff_id="Pregnancy_HeardFromPartner"}, 101)
    state.event("canceled", TELL, PARTNER, 2)
    assert(#state.reports == 0)
    state.heard = {from=RECEIVER}
    news:tick(102)
    assert(#state.reports == 1 and state.reports[1].kind == "pregnancy_disclosed")
end

do
    local news, state = fixture()
    state.event("finished", TEST, TOILET, 1)
    state.event("started", TEST, TOILET, 2)
    state.event("failed", TEST, TOILET, 2)
    state.event("finished", TEST, TOILET, 2)
    state.event("started", "Toilet04_Use_CheckPregnant_Fail", TOILET, 3)
    state.event("finished", "Toilet04_Use_CheckPregnant_Fail", TOILET, 3)
    news:tick(101)
    assert(#state.reports == 0)

    state.event("started", TEST, TOILET, 4)
    state.event("finished", TEST, TOILET, 3)
    state.event("finished", TEST, FRIEND, 4)
    news:tick(102)
    assert(#state.reports == 0)
    state.event("finished", TEST, TOILET, 4)
    assert(#state.reports == 0, "Finishing a stock action alone cannot prove a positive result")
    state.reveal()
    news:tick(103)
    news:tick(104)
    local report = state.reports[1]
    assert(#state.reports == 1 and report.kind == "pregnancy_discovered")
    assert(report.data.receiver_id == RECEIVER and report.data.partner_id == PARTNER and report.data.test_id == TEST)
end

do
    local news, state = fixture()
    state.reveal()
    state.event("started", TELL, FRIEND, 1)
    state.event("finished", TELL, FRIEND, 1)
    state.event("started", TELL, PARTNER, 2)
    state.event("finished", TELL, PARTNER, 2)
    state.heard = {from=FRIEND}
    news:tick(101)
    assert(#state.reports == 0, "A stock buff from another speaker is insufficient")
    state.heard = {from=RECEIVER}
    news:tick(102)
    state.event("finished", TELL, PARTNER, 2)
    news:tick(103)
    local report = state.reports[1]
    assert(#state.reports == 1 and report.kind == "pregnancy_disclosed")
    assert(report.data.receiver_id == RECEIVER and report.data.partner_id == PARTNER and report.data.interaction_id == TELL)
end

do
    local news, state = fixture()
    state.event("started", TEST, TOILET)
    state.event("finished", TEST, TOILET)
    state.reveal()
    state.pregnancy.father_id = FRIEND
    news:tick(101)
    assert(#state.reports == 0, "A different active pregnancy cannot confirm a pending action")
    news:close()
    state.pregnancy.father_id = PARTNER
    news:tick(102)
    assert(#state.reports == 0)
end
