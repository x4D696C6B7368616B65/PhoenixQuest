-- Five-second, display-only completion echoes. Never infer success from a row
-- disappearing, checklist exhaustion, inventory readiness, or a missing scan.
local M={seconds=5,max_sample_gap=5}
local function copy(v)
    if type(v)~='table' then return v end
    local out={};for k,x in pairs(v)do out[k]=copy(x)end;return out
end
local function flags(t)
    local out={};for k,v in pairs(t or {})do out[#out+1]=tostring(k)..'='..tostring(v)end
    table.sort(out);return table.concat(out,';')
end
function M.reset()
    M.config=nil;M.state=nil;M.owner=nil;M.zone=nil;M.clock=nil;M.wall=nil
    M.previous={};M.holds={};M.garden=nil;M.garden_hold=nil
end
M.reset()
local function hidden(c,key)
    return c.dismissals and c.dismissals.uses and c.dismissals.uses[key]=='hide'
end
-- Only kinds with their own whole-objective evidence participate. Material
-- counts, ENM readiness, helper exit, and other disappearing rows are excluded.
local function evidence(ctx,row,now)
    local c,state,p=ctx.config,ctx.state,ctx.config.tracker
    if row.helping or not p.enabled[1] then return end
    local key=row.key
    if row.kind=='quest' then
        if hidden(c,key) then return end
        local goal=row.id:match('^goal:(.+)$')
        if goal then
            if not p.jobs[1] or not (c.progress_goals and c.progress_goals.active and c.progress_goals.active[goal])then return end
        elseif not (c.goals and c.goals[key])then return end
        local s=require('quest_steps').status(c,state,key)
        local observed;if not s.saved_complete and not s.repeat_run then observed=s.live_complete end
        local tail=s.reward_tail
        return {complete=s.completed==true,manual=s.manual_complete==true,observed=observed,
            reward_received=tail and tail.state=='received' or false,reward_token=tail and tail.token,
            policy=flags(c.quest_steps and c.quest_steps.hidden_categories)}
    elseif row.kind=='mission' then
        if hidden(c,key)then return end
        local successor=require('mission_chain').successor(c,state,key)
        if not (c.mission_pins and c.mission_pins[key]==true) and not successor then return end
        local s=require('missions').status(state,key)
        local observed;if not s.saved then observed=s.completed end
        return {complete=s.completed==true,observed=observed,policy='mission',successor=successor}
    elseif row.kind=='task' then
        local plan=c.planner;local task=plan and plan.tasks and plan.tasks[row.task_key]
        if not task or not task.tracked or task.hidden then return end
        local status,reset=require('planner').status(plan,task,now)
        if status=='SKIPPED' then return end
        return {complete=status=='DONE',manual=status=='DONE',token=task.done,requires_new_token=true,policy=tostring(reset)}
    elseif row.kind=='seasonal' then
        if hidden(c,key) then return end
        local s=require('seasonal');local p=c.seasonal
        local a=s.by_key[key];local r=p and p.activities and p.activities[key]
        if not a or not r then return end
        local season,_,year=s.calendar(c,a.event,now)
        local auto=row.automatic and p.automatic[1] and season and p.dismissed[key]~=year
        if not r.tracked and not auto then return end
        -- Counts deliberately omitted: acquiring/losing cached inventory alone
        -- is not a new completion event. This activity owns a manual checklist.
        local status=s.status(c,key,nil)
        return {complete=status.complete==true,manual=status.complete==true,
            policy=tostring(r.tracked)..':'..tostring(auto)..':'..tostring(year)}
    end
end
local function completed(before,after)
    return before and after and before.policy==after.policy and not before.complete and after.complete
        and ((before.manual==false and after.manual==true and (not after.requires_new_token or before.token~=after.token))
            or (before.observed==false and after.observed==true)
            or (before.reward_received==false and after.reward_received==true and before.reward_token~=after.reward_token))
end
local function ordinary_garden(v)
    return v and (v.pinned or v.eligible>0) and v or nil
end
local function garden(ctx,v,now,clock)
    local old=M.garden;local held=M.garden_hold
    local valid=v and v.fresh and not v.stale
    -- A pin stays persistent and is never replaced with a temporary completion.
    if not valid or v.pinned then M.garden=nil;M.garden_hold=nil;return ordinary_garden(v) end
    if held and (clock>=held.expires or v.eligible>0 or held.day~=v.day_key)then held=nil;M.garden_hold=nil end
    if v.eligible>0 then
        M.garden={view=copy(v),at=now};return v
    end
    if old and old.view.day_key==v.day_key and v.care_count>old.view.care_count then
        local intact=true
        for key,prior in pairs(old.view.eligible_pots)do
            local current=v.care_pots[key]
            if not current or current.cycle~=prior.cycle or current.stage_key~=prior.stage_key then intact=false;break end
        end
        local r=v.last_receipt;local pot=r and old.view.eligible_pots[tostring(r.bag)..':'..tostring(r.slot)]
        if intact and r and r.kind=='examine' and not r.history and r.xp>0 and r.at>=old.at and r.at<=now
            and now-r.at<=5 and pot and pot.cycle==r.cycle and pot.stage_key==r.stage_key then
            local display=copy(v);display.completed_hold=true;display.summary='[x] '..display.summary..' | Care complete'
            held={view=display,day=v.day_key,expires=clock+M.seconds};M.garden_hold=held
        end
    end
    M.garden=nil
    return held and copy(held.view) or nil
end
function M.observe(ctx,rows,now,visible)
    if M.config~=ctx.config or M.state~=ctx.state then return end
    M.previous={};local n=0
    for _,row in ipairs(rows)do
        if row.kind~='craft'then
            n=n+1
            if (visible and visible[row.id] or not visible and n<=ctx.config.tracker.rows[1]) and not row.completed_hold then
                M.previous[row.id]={row=copy(row),index=n,evidence=evidence(ctx,row,now)}
            end
        end
    end
end
function M.update(ctx,rows,garden_state,now,clock,defer_observation)
    local c,state=ctx.config,ctx.state;local rank=c.mog_rank
    local owner=state and state.owner;local zone=ctx.garden_context and ctx.garden_context.zone
    local ready=ctx.recommendation_ready~=false and type(owner)=='string' and rank and rank.owner==owner
        and ctx.garden_context and ctx.garden_context.owner==owner and zone~=nil
    if not ready or not c.tracker.enabled[1] then
        M.reset();return rows,ordinary_garden(garden_state)
    end
    if M.config~=c or M.state~=state or M.owner~=owner or M.zone~=zone or (M.clock and (clock<M.clock or clock-M.clock>M.max_sample_gap))
        or (M.wall and (now<M.wall or now-M.wall>M.max_sample_gap))then
        M.reset();M.config=c;M.state=state;M.owner=owner;M.zone=zone
    end
    M.clock=clock;M.wall=now
    local present={};for _,row in ipairs(rows)do present[row.id]=true end
    for id,held in pairs(M.holds)do
        local after=evidence(ctx,held.row,now)
        if present[id] or clock>=held.expires or not after or not after.complete or after.policy~=held.evidence.policy then M.holds[id]=nil
        else held.evidence=after end
    end
    for id,old in pairs(M.previous)do
        if not present[id] and not M.holds[id]then
            local after=evidence(ctx,old.row,now)
            if completed(old.evidence,after)then
                local row=copy(old.row);row.completed_hold=true;row.progress='Completed';row.wait_label=nil;row.alt_label=nil
                if after.reward_received then row.note='Journal complete | Reward received (manual)' end
                M.holds[id]={row=row,index=old.index,expires=clock+M.seconds,evidence=after}
            end
        end
    end
    local out={};for _,row in ipairs(rows)do out[#out+1]=row end
    local held={};for _,row in pairs(M.holds)do held[#held+1]=row end
    table.sort(held,function(a,b)return a.index==b.index and a.row.id<b.row.id or a.index<b.index end)
    for _,h in ipairs(held)do
        -- Insert among objectives; recipes retain their independent section.
        local index,n=#out+1,0
        for i,row in ipairs(out)do if row.kind~='craft'then n=n+1;if n>=h.index then index=i;break end end end
        -- Keep a chain echo before its verified current successor even when
        -- an earlier echo expires and changes the visible slot numbers.
        if h.evidence.successor then
            for i,row in ipairs(out)do if row.id=='mission:'..h.evidence.successor then index=math.min(index,i);break end end
        end
        table.insert(out,index,copy(h.row))
    end
    if not defer_observation then M.observe(ctx,out,now) end
    return out,garden(ctx,garden_state,now,clock)
end
return M
