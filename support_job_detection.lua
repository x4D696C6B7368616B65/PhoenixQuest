-- Passive support-job checkpoint evidence, Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Final scenes 117/137 also serve Gilgamesh's-letter shortcuts: NEVER infer
-- trade-3, even from a completed journal. Verification also needs observed
-- positive Support Job bit 0 in validated 0x01B evidence; no subjob heuristic.
-- Generic 0x052 acknowledgment also follows Lua errors and menu updates.
-- Only a subsequent authoritative reminder/journal establishes these steps.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Steps=require('quest_steps')
local Detector=require('detector')
local M={rules={},routes={
    {key='112:24',id=24,npc=17793058,zone=248,name='Isacio',accept=111,reminder=114,first=115,second=116,items={538,537,539}},
    {key='112:10',id=10,npc=17797156,zone=249,name='Vera',accept=131,reminder=132,first=135,second=136,items={542,541,540}},
}}
local identities={}
local function add(route,suffix,steps,reason,historical,confirmation)
    local r={id='support-'..route.id..'-'..suffix,key=route.key,steps=steps,reason=reason,no_xp=historical or nil,journal_confirmation=confirmation}
    M.rules[r.id]=r;Detection.register(r);return r
end
for _,r in ipairs(M.routes)do
    r.index=r.npc%4096
    identities[r.npc..':'..r.zone]=r
    r.journal_active=add(r,'active-journal',{'accept'},'Your fresh quest journal confirms acceptance of this support-job route.',true,'accepted')
    r.journal_complete=add(r,'completed-journal',{'accept','verify'},'Your fresh completed quest journal and positive Support Job unlock receipt confirm access.',true,'completed')
    r.reminders={}
    for i=1,3 do
        local steps={'accept'} -- Later stage alone does not prove successful item consumption.
        r.reminders[r.items[i]]=add(r,'reminder-'..i,steps,'The accepted-route reminder confirms this route was accepted. Successful item consumption is not inferred.',true)
    end
end
local function integer(n,lo,hi)return type(n)=='number' and n==n and n%1==0 and n>=lo and n<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
function M.reset()
    M.config=nil;M.owner=nil;M.zone=nil;M.last_time=nil
    M.journal={active={},completed={}};M.receipts={};M.unlock=nil
end
M.reset()
function M.bind(c,owner)
    if type(c)~='table'then M.reset();return false end
    if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
    return Detection.bind(c,owner)
end
local function scoped(c,state,ctx,now)
    if type(c)~='table' or type(state)~='table' or type(state.active)~='table' or type(state.completed)~='table' or
        type(state.saved)~='table' or type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or
        not integer(ctx.zone,1,511) or state.owner~=ctx.owner or state.bound_config~=c or
        not integer(now,0,4102444800)then M.reset();return false end
    M.bind(c,ctx.owner)
    if M.zone~=ctx.zone or M.last_time and now<M.last_time then M.reset();M.config=c;M.owner=ctx.owner;M.zone=ctx.zone end
    M.last_time=now
    if Detection.ensure(c).mode[1]==0 then M.reset();return false end
    if M.unlock and M.unlock.main_job~=ctx.main_job then M.unlock=nil end
    return true
end
-- Identity-only context is also usable before job readiness. It never permits
-- application by itself. Missing/changed settings, owner or zone rejects it.
function M.context(core,settings)
    local ok,ctx=pcall(function()
        local mem=core:GetMemoryManager();local party=mem:GetParty();local p=mem:GetPlayer()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(settings)~='table' or name~=settings.name or id~=settings.server_id or type(name)~='string' or name=='' or
            not integer(id,1,4294967295) or not integer(zone,1,511) or not p then return nil end
        local ctx={owner=tostring(id)..':'..name,zone=zone}
        local got,job,level=pcall(function()return p:GetMainJob(),p:GetMainJobLevel()end)
        if got and integer(job,1,18) and integer(level,0,99)then ctx.main_job=job;ctx.main_level=level end
        return ctx
    end)
    return ok and ctx or nil
end
local function self_identity(core,ctx,early)
    local ok,result=pcall(function()
        local mem=core:GetMemoryManager();local party=mem:GetParty();local p=mem:GetPlayer()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if not p or type(name)~='string' or not integer(id,1,4294967295) or tostring(id)..':'..name~=ctx.owner or zone~=ctx.zone then return false end
        if M.unlock and p:GetMainJob()~=M.unlock.main_job then M.unlock=nil end
        return early or p:GetIsZoning()==0 and integer(p:GetMainJobLevel(),1,99)
    end)
    return ok and result or false
end
-- A readiness gap preserves only explicitly received, same-identity evidence.
-- There are at most two journal receipts and one job-info receipt; none is saved.
function M.suspend(c,state,core,settings,now)
    local ctx=M.context(core,settings)
    if not scoped(c,state,ctx,now) or not self_identity(core,ctx,true)then M.reset();return false end
    return true
end
local function fresh(state,kind,id)
    local r=M.receipts[kind]
    return r and r.config==M.config and r.owner==M.owner and r.zone==M.zone and r.seen_at<=M.last_time and
        M.journal[kind][id]==true and Detector.flag(state,kind,112,id)==true and (kind~='completed' or not state.saved[112])
end
local function journal_steps(c,state,ctx,now)
    local changed=false
    for _,r in ipairs(M.routes)do
        local completed=fresh(state,'completed',r.id)
        if completed or fresh(state,'active',r.id) and M.journal.completed[r.id]~=true and Detector.flag(state,'completed',112,r.id)~=true then
            if Detection.observe(c,r.journal_active,now,ctx.owner)then changed=true end
        end
        if completed and require('mastery').support_job_unlocked(c,M.unlock,ctx,now)==true then
            if Detection.observe(c,r.journal_complete,now,ctx.owner)then changed=true end
        end
    end
    return changed
end
local function allowed(c,state,r)
    local p=Steps.record(c,r.key)
    return p and not p.manual_complete and not p.repeat_run and not require('quest_assist').helping(c,r.key)
        and Detector.flag(state,'completed',112,r.id)~=true
end
local function parameters(s,plain,first)
    if plain then return first==nil end
    for i=0,7 do if u32(s,8+i*4)~=(i==0 and first or 0)then return false end end
    return true
end
local function observe(c,r,now,owner)return Detection.observe(c,r,now,owner)end
function M.incoming(c,state,event,core,ctx,now)
    local e,_,rejected_snapshot=Packet.read(event)
    if not e then
        local id=require('quest_ingress_guard').identity(rejected_snapshot)
        if id==nil or id==0x00A or id==0x00B or id==0x01B or id==0x032 or id==0x034 or id==0x056 then M.reset()end
        return false
    end
    if e.id==0x00A or e.id==0x00B then M.reset();return false end
    if e.id~=0x01B and e.id~=0x032 and e.id~=0x034 and e.id~=0x056 then return false end
    if not scoped(c,state,ctx,now) or not self_identity(core,ctx,true)then M.reset();return false end
    if e.id==0x01B then
        -- Exact shared job-info validator, with support-only early retention.
        -- Every new valid negative replaces an earlier positive. Never fall back
        -- to saved mastery data or a receipt invalidated by this observer.
        M.unlock=require('mastery').support_job_receipt(c,e,ctx,now)
        if not M.unlock then M.reset();return false end
        return self_identity(core,ctx) and journal_steps(c,state,ctx,now) or false
    end
    if e.id==0x056 then
        if e.size~=40 then M.reset();return false end
        local port=u16(e.data,36);if port~=112 and port~=176 then return false end
        local snapshot=Detector.new();if not Detector.ingest(snapshot,e)then M.reset();return false end
        local kind=port==112 and 'active' or 'completed'
        for _,r in ipairs(M.routes)do M.journal[kind][r.id]=Detector.flag(snapshot,kind,112,r.id)end
        M.receipts[kind]={config=c,owner=ctx.owner,zone=ctx.zone,seen_at=now}
        return self_identity(core,ctx) and journal_steps(c,state,ctx,now) or false
    end
    if not self_identity(core,ctx)then return false end
    local plain=e.id==0x032;if e.size~=(plain and 20 or 52)then M.reset();return false end
    local s=e.data;local o=plain and 8 or 40
    local npc,idx,zone,csid=u32(s,4),u16(s,o),u16(s,o+2),u16(s,o+4)
    local r=identities[npc..':'..zone]
    if not r or zone~=ctx.zone or idx~=r.index or u16(s,o+6)~=(plain and 0 or 8) or u16(s,o+8)~=zone or u16(s,o+10)~=0 then return false end
    if not allowed(c,state,r)then return false end
    if csid==r.reminder and not plain then
        local item=u32(s,8);local rule=r.reminders[item]
        if rule and parameters(s,false,item)then return observe(c,rule,now,ctx.owner)end
    end
    return false
end
function M.refresh(c,state,core,ctx,now)
    if not scoped(c,state,ctx,now)then return false end
    if not self_identity(core,ctx,true)then M.reset();return false end
    return self_identity(core,ctx) and journal_steps(c,state,ctx,now) or false
end
return M
