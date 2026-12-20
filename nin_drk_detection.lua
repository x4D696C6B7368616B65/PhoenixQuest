-- Passive Ninja/Dark Knight checkpoints, Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Later reminders prove only prior conversations. Item possession never proves
-- personal leech credit or the hidden Chaosbringer kill counter. No XP/timers.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local drk_ferry
local PALBOROUGH,ZERUHN,FERRY_WINDOW=143,172,180
local M={rules={},ensetsu=17743909,port_bastok=236,coral=257,dagger=258,chaosbringer=16607}
local function add(id,key,steps,reason,confirmation)
    local r={id=id,key=key,steps=steps,reason=reason,no_xp=true,journal_confirmation=confirmation}
    assert(Detection.register(r),'Invalid/duplicate Ninja/DRK evidence rule')
    M.rules[id]=r;return r
end
add('nin-accepted-journal','88:60',{'accept'},'Your quest journal confirms acceptance.','accepted')
add('drk-accepted-journal','88:28',{'accept'},'Your quest journal confirms acceptance.','accepted')
M.events={
    [242]=add('nin-ensetsu-request','88:60',{'accept','kagetora'},'Ensetsu’s request confirms you spoke to Kagetora.'),
    [245]=add('nin-ensetsu-coral','88:60',{'accept','kagetora','ensetsu'},'Ensetsu’s reply confirms his earlier coral request.'),
    [243]=add('nin-ensetsu-norg','88:60',{'accept','kagetora','ensetsu','report'},'Ensetsu’s reminder confirms he sent you to Ryoma.'),
    [246]=add('nin-ensetsu-dagger','88:60',{'accept','kagetora','ensetsu','report'},'Ensetsu’s reply confirms the earlier Norg request.'),
}
add('nin-coral-owned','88:60',{'coral'},'Strangely Shaped Coral is in Key Items.')
add('nin-dagger-owned','88:60',{'ryoma'},'Sealed Dagger is in Key Items.')
add('drk-chaosbringer-inventory','88:28',{'sword'},'Chaosbringer is in Inventory.')
add('nin-completed-unlocked','88:60',{'return'},'Your quest journal confirms completion, and Ninja is unlocked.','completed')
add('drk-completed-unlocked','88:28',{'beadeaux'},'Your quest journal confirms completion, and Dark Knight is unlocked.','completed')
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.journal={active={},completed={}};M.last_time=nil;drk_ferry=nil end
M.reset()
function M.bind(c,owner)
    if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
    return Detection.bind(c,owner)
end
-- Keep only the owner-bound Palborough observation through the load. Never
-- retain an Inventory snapshot or claim that a scene awarded an item.
function M.suspend(c,state,now)
    local keep=drk_ferry
    if keep and (keep.config~=c or keep.state~=state or state.owner~=keep.owner or
        state.bound_config~=c or not integer(now,keep.at,keep.at+FERRY_WINDOW) or
        Journal.flag(state,'completed',88,28)==true or Detection.ensure(c).mode[1]==0)then keep=nil end
    M.reset()
    drk_ferry=keep
    return false
end
local function ready(c,state,ctx,now)
    if type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or not integer(ctx.zone,1,511) or
        not state or state.owner~=ctx.owner or state.bound_config~=c or not integer(now,0,4102444800)then M.reset();return false end
    if drk_ferry and (drk_ferry.config~=c or drk_ferry.owner~=ctx.owner or drk_ferry.state~=state or
        (ctx.zone~=PALBOROUGH and ctx.zone~=ZERUHN) or not integer(now,drk_ferry.at,drk_ferry.at+FERRY_WINDOW))then drk_ferry=nil end
    if M.config==nil and drk_ferry then M.config=c;M.owner=ctx.owner end
    M.bind(c,ctx.owner)
    if M.zone~=ctx.zone or M.last_time and now<M.last_time then
        if M.last_time and now<M.last_time then M.reset()else M.suspend(c,state,now)end
        M.config=c;M.owner=ctx.owner;M.zone=ctx.zone
    end
    M.last_time=now
    if Detection.ensure(c).mode[1]==0 then M.journal={active={},completed={}};drk_ferry=nil;return false end
    return true
end
local function active(state,id)
    return M.journal.active[id]==true and M.journal.completed[id]==false and
        Journal.flag(state,'active',88,id)==true and Journal.flag(state,'completed',88,id)==false and not state.saved[88]
end
-- Fresh positive acceptance is independent of a missing/cached negative
-- completion section. Known completion still vetoes it; later stages keep active().
local function accepted(state,id)
    return M.journal.active[id]==true and M.journal.completed[id]~=true and
        Journal.flag(state,'active',88,id)==true and Journal.flag(state,'completed',88,id)~=true
end
local function completed(state,id)
    return M.journal.completed[id]==true and Journal.flag(state,'completed',88,id)==true and not state.saved[88]
end
local function self_identity(core,ctx)
    local ok,result=pcall(function()
        local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(name)~='string' or not integer(id,1,4294967295) or tostring(id)..':'..name~=ctx.owner or zone~=ctx.zone or
            p:GetIsZoning()~=0 or not integer(p:GetMainJobLevel(),1,99)then return nil end
        return {player=p,mem=mem}
    end)
    return ok and result or nil
end
local function observe(c,id,now,owner)return Detection.observe(c,M.rules[id],now,owner)end
local function live_chaosbringer(self,ctx,counts,generation)
    local stamp=type(counts)=='table' and counts._holdings_context
    if type(stamp)~='table' or stamp.owner~=ctx.owner or stamp.zone~=ctx.zone or
        type(counts._main)~='table' or not integer(counts._main[M.chaosbringer],1,80) or
        not integer(generation,0,4294967295)then return false end
    local ok,current=pcall(function()return self.mem:GetInventory():GetContainerUpdateCounter()end)
    return ok and current==generation
end
function M.incoming(c,state,event,core,ctx,now)
    if not event or (event.id~=0x032 and event.id~=0x034 and event.id~=0x056 and event.id~=0x00A and event.id~=0x00B)then return false end
    local e=Packet.read(event);if not e then M.reset();return false end
    if e.id==0x00A or e.id==0x00B then return M.suspend(c,state,now) end
    if not ready(c,state,ctx,now)then return false end
    if not self_identity(core,ctx)then M.reset();return false end
    if e.id==0x056 then
        if e.size~=40 then return false end
        local section=u16(e.data,36);if section~=88 and section~=152 then return false end
        local kind=section==88 and 'active' or 'completed'
        local fresh=Journal.new();if not Journal.ingest(fresh,e)then return false end
        local changed=false
        for _,id in ipairs({60,28})do
            M.journal[kind][id]=Journal.flag(fresh,kind,88,id)
            if (accepted(state,id) or completed(state,id)) and observe(c,id==60 and 'nin-accepted-journal' or 'drk-accepted-journal',now,ctx.owner)then changed=true end
        end
        if kind=='active' and M.journal.active[28]~=true or kind=='completed' and M.journal.completed[28]==true then drk_ferry=nil end
        return changed
    end
    if ctx.zone~=M.port_bastok or not active(state,60)then return false end
    local plain=e.id==0x032;if e.size~=(plain and 20 or 52)then return false end
    local s=e.data;local o=plain and 8 or 40
    if u32(s,4)~=M.ensetsu or u16(s,o)~=M.ensetsu%4096 or u16(s,o+2)~=M.port_bastok or
        u16(s,o+6)~=(plain and 0 or 8) or u16(s,o+8)~=M.port_bastok or u16(s,o+10)~=0 then return false end
    local csid=u16(s,o+4);local rule=M.events[csid];if not rule then return false end
    if csid==246 and plain then return false end
    if not plain then for n=0,7 do if u32(s,8+n*4)~=(n==0 and csid==246 and M.dagger or 0)then return false end end end
    return Detection.observe(c,rule,now,ctx.owner)
end
function M.refresh(c,state,core,ctx,now,counts,generation)
    if not ready(c,state,ctx,now)then return false end
    local self=self_identity(core,ctx);if not self then M.reset();return false end
    local changed=false
    local function mark(id)if observe(c,id,now,ctx.owner)then changed=true end end
    if active(state,60)then
        for _,entry in ipairs({{M.coral,'nin-coral-owned'},{M.dagger,'nin-dagger-owned'}})do
            local ok,owned=pcall(function()return self.player:HasKeyItem(entry[1])end)
            if ok and owned==true then mark(entry[2])end
        end
    end
    local drk_active=Journal.flag(state,'active',88,28)
    local drk_complete=Journal.flag(state,'completed',88,28)
    if drk_complete==true or drk_active==false then
        drk_ferry=nil
    elseif ctx.zone==PALBOROUGH and drk_active==true then
        drk_ferry={config=c,state=state,owner=ctx.owner,at=now}
    end
    -- Receiving the sword can predate loading PQ. A zone/reload can clear
    -- the transient active journal without clearing a verified acceptance.
    -- Reconcile only this receipt from the same character's current Inventory.
    -- Never turn an old completion into an active quest or infer any kills.
    if drk_complete~=true and drk_active~=false and
        live_chaosbringer(self,ctx,counts,generation) then
        local ferry=ctx.zone==ZERUHN and drk_ferry~=nil
        local known_accept=drk_active==nil and not ferry and
            Detection.applied_no_xp(c,'88:28','accept','drk-accepted-journal')
        if drk_active==true or ferry or known_accept then
            if not known_accept then mark('drk-accepted-journal') end
            mark('drk-chaosbringer-inventory')
            drk_ferry=nil
        end
    end
    local mastery=require('mastery')
    if completed(state,60) or completed(state,28)then
        if mastery.ready(c,ctx)then
            if completed(state,60) and mastery.job_unlocked(c,13)==true then mark('nin-completed-unlocked')end
            if completed(state,28) and mastery.job_unlocked(c,8)==true then mark('drk-completed-unlocked')end
        end
    end
    return changed
end
return M
