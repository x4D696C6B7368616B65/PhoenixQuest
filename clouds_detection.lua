-- Riding on the Clouds, Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Maat90 requires all four stone KIs. It proves those prior key-item
-- objectives only, never seal hand-ins or consumption, the current scene, removal or cap70.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local M={}
M.rule={id='clouds-stones-prior',key='104:131',steps={'scowling','smiling','spirited','somber'},no_xp=true,prior_state_confirmation=true,
    reason='Maat’s stone scene requires Scowling, Smiling, Spirited and Somber Stone key items. It proves those earlier key-item objectives, not seal hand-ins or consumption, this scene’s finish, key-item removal, quest completion, or the level-cap increase.'}
-- Prospectively retired: full objectives explicitly require Seal hand-ins.
-- Keep prior saved/manual observations; current KI scene does not certify them.
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.last_time=nil;M.journal={};M.receipts={}end
M.reset()
function M.bind(c,owner)
    if type(c)~='table'then M.reset();return false end
    if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
    return Detection.bind(c,owner)
end
local function ready(c,state,ctx,now)
    if type(c)~='table' or type(state)~='table' or type(state.active)~='table' or type(state.completed)~='table' or type(state.saved)~='table' or
        type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or not integer(ctx.zone,1,511) or
        state.owner~=ctx.owner or state.bound_config~=c or not integer(now,0,4102444800)then M.reset();return false end
    M.bind(c,ctx.owner)
    if M.zone~=ctx.zone or M.last_time and now<M.last_time then M.reset();M.config=c;M.owner=ctx.owner;M.zone=ctx.zone end
    M.last_time=now
    if Detection.ensure(c).mode[1]==0 then M.journal={};M.receipts={};return false end
    return true
end
local function identity(core,ctx,early)
    local ok,p=pcall(function()
        local mem=core:GetMemoryManager();local player=mem:GetPlayer();local party=mem:GetParty()
        local id,name,zone=party:GetMemberServerId(0),party:GetMemberName(0),party:GetMemberZone(0)
        if not integer(id,1,4294967295) or type(name)~='string' or tostring(id)..':'..name~=ctx.owner or zone~=ctx.zone or
            not early and (player:GetIsZoning()~=0 or not integer(player:GetMainJobLevel(),1,99))then return nil end
        return player
    end)
    return ok and p or nil
end
function M.journal_context(core,settings)
    local ok,ctx=pcall(function()
        local party=core:GetMemoryManager():GetParty();local id,name,zone=party:GetMemberServerId(0),party:GetMemberName(0),party:GetMemberZone(0)
        if type(settings)~='table' or settings.server_id~=id or settings.name~=name or not integer(id,1,4294967295) or
            type(name)~='string' or name=='' or not integer(zone,1,511)then return nil end
        return{owner=tostring(id)..':'..name,zone=zone}
    end)
    return ok and ctx or nil
end
function M.suspend(c,state,core,settings,now)
    local ctx=M.journal_context(core,settings)
    if not ready(c,state,ctx,now) or not identity(core,ctx,true)then M.reset();return false end
    return true
end
function M.invalid(event)
    local ok,id,data,modified=pcall(function()return event.id,event.data,event.data_modified end)
    local function matches(raw,n)return type(raw)=='string' and #raw>=2 and u16(raw,0)%512==n end
    if not ok or not integer(id,0,511) or not matches(data,id) or modified~=nil and not matches(modified,id) or
        id==0x032 or id==0x034 or id==0x056 or id==0x00A or id==0x00B then M.reset();return true end
    return false
end
local function fresh(state,kind,value)
    local r=M.receipts[kind]
    return r and r.config==M.config and r.owner==M.owner and r.zone==M.zone and r.seen_at<=M.last_time and
        M.journal[kind]==value and Journal.flag(state,kind,104,131)==value and not state.saved[104]
end
function M.incoming(c,state,event,core,ctx,now)
    local e=Packet.read(event);if not e then M.invalid(event);return false end
    if e.id==0x00A or e.id==0x00B then M.reset();return false end
    if e.id~=0x032 and e.id~=0x034 and e.id~=0x056 then return false end
    if not ready(c,state,ctx,now)then return false end
    if not identity(core,ctx,e.id==0x056)then M.reset();return false end
    if e.id==0x056 then
        if e.size~=40 then M.reset();return false end
        local section=u16(e.data,36);if section~=104 and section~=168 then return false end
        local kind=section==104 and 'active' or 'completed';local snapshot=Journal.new()
        if not Journal.ingest(snapshot,e)then M.reset();return false end
        M.journal[kind]=Journal.flag(snapshot,kind,104,131);M.receipts[kind]={config=c,owner=ctx.owner,zone=ctx.zone,seen_at=now}
        return false
    end
    if e.id~=0x032 or e.size~=20 or ctx.zone~=243 or not fresh(state,'active',true) or not fresh(state,'completed',false)then return false end
    local s=e.data;local actor=17772593
    if u32(s,4)~=actor or u16(s,8)~=actor%4096 or u16(s,10)~=243 or u16(s,12)~=90 or u16(s,14)~=0 or u16(s,16)~=243 or u16(s,18)~=0 then return false end
    return false -- No new observation of the retired full-action objectives.
end
function M.refresh(c,state,core,ctx,now)
    if not ready(c,state,ctx,now) or not identity(core,ctx)then M.reset()end
    return false
end
return M
