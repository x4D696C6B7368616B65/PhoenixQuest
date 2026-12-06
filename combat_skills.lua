-- Display-only current working skills. Never feed these values to mastery.observe.
-- Phoenix 21dff3a CLISTATUS2 copies WorkingSkills at 0x80, as 64 uint16s.
-- Low 15 bits are the bonus-adjusted/job-clamped value; bit 15 is blue/capped.
-- Automaton slots 22-24 are placeholders in this packet, not pet skill values.
local D=require('mastery_data');local Packet=require('packet_event');local R=require('mog_rank')
local M={data=D}
local function int(v,a,b)return type(v)=='number'and v==v and v%1==0 and v>=a and v<=b end
local function context(c,ctx)
    if type(c)~='table'or type(ctx)~='table'or ctx.owner~=R.ensure(c).owner
        or type(ctx.owner)~='string'or not int(tonumber(ctx.owner:match('^(%d+):')),1,4294967295)
        or not int(ctx.zone,1,65535)or not int(ctx.main_job,1,18)or not int(ctx.main_level,1,75)
        or not int(ctx.sub_job,0,18)or not int(ctx.sub_level,0,75)
        or(ctx.sub_job==0)~=(ctx.sub_level==0)then return nil end
    return ctx
end
local function same(a,b)return a and b and a.owner==b.owner and a.zone==b.zone
    and a.main_job==b.main_job and a.main_level==b.main_level
    and a.sub_job==b.sub_job and a.sub_level==b.sub_level end
function M.reset()M.bound=nil;M.snapshot=nil;M.revision=(M.revision or 0)+1 end
function M.refresh(c,ctx)
    ctx=context(c,ctx)
    if not ctx then if M.bound or M.snapshot then M.reset()end;return false end
    if not M.bound or M.bound.config~=c or not same(M.bound,ctx)then
        M.reset();M.bound={config=c,owner=ctx.owner,zone=ctx.zone,main_job=ctx.main_job,main_level=ctx.main_level,sub_job=ctx.sub_job,sub_level=ctx.sub_level}
    end
    return true
end
function M.active(c)
    local b=M.bound
    if b and b.config==c and b.owner==R.ensure(c).owner then return b,M.snapshot end
end
-- Packet field support is independent of job availability. A zero or blue
-- field cannot establish whether the current jobs have a trained skill rank.
function M.supported(id)return D.skills[id]~=nil and not(id>=22 and id<=24)end
function M.cap()return nil end -- No deployment-qualified numeric cap table.
function M.incoming(c,e,ctx,now)
    if not M.refresh(c,ctx)then return false end
    e=Packet.read(e)
    if not e or e.id~=0x062 or e.injected or e.blocked or type(e.data)~='string'
        or #e.data~=256 or(e.size and e.size~=256)or(e.data_modified and e.data_modified~=e.data)
        or not int(now,0,4102444800)then return false end
    local s=e.data;local h=s:byte(1)+s:byte(2)*256
    if h%512~=0x062 or math.floor(h/512)*4~=256 then return false end
    local any=false;local values={}
    for id=0,63 do
        local lo,hi=s:byte(129+id*2,130+id*2);local raw=lo+256*hi
        if raw~=0 then any=true end
        if D.skills[id]and not(id>=22 and id<=24) then
            values[id]={value=raw%32768,capped=raw>=32768}
        end
    end
    -- Pinned source always fills unused/automaton slots with 0x8000, so a
    -- completely zero payload is not a valid source-produced skill snapshot.
    -- Genuine supported zero skills in a populated packet remain valid.
    if not any then M.snapshot=nil;M.revision=(M.revision or 0)+1;return false end
    if M.snapshot and now<M.snapshot.at then M.reset();return false end
    M.snapshot={values=values,at=now};M.revision=(M.revision or 0)+1
    return true
end
return M
