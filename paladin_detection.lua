-- Passive Paladin-chain checkpoints, Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Exact current possession and fresh journal conditions only. No event success,
-- inferred route safety, reward-scene starts, outgoing finishes or ACKs. No XP/timers.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local M={rules={},root=940,dew=141,certificate=142,tasks=143,east=144,west=145,soul=146}
local function add(id,key,steps,reason,confirmation)
    local r={id=id,key=key,steps=steps,reason=reason,no_xp=true,journal_confirmation=confirmation}
    assert(Detection.register(r),'Invalid/duplicate Paladin-chain evidence rule')
    M.rules[id]=r;return r
end
add('pld-first-accepted-journal','80:10',{'accept'},'Your quest journal confirms acceptance.','accepted')
add('pld-root-inventory','80:10',{'root'},'A Revival Tree Root is in Inventory.')
-- Retired prospectively: completion precedes unchecked root consumption.
add('pld-second-accepted-journal','80:19',{'accept'},'Your quest journal confirms acceptance.','accepted')
add('pld-dew-owned','80:19',{'dew'},'Stalactite Dew is in Key Items.')
add('pld-second-completed-certificate','80:19',{'return'},'Your second test is complete, and you have the Squire Certificate.','completed')
add('pld-final-accepted-tasks','80:29',{'accept'},'Your final test is active, and you have the Book of Tasks.','accepted')
add('pld-east-owned','80:29',{'east-book'},'Book of the East is in Key Items.')
add('pld-west-owned','80:29',{'west-book'},'Book of the West is in Key Items.')
add('pld-soul-owned','80:29',{'well'},'Knight’s Soul is in Key Items.')
add('pld-completed-unlocked','80:29',{'return'},'Your quest journal confirms completion, and Paladin is unlocked.','completed')
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.journal={active={},completed={}};M.last_time=nil;M.inventory=nil end
M.reset()
function M.bind(c,owner)
    if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
    return Detection.bind(c,owner)
end
local function ready(c,state,ctx,now)
    if type(c)~='table' or type(state)~='table' or type(state.active)~='table' or type(state.completed)~='table' or type(state.saved)~='table' or type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or not integer(ctx.zone,1,511) or
        not state or state.owner~=ctx.owner or state.bound_config~=c or not integer(now,0,4102444800)then M.reset();return false end
    M.bind(c,ctx.owner)
    if M.zone~=ctx.zone or M.last_time and now<M.last_time then
        M.reset();M.config=c;M.owner=ctx.owner;M.zone=ctx.zone
    end
    M.last_time=now
    if Detection.ensure(c).mode[1]==0 then M.journal={active={},completed={}};M.inventory=nil;return false end
    return true
end
local function active(state,id)
    return M.journal.active[id]==true and M.journal.completed[id]==false and
        Journal.flag(state,'active',80,id)==true and Journal.flag(state,'completed',80,id)==false and not state.saved[80]
end
-- Fresh positive acceptance is independent of a missing/cached negative
-- completion section. Known completion still vetoes it; later stages keep active().
local function accepted(state,id)
    return M.journal.active[id]==true and M.journal.completed[id]~=true and
        Journal.flag(state,'active',80,id)==true and Journal.flag(state,'completed',80,id)~=true
end
local function completed(state,id)
    return M.journal.completed[id]==true and Journal.flag(state,'completed',80,id)==true and not state.saved[80]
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
-- Generation cache for this live session’s main Inventory only.
-- Only live main Inventory; coherent counter before/after, also on cache hits.
local function main_inventory(mem)
    local ok,counts=pcall(function()
        local inv=mem:GetInventory();local before=inv:GetContainerUpdateCounter()
        if not integer(before,0,4294967295)then return nil end
        local cap=inv:GetContainerCountMax(0);if not integer(cap,1,80)then return nil end
        local cached=M.inventory
        if cached and cached.counter==before and cached.capacity==cap then
            if inv:GetContainerUpdateCounter()~=before then return nil end
            return cached.counts
        end
        local out={}
        for slot=1,cap do
            local item=inv:GetContainerItem(0,slot)
            if item==nil then return nil end
            local id,n=item.Id,item.Count
            if not integer(id,0,65535) or not integer(n,0,65535)then return nil end
            if id>0 and n>0 then out[id]=(out[id] or 0)+n end
        end
        if inv:GetContainerUpdateCounter()~=before then return nil end
        M.inventory={counter=before,capacity=cap,counts=out}
        return out
    end)
    if not ok or not counts then M.inventory=nil;return nil end
    return counts
end
function M.incoming(c,state,event,core,ctx,now)
    if not event or (event.id~=0x056 and event.id~=0x00A and event.id~=0x00B)then return false end
    local e=Packet.read(event);if not e then M.reset();return false end
    if e.id==0x00A or e.id==0x00B then M.reset();return false end
    if not ready(c,state,ctx,now)then return false end
    if not self_identity(core,ctx)then M.reset();return false end
    if e.size~=40 then M.reset();return false end
    local section=u16(e.data,36);if section~=80 and section~=144 then return false end
    local kind=section==80 and 'active' or 'completed'
    local fresh=Journal.new();if not Journal.ingest(fresh,e)then M.reset();return false end
    for _,id in ipairs({10,19,29})do M.journal[kind][id]=Journal.flag(fresh,kind,80,id)end
    local changed=false
    local function mark(id)if observe(c,id,now,ctx.owner)then changed=true end end
    if accepted(state,10) or completed(state,10)then mark('pld-first-accepted-journal')end
    if accepted(state,19) or completed(state,19)then mark('pld-second-accepted-journal')end
    -- Completed first-test journal does not prove the subsequent confirmTrade succeeded.
    if not active(state,10)then M.inventory=nil end
    return changed
end
function M.refresh(c,state,core,ctx,now)
    if not ready(c,state,ctx,now)then return false end
    local self=self_identity(core,ctx);if not self then M.reset();return false end
    local changed=false
    local function mark(id)if observe(c,id,now,ctx.owner)then changed=true end end
    local function owns(id)
        local ok,owned=pcall(function()return self.player:HasKeyItem(id)end)
        return ok and owned==true
    end
    if active(state,10)then
        local counts=main_inventory(self.mem)
        if counts and (counts[M.root] or 0)>0 then mark('pld-root-inventory')end
    else M.inventory=nil end
    if active(state,19) and owns(M.dew)then mark('pld-dew-owned')end
    if completed(state,19) and owns(M.certificate)then mark('pld-second-completed-certificate')end
    if accepted(state,29) and owns(M.tasks)then mark('pld-final-accepted-tasks')end
    if active(state,29)then
        for _,entry in ipairs({{M.east,'pld-east-owned'},
            {M.west,'pld-west-owned'},{M.soul,'pld-soul-owned'}})do
            if owns(entry[1])then mark(entry[2])end
        end
    end
    if completed(state,29)then
        local mastery=require('mastery')
        -- The source grants Kite Shield before journal completion, then unlocks
        -- PLD. Require its fresh owner/config/zone-bound receipt as well.
        if mastery.ready(c,ctx) and mastery.job_unlocked(c,7)==true then mark('pld-completed-unlocked')end
    end
    return changed
end
return M
