-- Chocobo on the Loose / Forge Your Destiny, Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Exact later scenes establish earlier stages only. No finish/ACK, reward
-- inference, historical checkpoint XP or reconstructed timer starts.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local M={rules={},events={}}
local function add(id,key,steps,reason,confirmation)
    local r={id=id,key=key,steps=steps,reason=reason,no_xp=true,journal_confirmation=confirmation}
    assert(Detection.register(r),'Invalid/duplicate Loose/SAM evidence rule')
    M.rules[id]=r;return r
end
local function scene(id,key,npc,zone,event,steps,reason,param0)
    local r=add(id,key,steps,reason);r.npc=npc;r.zone=zone;r.event=event;r.param0=param0
    M.events[#M.events+1]=r;return r
end
add('loose-accepted-journal','104:92',{'accept'},'Your fresh active journal confirms Chocobo on the Loose was accepted.','accepted')
scene('loose-tracks-reminder','104:92',17776652,244,10095,{'accept','tracks'},'Brutus’s reminder confirms the earlier Chocobo Tracks scene finished. It does not finish this report.')
scene('loose-report-reminder','104:92',17776652,244,10099,{'accept','tracks','report-tracks'},'Brutus’s later reminder confirms the earlier tracks report finished.')
scene('loose-hantileon-reminder','104:92',17776652,244,10100,{'accept','tracks','report-tracks','hantileon'},'Brutus’s later report scene confirms the earlier Hantileon conversation finished. It does not finish this report.')
scene('loose-final-report-reminder','104:92',17776652,244,10109,{'accept','tracks','report-tracks','hantileon','report-hantileon'},'Brutus’s reward scene confirms the earlier Hantileon report and its day-and-zone gate. The egg still needs to be received.')
M.retired_conversations={
    ['chocobo-loose-accept']={key='104:92',steps={'accept'}},
    ['chocobo-loose-tracks']={key='104:92',steps={'tracks'}},
    ['chocobo-loose-report']={key='104:92',steps={'report-tracks'}},
    ['chocobo-loose-hantileon']={key='104:92',steps={'hantileon'}},
    ['chocobo-loose-wait-start']={key='104:92',steps={'report-hantileon'}},
    ['sam-materials-finish']={key='120:129',steps={'materials'}},
}
M.legacy_sam={
    ['sam-accepted']={key='120:129',steps={'accept'}},
    ['sam-forging']={key='120:129',steps={'materials'}},
    ['sam-ready']={key='120:129',steps={'materials','wait'}},
    ['sam-materials-finish']=M.retired_conversations['sam-materials-finish'],
}
local History=require('loose_sam_step_history')
M.legacy_sam['sam-reminder-legacy-retained']={key='120:129',steps={'accept','materials','wait'}}
local loose={};for id,r in pairs(M.retired_conversations)do if r.key=='104:92'then loose[id]=r end end
loose['loose-legacy-retained']={key='104:92',steps={'accept','tracks','report-tracks','hantileon','report-hantileon'}}
local retired_loose={};for id,r in pairs(M.retired_conversations)do if r.key=='104:92'then retired_loose[id]=r end end
M.recoveries={
    {legacy=loose,retired_conversations=retired_loose,allow_owned_legacy=true,capture=History.capture,keys={'104:92'},version_key='loose_scoped_version',version=2,
        recovery_key='loose_detection_recovery',retained_id='loose-legacy-retained'},
    {legacy=M.legacy_sam,allow_owned_legacy=true,capture=History.capture,retired_conversations={['sam-materials-finish']=M.retired_conversations['sam-materials-finish']},keys={'120:129'},version_key='sam_reminder_scoped_version',version=2,
        recovery_key='sam_reminder_detection_recovery',retained_id='sam-reminder-legacy-retained'},
}
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.last_time=nil;M.journal={} end
M.reset()
function M.bind(c,owner)
    if type(c)~='table'then M.reset();return false end
    if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
    return require('legacy_step_recovery').bind(c,owner,M.recoveries)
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
    local ok,valid=pcall(function()
        local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        return type(name)=='string' and integer(id,1,4294967295) and tostring(id)..':'..name==ctx.owner and zone==ctx.zone and
            p:GetIsZoning()==0 and integer(p:GetMainJobLevel(),1,99)
    end)
    return ok and valid==true
end
local function active(state,log,id)
    local receipt=M.journal[log]
    return receipt and receipt.active==true and receipt.completed==false and not state.saved[log] and
        type(state.active[log])=='string' and #state.active[log]==32 and type(state.completed[log])=='string' and #state.completed[log]==32 and
        Journal.flag(state,'active',log,id)==true and Journal.flag(state,'completed',log,id)==false
end
-- Acceptance needs its own positive receipt, not an unrelated negative section.
-- The later reminders still require active() and its full fresh-section gates.
local function accepted(state,log,id)
    local receipt=M.journal[log];local data=state.active[log]
    return receipt and receipt.active==true and receipt.completed~=true and
        type(data)=='string' and #data==32 and Journal.flag(state,'active',log,id)==true and
        Journal.flag(state,'completed',log,id)~=true
end
function M.incoming(c,state,event,core,ctx,now)
    local e=Packet.read(event);if not e then M.reset();return false end
    if e.id==0x00A or e.id==0x00B then M.reset();return false end
    if e.id~=0x056 and e.id~=0x032 and e.id~=0x034 then return false end
    local section,rule,log,id
    if e.id==0x056 then
        if e.size~=40 then M.reset();return false end
        section=u16(e.data,36)
        if section==104 or section==168 then log=104;id=92
        elseif section==120 or section==184 then log=120;id=129 else return false end
    else
        local plain=e.id==0x032;if e.size~=(plain and 20 or 52)then M.reset();return false end
        local s=e.data;local o=plain and 8 or 40
        if u16(s,o+6)~=(plain and 0 or 8) or u16(s,o+10)~=0 then return false end
        for _,r in ipairs(M.events)do
            if u32(s,4)==r.npc and u16(s,o)==r.npc%4096 and u16(s,o+2)==r.zone and u16(s,o+8)==r.zone and u16(s,o+4)==r.event then rule=r;break end
        end
        if not rule or plain and rule.param0~=nil then return false end
        if not plain then for n=0,7 do if u32(s,8+n*4)~=(n==0 and rule.param0 or 0)then return false end end end
        log=rule.key=='104:92' and 104 or 120;id=log==104 and 92 or 129
    end
    if not ready(c,state,ctx,now)then return false end
    if not self_identity(core,ctx)then M.reset();return false end
    if section then
        local kind=section==log and 'active' or 'completed'
        local snapshot=Journal.new();if not Journal.ingest(snapshot,e)then M.reset();return false end
        M.journal[log]=M.journal[log] or {};M.journal[log][kind]=Journal.flag(snapshot,kind,log,id)
        if log==104 and accepted(state,log,id)then return Detection.observe(c,M.rules['loose-accepted-journal'],now,ctx.owner)end
        return false
    end
    if ctx.zone~=rule.zone or not active(state,log,id)then return false end
    return Detection.observe(c,rule,now,ctx.owner)
end
return M
