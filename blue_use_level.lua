-- Display-only use/casting requirement. Never use learning minima, roster
-- maxima or manual level notes to qualify the currently equipped BLU job.
local M={}
local function int(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
function M.context(c,ctx)
    local state=ctx and ctx.state
    local owner=state and state.owner
    if not ctx or ctx.config~=c or ctx.recommendation_ready~=true or not state or state.bound_config~=c
        or type(owner)~='string' or owner=='' or not c.mog_rank or c.mog_rank.owner~=owner
        or type(ctx.blue_level_context)~='function' then return nil end
    local ok,live=pcall(ctx.blue_level_context)
    -- Recheck binding after the host read; never carry a sample between draws.
    if not ok or type(live)~='table' or ctx.config~=c or ctx.state~=state or ctx.recommendation_ready~=true
        or state.bound_config~=c or state.owner~=owner or not c.mog_rank or c.mog_rank.owner~=owner or live.owner~=owner
        or not int(live.zone,1,65535) or not int(live.main_job,1,20) or not int(live.main_level,1,75)
        or ctx.garden_context and (ctx.garden_context.owner~=owner or ctx.garden_context.zone~=live.zone) then return nil end
    if live.main_job==16 then
        if live.sub_job==16 then return nil end
        return {level=live.main_level,slot='main'}
    end
    if not int(live.sub_job,0,20) or not int(live.sub_level,0,75)
        or (live.sub_job==0)~=(live.sub_level==0) then return nil end
    if live.sub_job==16 then
        if live.sub_level>live.main_level then return nil end
        return {level=live.sub_level,slot='sub'}
    end
    return {inactive=true}
end
function M.view(r,current)
    if not r or r.kind~='blue' then return nil end
    local required=r.jobs and r.jobs.BLU
    local out={required=required,status='unknown'}
    local prefix='Use: BLU Lv. '..(int(required,1,75) and tostring(required) or '?')
    local detail='BLU level unknown'
    if not int(required,1,75) then detail='Requirement unknown'
    elseif current and int(current.level,1,75) and (current.slot=='main' or current.slot=='sub') then
        out.level=current.level;out.slot=current.slot
        out.remaining=math.max(0,required-current.level)
        out.status=out.remaining==0 and 'met' or 'unmet'
        detail=out.status=='met' and 'Level met' or ('Need '..out.remaining..' level'..(out.remaining==1 and '' or 's'))
    elseif current and current.inactive then detail='BLU not active' end
    out.label=prefix..' | '..detail
    out.tip='Use/casting level only; not learning minimum, learned status or equipped spell set.'
    if out.level then out.tip=out.tip..' Reported current BLU '..out.slot..' level: '..out.level..'.'
    elseif current and current.inactive then out.tip=out.tip..' BLU is not your current main or sub job; saved levels are not used.'
    else out.tip=out.tip..' Current BLU level is unavailable; saved levels are not used.' end
    return out
end
return M
