-- Road to Aht Urhgan; Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Positive current journal/KI and exact later-reminder evidence. No finish, ACK, timer estimate,
-- item-route inference, ferry inference or historical checkpoint XP.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local Recovery=require('legacy_step_recovery')
local M={rules={},events={},permit=781}
local function add(id,step,reason,confirmation)
    local r={id=id,key='104:91',steps=type(step)=='table' and step or {step},reason=reason,no_xp=true,journal_confirmation=confirmation}
    assert(Detection.register(r),'Invalid/duplicate Road to Aht Urhgan evidence rule')
    M.rules[id]=r;return r
end
add('aht-accepted-journal','accept','Your fresh quest journal confirms The Road to Aht Urhgan was accepted. It does not identify the payment or item route.','accepted')
add('aht-permit-owned','permit','Boarding Permit is currently in your Key Items. This does not prove item submission, the item-route wait or ferry travel.')
-- Item hand-in and post-hand-in wait mappings are prospectively retired.
-- Their full action proof is unavailable; keep all saved recovery metadata.
M.retired_conversations={
    ['aht-item-route']={key='104:91',steps={'accept'}},
    ['aht-item-route-reminder']={key='104:91',steps={'accept'}},
    ['aht-materials']={key='104:91',steps={'items'}},
    ['aht-wait-passed']={key='104:91',steps={'wait'}},
}
M.recovery={legacy=M.retired_conversations,retired_conversations=M.retired_conversations,
    keys={'104:91'},version_key='road_scoped_version',version=1,
    recovery_key='road_detection_recovery',retained_id='road-legacy-retained'}
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.last_time=nil;M.journal={} end
M.reset()
function M.bind(c,owner)
    if type(c)~='table'then M.reset();return false end
    if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
    return Recovery.bind(c,owner,{M.recovery})
end
local function ready(c,state,ctx,now)
    if type(c)~='table' or type(state)~='table' or type(state.active)~='table' or type(state.completed)~='table' or type(state.saved)~='table' or
        type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or not integer(ctx.zone,1,511) or
        state.owner~=ctx.owner or state.bound_config~=c or not integer(now,0,4102444800)then M.reset();return false end
    M.bind(c,ctx.owner)
    if M.zone~=ctx.zone or M.last_time and now<M.last_time then M.reset();M.config=c;M.owner=ctx.owner;M.zone=ctx.zone end
    M.last_time=now
    if Detection.ensure(c).mode[1]==0 then M.journal={};return false end
    return true
end
local function self_identity(core,ctx)
    local ok,result=pcall(function()
        local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(name)~='string' or not integer(id,1,4294967295) or tostring(id)..':'..name~=ctx.owner or zone~=ctx.zone or
            p:GetIsZoning()~=0 or not integer(p:GetMainJobLevel(),1,99)then return nil end
        return p
    end)
    return ok and result or nil
end
local function fresh(state,kind)
    local data=state[kind][104]
    return type(data)=='string' and #data==32 and M.journal[kind]~=nil and M.journal[kind]==Journal.flag(state,kind,104,91) and not state.saved[104]
end
-- Only the fresh positive active receipt establishes this acceptance endpoint.
-- Cached negatives do not block it; known completion and absent receipts do.
local function accepted(state)
    local data=state.active[104]
    return type(data)=='string' and #data==32 and M.journal.active==true and M.journal.completed~=true and
        Journal.flag(state,'active',104,91)==true and Journal.flag(state,'completed',104,91)~=true
end
function M.incoming(c,state,event,core,ctx,now)
    local e=Packet.read(event);if not e then M.reset();return false end
    if e.id==0x00A or e.id==0x00B then M.reset();return false end
    if e.id~=0x056 and e.id~=0x032 and e.id~=0x034 then return false end
    local section,rule
    if e.id==0x056 then
        if e.size~=40 then M.reset();return false end
        section=u16(e.data,36);if section~=104 and section~=168 then return false end
    else
        local plain=e.id==0x032;if e.size~=(plain and 20 or 52)then M.reset();return false end
        local s=e.data;local o=plain and 8 or 40
        if u32(s,4)~=17780924 or u16(s,o)~=188 or u16(s,o+2)~=245 or u16(s,o+8)~=245 or
            u16(s,o+6)~=(plain and 0 or 8) or u16(s,o+10)~=0 then return false end
        for _,candidate in ipairs(M.events)do if u16(s,o+4)==candidate.event then rule=candidate;break end end
        if not rule then return false end
        if not plain then for n=0,7 do if u32(s,8+n*4)~=0 then return false end end end
    end
    if not ready(c,state,ctx,now)then return false end
    if not self_identity(core,ctx)then M.reset();return false end
    if section then
        local kind=section==104 and 'active' or 'completed'
        local snapshot=Journal.new();if not Journal.ingest(snapshot,e)then M.reset();return false end
        M.journal[kind]=Journal.flag(snapshot,kind,104,91)
        -- Only an actual accepted-bit receipt drives acceptance; completed-only
        -- receipts never infer the route, wait, permit grant, or ferry journey.
        if accepted(state)then
            return Detection.observe(c,M.rules['aht-accepted-journal'],now,ctx.owner)
        end
        return false
    end
    if ctx.zone~=245 or not fresh(state,'active') or M.journal.active~=true or not fresh(state,'completed') or M.journal.completed~=false then return false end
    return Detection.observe(c,rule,now,ctx.owner)
end

function M.refresh(c,state,core,ctx,now)
    if not ready(c,state,ctx,now)then return false end
    if not fresh(state,'active') and not fresh(state,'completed')then return false end
    local player=self_identity(core,ctx);if not player then M.reset();return false end
    local ok,owned=pcall(function()return player:HasKeyItem(M.permit)end)
    if not ok or owned~=true then return false end
    -- Recheck identity after the memory read; cached/saved possession is unused.
    if not self_identity(core,ctx)then M.reset();return false end
    return Detection.observe(c,M.rules['aht-permit-owned'],now,ctx.owner)
end
return M
