-- SPDX-License-Identifier: GPL-3.0-only
local Profiles = require("SceneZOIPregnancy.ConversationProfiles")
local Key = require("SceneZOIPregnancy.ReceiptKey")
local windows = require("SceneZOIPregnancy.WindowReceipts").new()
local recipients = {}
local function person(id)
    local owner = {EntityTags={}}
    function owner.EntityTags:Num() return #self end
    function owner.EntityTags:Get(index) return self[index] end
    function owner:GetEntityId() return {Value=id} end
    function owner:AddTag(tag, minutes)
        assert(minutes==7*24*60)
        self.EntityTags[#self.EntityTags+1]={Value=tag:upper()}
    end
    function owner:HasTag(tag)
        for _, entry in ipairs(self.EntityTags) do if entry.Value:lower()==tag:lower() then return true end end
        return false
    end
    function owner:RemoveTag_WithLock(tag)
        for i, entry in ipairs(self.EntityTags) do
            if entry.Value:lower()==tag:lower() then table.remove(self.EntityTags,i); return end
        end
    end
    recipients[tostring(id)] = owner
    return owner
end
local target,other=person(202),person(203)
Profiles.findAdult=function(id) return recipients[id] end
inzoi={EB2EntityType={Character=1},getB2Manager=function()
    return {GetAllEntities=function() return recipients end}
end}
local row={instance_id="Host.A",session_id="s.B",actor_id="101",target_id="202",completion_index=4,
    event_index=7,exposed_at="638400000000000001",draw=0.05+2^-57,native_origin="autonomy",automated="target"}
assert(windows.stamp(row))
local tag=target.EntityTags[1].Value
other:AddTag(tag,10080)
target:AddTag("SceneZOIPregnancy_Window_bad0",10080)
target:AddTag("OtherModsTag",10080)
windows.reset()
local found=windows.read()
assert(#found==1 and found[1].status=="exposure_open")
for field,value in pairs(row) do assert(found[1][field]==value,field) end
assert(not Key.decode(Key.encode(row).."00") and not Key.decode("f"))
windows.cached({records=found})
assert(target:HasTag(tag))
found[1].status="prevented_by_dose"
windows.cached({records=found})
assert(not target:HasTag(tag) and target:HasTag("OtherModsTag") and other:HasTag(tag))
assert(#windows.read()==0)
