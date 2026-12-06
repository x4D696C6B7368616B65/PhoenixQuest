-- Tenshodo Membership; Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- The quest stays unlogged until complete. Exact later reminders establish
-- prior inquiry only; current positive KIs establish the held form/member card.
-- No finish, ACK, selected-route inference or historical checkpoint XP.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local Recovery=require('legacy_step_recovery')
local M={rules={},events={},application=121,member_card=118}
local function add(id,steps,reason)
    local r={id=id,key='104:17',steps=steps,reason=reason,no_xp=true}
    assert(Detection.register(r),'Invalid/duplicate Tenshodo evidence rule')
    M.rules[id]=r;return r
end
add('tenshodo-application-owned',{'application'},'Tenshodo Application Form is currently in your Key Items. This does not prove receiving membership.')
add('tenshodo-membership-confirmed',{'route','membership'},'Your fresh completed journal and Tenshodo Member’s Card confirm membership. This does not identify which route you used or claim you received an application form.')
-- Only Tenshodo registers these NPCs. Both151 producers require QUEST_AVAILABLE,
-- prior inquiry Prog1, and absent form. The scene does not prove form receipt.
local jabbar=add('tenshodo-jabbar-inquiry',{'route'},'Jabbar’s application-offer scene confirms the earlier membership inquiry. The application still needs to be received.')
jabbar.npc=17743882;jabbar.index=10;jabbar.param0=0;M.events[#M.events+1]=jabbar
local owl=add('tenshodo-silver-owl-inquiry',{'route'},'Silver Owl’s application-offer scene confirms the earlier membership inquiry. The application still needs to be received.')
owl.npc=17743883;owl.index=11;owl.param0=1;M.events[#M.events+1]=owl
M.retired_conversations={
    ['tenshodo-inquiry']={key='104:17',steps={'route'}},
    ['tenshodo-form-jabbar']={key='104:17',steps={'application'}},
    ['tenshodo-form-silver-owl']={key='104:17',steps={'application'}},
}
M.recovery={legacy=M.retired_conversations,retired_conversations=M.retired_conversations,
    keys={'104:17'},version_key='tenshodo_scoped_version',version=1,
    recovery_key='tenshodo_detection_recovery',retained_id='tenshodo-legacy-retained'}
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
    return type(data)=='string' and #data==32 and M.journal[kind]~=nil and M.journal[kind]==Journal.flag(state,kind,104,17) and not state.saved[104]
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
        if u16(s,o+2)~=236 or u16(s,o+8)~=236 or u16(s,o+4)~=151 or
            u16(s,o+6)~=(plain and 0 or 8) or u16(s,o+10)~=0 then return false end
        for _,candidate in ipairs(M.events)do if u32(s,4)==candidate.npc and u16(s,o)==candidate.index then rule=candidate;break end end
        if not rule or plain and rule.param0~=0 then return false end
        if not plain then for n=0,7 do if u32(s,8+n*4)~=(n==0 and rule.param0 or 0)then return false end end end
    end
    if not ready(c,state,ctx,now)then return false end
    if not self_identity(core,ctx)then M.reset();return false end
    if section then
        local kind=section==104 and 'active' or 'completed'
        local snapshot=Journal.new();if not Journal.ingest(snapshot,e)then M.reset();return false end
        M.journal[kind]=Journal.flag(snapshot,kind,104,17)
        return false -- Neither acceptance nor completion alone establishes reward possession.
    end
    if ctx.zone~=236 or not fresh(state,'active') or M.journal.active~=false or not fresh(state,'completed') or M.journal.completed~=false then return false end
    return Detection.observe(c,rule,now,ctx.owner)
end
function M.refresh(c,state,core,ctx,now)
    if not ready(c,state,ctx,now)then return false end
    if not fresh(state,'active') and not fresh(state,'completed')then return false end
    local player=self_identity(core,ctx);if not player then M.reset();return false end
    local changed=false
    local function owns(id)
        local ok,value=pcall(function()return player:HasKeyItem(id)end)
        if not ok or value~=true then return false end
        if not self_identity(core,ctx)then M.reset();return false end
        return true
    end
    if owns(M.application)then changed=Detection.observe(c,M.rules['tenshodo-application-owned'],now,ctx.owner) or changed end
    if fresh(state,'completed') and M.journal.completed==true and owns(M.member_card)then
        changed=Detection.observe(c,M.rules['tenshodo-membership-confirmed'],now,ctx.owner) or changed
    end
    return changed
end
return M
