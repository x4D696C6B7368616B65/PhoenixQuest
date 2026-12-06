-- Passive BST unlock checkpoints, Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Journal receipts prove prior steps only. Save My Son grants its reward before
-- completion; Path unlocks BST before completion, so neither signal alone proves
-- the final Path checkpoints. No scene/ACK, timer, inventory or retroactive XP.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local M={rules={}}
local function add(id,key,step,reason,confirmation)
    local r={id=id,key=key,steps={step},reason=reason,no_xp=true,journal_confirmation=confirmation}
    assert(Detection.register(r),'Invalid/duplicate BST evidence rule')
    M.rules[id]=r;return r
end
add('bst-son-accepted-journal','104:5','accept','Your quest journal confirms Save My Son was accepted.','accepted')
add('bst-son-completed-nightflowers','104:5','nightflowers','Completed Save My Son confirms the earlier Nightflowers checkpoint.')
add('bst-son-completed-reward','104:5','return','Completed Save My Son confirms the Beast Whistle reward was received.','completed')
add('bst-path-prerequisite-journal','104:19','prerequisite','Your completed quest journal confirms Save My Son, the prerequisite.')
add('bst-path-completed-brutus','104:19','brutus','Your journal confirms Path of the Beastmaster is completed, and Beastmaster is unlocked.')
add('bst-path-completed-unlocked','104:19','verify','Your journal confirms Path of the Beastmaster is completed, and Beastmaster is unlocked.','completed')
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.completed={};M.last_time=nil end
M.reset()
function M.bind(c,owner)
    if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
    return Detection.bind(c,owner)
end
local function ready(c,state,ctx,now)
    if type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or not integer(ctx.zone,1,511) or
        not state or state.owner~=ctx.owner or state.bound_config~=c or not integer(now,0,4102444800)then M.reset();return false end
    M.bind(c,ctx.owner)
    if M.zone~=ctx.zone or M.last_time and now<M.last_time then
        M.reset();M.config=c;M.owner=ctx.owner;M.zone=ctx.zone
    end
    M.last_time=now
    if Detection.ensure(c).mode[1]==0 then M.completed={};return false end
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
local function completed(state,id)
    return M.completed[id]==true and Journal.flag(state,'completed',104,id)==true and not state.saved[104]
end
local function observe(c,id,now,owner)return Detection.observe(c,M.rules[id],now,owner)end
function M.incoming(c,state,event,core,ctx,now)
    if not event or (event.id~=0x056 and event.id~=0x00A and event.id~=0x00B)then return false end
    local e=Packet.read(event);if not e then M.reset();return false end
    if e.id==0x00A or e.id==0x00B then M.reset();return false end
    if not ready(c,state,ctx,now)then return false end
    if not self_identity(core,ctx)then M.reset();return false end
    if e.size~=40 then return false end
    local section=u16(e.data,36);if section~=104 and section~=168 then return false end
    local kind=section==104 and 'active' or 'completed'
    local fresh=Journal.new();if not Journal.ingest(fresh,e)then return false end
    if kind=='completed' then
        -- A receipt belongs to this owner/config/zone session. Persisted journal
        -- history and saved job receipts never fill this transient evidence.
        M.completed[5]=Journal.flag(fresh,'completed',104,5)
        M.completed[19]=Journal.flag(fresh,'completed',104,19)
    end
    local changed=false
    local function mark(id)if observe(c,id,now,ctx.owner)then changed=true end end
    if Journal.flag(fresh,kind,104,5)==true and Journal.flag(state,kind,104,5)==true and
        (kind=='completed' and not state.saved[104] or kind=='active' and M.completed[5]~=true and Journal.flag(state,'completed',104,5)~=true)then
        mark('bst-son-accepted-journal')
        if kind=='completed' then
            mark('bst-son-completed-nightflowers')
            mark('bst-son-completed-reward')
            mark('bst-path-prerequisite-journal')
        end
    end
    return changed
end
function M.refresh(c,state,core,ctx,now)
    if not ready(c,state,ctx,now)then return false end
    if not self_identity(core,ctx)then M.reset();return false end
    if not completed(state,19)then return false end
    local mastery=require('mastery')
    -- The shared accessor accepts only validated current-session 0x01B data,
    -- bound to this exact config, owner and zone. BST uses job bit 9.
    if not mastery.ready(c,ctx) or mastery.job_unlocked(c,9)~=true then return false end
    local changed=observe(c,'bst-path-completed-brutus',now,ctx.owner)
    if observe(c,'bst-path-completed-unlocked',now,ctx.owner)then changed=true end
    return changed
end
return M
