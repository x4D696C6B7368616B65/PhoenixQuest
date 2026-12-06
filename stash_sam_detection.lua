-- Passive Stash/SAM conditions, Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Historical/current-state observations never award activity XP or start timers.
-- Inventory possession does not claim personal NM kills; route/door stages stay manual.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local M={rules={},qm=17273394,treant_zone=121}
local function add(id,key,steps,reason,confirmation)
    local r={id=id,key=key,steps=steps,reason=reason,no_xp=true,journal_confirmation=confirmation}
    assert(Detection.register(r),'Invalid/duplicate Stash/SAM evidence rule')
    M.rules[id]=r;return r
end
add('stash-active-journal','120:136',{'accept'},'The quest journal confirms The Sahagin’s Stash is accepted.','accepted')
add('stash-statue-owned','120:136',{'collect-statue'},'Sea Serpent Statue is in Key Items.')
add('stash-norg-statue','120:136',{'return-norg'},'You are in Norg with Sea Serpent Statue.')
add('stash-completed-journal','120:136',{'turn-in'},'The completed quest journal confirms the scroll reward was received.','completed')
add('sam-active-journal','120:129',{'accept'},'The quest journal confirms Forge Your Destiny is accepted.','accepted')
add('sam-supplies-inventory','120:129',{'supplies'},'Oriental Steel and Sacred Sprig are in Inventory.')
add('sam-hatchet-inventory','120:129',{'hatchet-prep'},'A Hatchet is in main Inventory for Guardian Treant preparation.')
add('sam-completed-unlocked','120:129',{'reward'},'The quest journal confirms Mumeito was received, and Samurai is unlocked.','completed')
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
-- Inventory authority is private and separate from shared Stash/reward receipts.
local raw,equal=rawget,rawequal
local session_ticket,receipt_ticket,operation_ticket={},{},{}
local inventory_receipts={}
-- Stash KI authority is independent of Inventory and of exported carry bytes.
local stash_receipt,stash_operation={},{}
local stash_receipts,stash_carry={},nil
-- An authenticated, live scan may guide Next without changing any checkpoint.
-- This frame-local sample has no saved representation and no additional KI read.
local stash_navigation
local function revoke_stash()
    stash_receipt={};stash_operation={};stash_receipts={};stash_carry=nil;stash_navigation=nil
end
local function stash_handle()
    return {session=session_ticket,receipt=stash_receipt,operation=stash_operation}
end
local function stash_current(h)
    return h and equal(h.session,session_ticket) and equal(h.receipt,stash_receipt) and equal(h.operation,stash_operation)
end
local function revoke_inventory()
    receipt_ticket={};operation_ticket={};inventory_receipts={};M.inventory=nil
end
local function reset_state()
    session_ticket={};revoke_inventory();revoke_stash()
    M.config=nil;M.owner=nil;M.zone=nil;M.journal={active={},completed={}};M.pending=nil;M.last_out=nil;M.last_time=nil;M.stash_incomplete=nil
end
local function current(h)
    return not h or equal(h.session,session_ticket) and equal(h.receipt,receipt_ticket)
end
local function reset_expected(h)
    if not current(h)then return false end
    local sh=h and h.stash
    local advance=stash_current(sh)
    reset_state()
    if advance then sh.session=session_ticket;sh.receipt=stash_receipt;sh.operation=stash_operation end
    -- Advance only through this exact callback-free reset, never after native work.
    if h then h.session=session_ticket;h.receipt=receipt_ticket end
    return true
end
function M.reset()reset_state()end
M.reset()
local function bind(c,owner,h)
    if not current(h)then return false end
    if not equal(M.config,c) or M.owner~=owner then
        if not reset_expected(h)then return false end
        M.config=c;M.owner=owner
    end
    local changed=Detection.bind(c,owner)
    return current(h),changed
end
function M.bind(c,owner)local _,changed=bind(c,owner);return changed end
local suspend
local function ready(c,state,ctx,now,core,h)
    if not current(h)then return false end
    if type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or
        not integer(ctx.zone,1,511) or not state or state.owner~=ctx.owner or state.bound_config~=c or
        not integer(now,0,4102444800) then reset_expected(h);return false end
    if not bind(c,ctx.owner,h)then return false end
    if M.last_time and now<M.last_time then
        if not reset_expected(h)then return false end
        M.config=c;M.owner=ctx.owner;M.zone=ctx.zone
    elseif M.zone~=ctx.zone then
        local _,live=suspend(c,state,core,nil,now,h)
        if not live or not current(h)then return false end
        M.config=c;M.owner=ctx.owner;M.zone=ctx.zone
    end
    if not current(h)then return false end
    M.last_time=now
    local mode=Detection.ensure(c).mode[1]
    if not current(h)then return false end
    if mode==0 then revoke_inventory();revoke_stash();M.journal={active={},completed={}};M.pending=nil;M.last_out=nil;M.stash_incomplete=nil;return false end
    if M.pending and (now<M.pending.at or now-M.pending.at>10)then M.pending=nil end
    return true
end
local function active(state,id)
    return M.journal.active[id]==true and M.journal.completed[id]==false and
        Journal.flag(state,'active',120,id)==true and Journal.flag(state,'completed',120,id)==false and not state.saved[120]
end
-- Fresh positive acceptance is independent of a missing/cached negative
-- completion section. Known completion still vetoes it; later stages keep active().
local function accepted(state,id)
    return M.journal.active[id]==true and M.journal.completed[id]~=true and
        Journal.flag(state,'active',120,id)==true and Journal.flag(state,'completed',120,id)~=true
end
local function completed(state,id)
    return M.journal.completed[id]==true and Journal.flag(state,'completed',120,id)==true and not state.saved[120]
end
local function self_identity(core,ctx,need_index)
    local ok,result=pcall(function()
        local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(name)~='string' or not integer(id,1,4294967295) or tostring(id)..':'..name~=ctx.owner or zone~=ctx.zone or
            p:GetIsZoning()~=0 or not integer(p:GetMainJobLevel(),1,99)then return nil end
        local r={id=id,player=p,mem=mem}
        if need_index then
            r.index=party:GetMemberTargetIndex(0)
            if not integer(r.index,1,2047) or mem:GetEntity():GetServerId(r.index)~=id then return nil end
        end
        return r
    end)
    return ok and result or nil
end
local function field(t,k)if type(t)=='table'then return raw(t,k)end end
local function stash_snapshot(c,state,ctx)
    local h=stash_handle();h.config=c;h.state=state;h.fields={}
    h.owner=ctx and ctx.owner;h.zone=ctx and ctx.zone
    local function keep(t,k)h.fields[#h.fields+1]={t,k,field(t,k)};return field(t,k)end
    keep(M,'config');keep(M,'owner');keep(M,'zone');keep(M,'last_time')
    local j=keep(M,'journal');local a=keep(j,'active');local d=keep(j,'completed');keep(a,136);keep(d,136)
    keep(state,'owner');keep(state,'bound_config')
    for _,kind in ipairs({'active','completed','saved'})do local v=keep(state,kind);keep(v,120)end
    local rank=keep(c,'mog_rank');keep(rank,'owner')
    local q=keep(c,'step_detection');local mode=keep(q,'mode');keep(mode,1)
    local carry=keep(M,'stash_incomplete');keep(carry,'owner');keep(carry,'config')
    h.carry=stash_carry;h.active=stash_receipts.active;h.completed=stash_receipts.completed
    return h
end
local function stash_valid(h)
    if not stash_current(h) or not equal(h.carry,stash_carry) or h.active~=stash_receipts.active or h.completed~=stash_receipts.completed then return false end
    for _,v in ipairs(h.fields)do if not equal(field(v[1],v[2]),v[3])then return false end end
    return true
end
local function carried(c,owner)
    return stash_carry and equal(stash_carry.public,field(M,'stash_incomplete'))
        and equal(stash_carry.config,c) and stash_carry.owner==owner
        and field(stash_carry.public,'owner')==owner and equal(field(stash_carry.public,'config'),c)
end
local function stash_eligible(h)
    if not stash_valid(h) or not equal(field(M,'config'),h.config) or field(M,'owner')~=h.owner or field(M,'zone')~=h.zone
        or not equal(field(h.state,'bound_config'),h.config) or field(h.state,'owner')~=h.owner
        or field(field(h.config,'mog_rank'),'owner')~=h.owner then return false end
    local mode=field(field(field(h.config,'step_detection'),'mode'),1)
    if mode~=1 and mode~=2 then return false end
    local j=field(M,'journal')
    if stash_receipts.active~=true or field(field(j,'active'),136)~=true or field(field(h.state,'saved'),120) then return false end
    if not (stash_receipts.completed==false and field(field(j,'completed'),136)==false or carried(h.config,h.owner))then return false end
    local a,d=field(field(h.state,'active'),120),field(field(h.state,'completed'),120)
    return type(a)=='string' and #a>=18 and type(d)=='string' and #d>=18
        and a:byte(18)%2==1 and d:byte(18)%2==0
end
-- Read-only; use the exact observer fence, not public carry fields or history.
function M.navigation_zone(c,state,now)
    local sample=stash_navigation
    if not sample or not equal(sample.fence.config,c) or not equal(sample.fence.state,state)
        or not integer(now,0,4102444800) or now<sample.at or now-sample.at>2
        or not stash_eligible(sample.fence)then return nil end
    return sample.fence.zone
end
-- Carry only an authenticated Stash incomplete receipt across ordinary zoning.
-- Destination still needs a NEW active receipt and current owner-bound KI reads.
-- SAM receipts, inventory generations and request/reply state are never carried.
suspend=function(c,state,core,settings,now,h)
    if not current(h)then return false,false end
    local fence=stash_snapshot(c,state)
    local shared_session,shared_receipt,shared_operation=session_ticket,receipt_ticket,operation_ticket
    local function transition_current()
        return current(h) and equal(shared_session,session_ticket) and equal(shared_receipt,receipt_ticket)
            and equal(shared_operation,operation_ticket) and stash_valid(fence)
    end
    local keep=carried(c,M.owner) and M.stash_incomplete or nil
    local ok,owner=pcall(function()
        local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        local zoning=p:GetIsZoning()
        if type(name)~='string' or not integer(id,1,4294967295) or not integer(zone,1,511) or
            not integer(p:GetMainJobLevel(),1,99) or (zoning~=0 and zoning~=1)then return nil end
        return tostring(id)..':'..name
    end)
    if not transition_current()then return false,false end
    if not ok or type(owner)~='string' or M.config~=c or M.owner~=owner or
        type(state)~='table' or state.owner~=owner or state.bound_config~=c or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or
        not integer(now,0,4102444800) or M.last_time and now<M.last_time then
        local live=reset_expected(h);return false,live
    end
    local mode=Detection.ensure(c).mode[1]
    if not transition_current()then return false,false end
    if mode==0 or Journal.flag(state,'completed',120,136)~=false or state.saved[120] or
        Journal.flag(state,'active',120,136)==false then
        local live=reset_expected(h);return false,live
    end
    if stash_receipts.active==true and stash_receipts.completed==false and M.journal.active[136]==true and M.journal.completed[136]==false then
        keep={owner=owner,config=c}
    end
    if not keep or keep.owner~=owner or keep.config~=c then keep=nil end
    if not reset_expected(h)then return false,false end
    M.config=c;M.owner=owner;M.stash_incomplete=keep;M.last_time=now
    if keep then stash_carry={owner=owner,config=c,public=keep}end
    return false,true
end
function M.suspend(c,state,core,settings,now)return (suspend(c,state,core,settings,now))end
local function qm_identity(self)
    local ok,valid=pcall(function()
        local ent=self.mem:GetEntity();local index=M.qm%4096
        return ent:GetServerId(index)==M.qm and ent:GetSpawnFlags(index)==2
    end)
    return ok and valid==true
end
local function observe(c,id,now,owner)return Detection.observe(c,M.rules[id],now,owner)end
-- Only this observer's live-session main Inventory generation may be reused.
-- Owner/config/zone/readiness resets clear it; storage and alt caches never enter.
-- Validate the host counter before and after reads, including cache hits.
local function main_inventory(mem)
    local ok,candidate=pcall(function()
        local inv=mem:GetInventory();local before=inv:GetContainerUpdateCounter()
        if not integer(before,0,4294967295)then return nil end
        local cap=inv:GetContainerCountMax(0);if not integer(cap,1,80)then return nil end
        local cached=M.inventory
        if cached and cached.counter==before and cached.capacity==cap then
            local out={};for id,n in pairs(cached.counts)do out[id]=n end
            if inv:GetContainerUpdateCounter()~=before then return nil end
            return {counter=before,capacity=cap,counts=out}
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
        return {counter=before,capacity=cap,counts=out}
    end)
    return ok and candidate or nil
end
local function operation(c,state,ctx)
    operation_ticket={}
    local h={session=session_ticket,receipt=receipt_ticket,operation=operation_ticket,
        owner=ctx.owner,zone=ctx.zone,fields={}}
    local function keep(t,k)h.fields[#h.fields+1]={t,k,field(t,k)};return field(t,k)end
    keep(M,'config');keep(M,'owner');keep(M,'zone')
    local j=keep(M,'journal');local a=keep(j,'active');local d=keep(j,'completed');keep(a,129);keep(d,129)
    keep(state,'owner');keep(state,'bound_config')
    for _,kind in ipairs({'active','completed','saved'})do local v=keep(state,kind);keep(v,120)end
    local rank=keep(c,'mog_rank');keep(rank,'owner')
    local q=keep(c,'step_detection');local mode=keep(q,'mode');keep(mode,1)
    h.config=c;h.state=state
    return h
end
local function operation_current(h)
    return current(h) and equal(h.operation,operation_ticket)
end
local function valid_operation(h)
    if not operation_current(h)then return false end
    for _,v in ipairs(h.fields)do if not equal(field(v[1],v[2]),v[3])then return false end end
    return equal(field(M,'config'),h.config) and field(M,'owner')==h.owner and field(M,'zone')==h.zone
        and equal(field(h.state,'bound_config'),h.config) and field(h.state,'owner')==h.owner
end
local function inventory_eligible(h)
    if not valid_operation(h) or inventory_receipts.active~=true or inventory_receipts.completed~=false then return false end
    local j=field(M,'journal')
    if field(field(j,'active'),129)~=true or field(field(j,'completed'),129)~=false or field(field(h.state,'saved'),120)then return false end
    local a,d=field(field(h.state,'active'),120),field(field(h.state,'completed'),120)
    return type(a)=='string' and #a>=17 and type(d)=='string' and #d>=17
        and math.floor(a:byte(17)/2)%2==1 and math.floor(d:byte(17)/2)%2==0
end
function M.outgoing(c,state,event,core,ctx,now)
    if not event or (event.id~=0x01A and event.id~=0x036)then return false end
    if not ready(c,state,ctx,now,core)then return false end
    M.pending=nil -- Every new action supersedes the previous target/context.
    local e=Packet.read(event)
    if not e or e.id~=0x01A or e.size~=28 or ctx.zone~=M.treant_zone or not active(state,129)then return false end
    local s=e.data
    if u32(s,4)~=M.qm or u16(s,8)~=M.qm%4096 or u16(s,10)~=0 then return false end
    for o=12,24,4 do if u32(s,o)~=0 then return false end end
    local self=self_identity(core,ctx,true);if not self then M.reset();return false end
    if not qm_identity(self)then return false end
    if M.last_out and M.last_out.bytes==s and now-M.last_out.at<10 then return false end
    M.last_out={bytes=s,at=now}
    M.pending={at=now,owner=ctx.owner,zone=ctx.zone,id=self.id,index=self.index}
    return false
end
function M.incoming(c,state,event,core,ctx,now)
    if not event or not ({[0x056]=true,[0x02A]=true,[0x00A]=true,[0x00B]=true})[event.id]then return false end
    local e=Packet.read(event)
    if not e then M.reset();return false end
    if e.id==0x00A or e.id==0x00B then return M.suspend(c,state,core,nil,now)end
    local relevant=e.id==0x056 and (e.size<38 or u16(e.data,36)==120 or u16(e.data,36)==184)
    if relevant then receipt_ticket={};operation_ticket={};M.inventory=nil;stash_receipt={};stash_operation={} end
    local h={session=session_ticket,receipt=receipt_ticket,stash=relevant and stash_handle() or nil}
    if not ready(c,state,ctx,now,core,h)then return false end
    local self=self_identity(core,ctx,false)
    if not current(h)then return false end
    if not self then M.reset();return false end
    if e.id==0x056 then
        if e.size~=40 then if relevant then revoke_inventory();if stash_current(h.stash)then revoke_stash()end end;return false end
        local section=u16(e.data,36);if section~=120 and section~=184 then return false end
        local kind=section==120 and 'active' or 'completed'
        local fresh=Journal.new();if not Journal.ingest(fresh,e)then revoke_inventory();if stash_current(h.stash)then revoke_stash()end;return false end
        if not current(h)then return false end
        inventory_receipts[kind]=Journal.flag(fresh,kind,120,129)
        if stash_current(h.stash)then
            stash_receipts[kind]=Journal.flag(fresh,kind,120,136)
            if kind=='active' and stash_receipts[kind]~=true or kind=='completed' and stash_receipts[kind]~=false then stash_carry=nil end
        end
        local changed=false
        for _,id in ipairs({129,136})do
            M.journal[kind][id]=Journal.flag(fresh,kind,120,id)
            if id==136 and ((kind=='active' and M.journal[kind][id]~=true) or (kind=='completed' and M.journal[kind][id]~=false))then M.stash_incomplete=nil end
            if accepted(state,id) and observe(c,id==136 and 'stash-active-journal' or 'sam-active-journal',now,ctx.owner)then changed=true end
        end
        if not active(state,129)then M.pending=nil end
        if completed(state,136) and observe(c,'stash-completed-journal',now,ctx.owner)then changed=true end
        return changed
    end
    local p=M.pending;M.pending=nil -- One reply per request, valid or invalid.
    if not p or e.size~=64 or ctx.zone~=M.treant_zone or not active(state,129) or
        p.owner~=ctx.owner or p.zone~=ctx.zone or now<p.at or now-p.at>10 then return false end
    local self=self_identity(core,ctx,true)
    if not self or self.id~=p.id or self.index~=p.index then M.reset();return false end
    if not qm_identity(self)then return false end
    local s=e.data;local message=u16(s,26)
    if u32(s,4)~=self.id or u16(s,24)~=self.index or s:byte(29)~=0 or s:byte(30)~=0 then return false end
    if message~=40561 and message~=40562 then return false end
    for n=0,3 do if u32(s,8+n*4)~=(n==0 and message==40562 and 1198 or 0)then return false end end
    -- Full guide also requires the Hatchet hand-in; credit alone is insufficient.
    return false
end
function M.refresh(c,state,core,ctx,now)
    stash_operation={};stash_navigation=nil
    local entry={session=session_ticket,receipt=receipt_ticket,stash=stash_handle()}
    if not ready(c,state,ctx,now,core,entry)then return false end
    local h=operation(c,state,ctx)
    local sh=stash_current(entry.stash) and stash_snapshot(c,state,ctx) or nil
    local self=self_identity(core,ctx,false)
    if not operation_current(h)then return false end
    if not self then M.reset();return false end
    local changed=false
    local function mark(id)if observe(c,id,now,ctx.owner)then changed=true end end
    if sh and stash_eligible(sh)then
        local ok,owned=pcall(function()return self.player:HasKeyItem(296)end)
        local live=self_identity(core,{owner=sh.owner,zone=sh.zone},false)
        if stash_current(sh)then
            if not live or not stash_eligible(sh)then revoke_stash()
            elseif ok and owned==true then
                -- Fixed Lua-only pair after the original raw authority fence.
                if observe(c,'stash-statue-owned',now,sh.owner)then changed=true end
                if sh.zone==252 and observe(c,'stash-norg-statue',now,sh.owner)then changed=true end
                if (sh.zone==176 or sh.zone==252) and stash_eligible(sh)then
                    stash_navigation={fence=sh,at=now}
                end
            end
        end
    end
    if inventory_eligible(h)then
        local candidate=main_inventory(self.mem)
        -- Even a failed collector crosses native boundaries: validate before
        -- retaining receipts. Never let an old frame clear a newer scan/cache.
        local live=self_identity(core,{owner=h.owner,zone=h.zone},false)
        if operation_current(h)then
            if not live or not inventory_eligible(h)then revoke_inventory()
            elseif not candidate then M.inventory=nil
            else
                M.inventory=candidate
                local counts=candidate.counts
                -- Fixed synchronous Lua-only tail; no native call follows the
                -- raw receipt guard before either no-XP observation commits.
                if (counts[1151] or 0)>0 and (counts[1198] or 0)>0 and observe(c,'sam-supplies-inventory',now,h.owner)then changed=true end
                if (counts[1021] or 0)>0 and not require('quest_steps').preparation_passed(c,'120:129','hatchet-prep') and observe(c,'sam-hatchet-inventory',now,h.owner)then changed=true end
            end
        end
    end
    if completed(state,129)then
        local mastery=require('mastery')
        -- ready invalidates a receipt from another owner/zone; job_unlocked also
        -- requires the exact configuration and a fresh session packet.
        if mastery.ready(c,ctx) and mastery.job_unlocked(c,12)==true then mark('sam-completed-unlocked')end
    end
    return changed
end
return M
