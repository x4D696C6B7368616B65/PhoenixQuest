-- Chocobo's Wounds: source-guarded prior stages, never a current scene finish.
-- Phoenix21dff3a01128c1905fd794ae667429beeae30cb4 + reviewed era override.
-- Osker's exact scene identifies the stored stage. It does not finish a trade,
-- start a wait clock, award XP, or prove that supplies remain in Inventory.
local Detection=require('step_detection')
local Journal=require('detector')
local Packet=require('packet_event')
local M={key='104:4',npc=17776653,zone=244,rules={},events={}}
local function add(id,steps,reason,confirmation)
    local rule={id=id,key=M.key,steps=steps,reason=reason,no_xp=true,journal_confirmation=confirmation}
    assert(Detection.register(rule),'Duplicate/invalid Chocobo evidence rule')
    M.rules[id]=rule;return rule
end
add('wounds-active-journal',{'accept'},'Quest accepted in your journal.','accepted')
for stage,event in ipairs({103,51,52,49,46,47})do
    local steps={'accept'};if stage>=2 then steps[#steps+1]='feed-1' end
    M.events[event]=add('wounds-osker-stage-'..stage,steps,
        'Osker’s reminder confirms only the retained acceptance and first refusal checkpoints. Later waits and consumed grass are not inferred.' )
end
-- Set by the independently source-verified key-item constant, never from a name.
M.license=138
-- License/completed ownership does not certify the full final consumed-grass objective.
-- Retired prospectively; saved observations and manual history are preserved.
function M.reset()M.config=nil;M.owner=nil;M.completed=false;M.acceptance=nil end
M.reset()
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
local function ready(c,state,context,now)
    if type(context)~='table' or type(context.owner)~='string' or context.owner=='' or
        not state or state.owner~=context.owner or state.bound_config~=c or
        not integer(now,0,4102444800)then M.reset();return false end
    if M.config~=c or M.owner~=context.owner then M.reset();M.config=c;M.owner=context.owner end
    Detection.bind(c,context.owner)
    if Detection.ensure(c).mode[1]==0 then M.completed=false;M.acceptance=nil;return false end
    return true
end
local function active(state)
    return Journal.flag(state,'active',104,4)==true and Journal.flag(state,'completed',104,4)==false and not state.saved[104]
end
-- Keep only the scoped positive incoming acceptance receipt. This adds no
-- early-login buffering and grants no permission to infer feeding stages.
local function accepted(c,state,context)
    local r=M.acceptance
    return r and r.config==c and r.owner==context.owner and r.zone==context.zone and
        Journal.flag(state,'active',104,4)==true and Journal.flag(state,'completed',104,4)~=true and not M.completed
end
function M.incoming(c,state,event,context,now)
    if not event or (event.id~=0x032 and event.id~=0x034 and event.id~=0x056 and event.id~=0x00A and event.id~=0x00B)then return false end
    local e=Packet.read(event);if not e then return false end
    if e.id==0x00A or e.id==0x00B then M.reset();return false end
    if not ready(c,state,context,now)then return false end
    if e.id==0x056 then
        if e.size~=40 then return false end
        local section=u16(e.data,36)
        if section==104 then
            M.acceptance=math.floor(e.data:byte(5)/16)%2==1 and
                {config=c,owner=context.owner,zone=context.zone} or nil
        end
        if section==168 then M.completed=math.floor(e.data:byte(5)/16)%2==1 and Journal.flag(state,'completed',104,4)==true and not state.saved[104] end
        if (section==104 or section==168) and accepted(c,state,context)then
            return Detection.observe(c,M.rules['wounds-active-journal'],now,context.owner)
        end
        return false
    end
    if context.zone~=M.zone or not active(state)then return false end
    local plain=e.id==0x032;local size=plain and 20 or 52
    if e.size~=size then return false end
    local s=e.data;local o=plain and 8 or 40
    if u32(s,4)~=M.npc or u16(s,o)~=M.npc%4096 or u16(s,o+2)~=M.zone or
        u16(s,o+6)~=(plain and 0 or 8) or u16(s,o+8)~=M.zone or u16(s,o+10)~=0 then return false end
    if not plain then for n=0,7 do if u32(s,8+n*4)~=0 then return false end end end
    local rule=M.events[u16(s,o+4)];if not rule then return false end
    return Detection.observe(c,rule,now,context.owner)
end
function M.refresh(c,state,core,context,now)
    return false
end
return M
