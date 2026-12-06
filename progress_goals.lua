-- High-level personal goals; observed flags, inventory and reported totals are
-- separate evidence. This module never sends packets or game input.
local Steps=require('quest_steps')
local RF=require('recipe_filter')
local Inventory=require('inventory')
local Jobs=require('jobs')
local Availability=require('phoenix_availability')
local M={templates=require('goal_templates')}
local function integer(v,min,max)
    return type(v)=='number' and v==v and v%1==0 and v>=min and v<=max
end
local function time(now) return integer(now,0,9999999999) and now or os.time() end
local function snapshot(r,fields)
    local out={};for _,key in ipairs(fields) do out[key]=r[key] end;return out
end
local function push(r,fields)
    r.history=r.history or {};r.history[#r.history+1]=snapshot(r,fields)
    while #r.history>20 do table.remove(r.history,1) end
end
function M.ensure(c)
    c.progress_goals=c.progress_goals or {version=1}
    local p=c.progress_goals
    p.active=p.active or {};p.counters=p.counters or {};p.guild=p.guild or {}
    p.guild.craft=p.guild.craft or {'Cooking'};p.guild.records=p.guild.records or {}
    return p
end
function M.track(c,id,on)
    if on==true and not Availability.goal(id) then return false end
    if not M.templates[id] or type(on)~='boolean' then return false end
    local p=M.ensure(c);if (p.active[id]==true)==on then return false end
    p.active[id]=on or nil;return true
end
function M.active_rows(c)
    local out={}
    for id,on in pairs(M.ensure(c).active) do
        if on and M.templates[id] then out[#out+1]={id=id,template=M.templates[id]} end
    end
    table.sort(out,function(a,b)return a.template.name<b.template.name end);return out
end
local count_fields={'total','origin','observed_at'}
local function counter(c,id,create)
    local t=M.templates[id];if not t or t.kind~='counter' then return nil end
    local p=M.ensure(c);local key=t.shared_progress_key or id
    if create and not p.counters[key] then p.counters[key]={history={}} end
    return p.counters[key],t
end
function M.counter_status(c,id,counts)
    local r,t=counter(c,id,false);if not t then return nil end
    r=r or {};local main=Inventory.main(counts);local owned,carried
    if counts then owned=0 end;if main then carried=0 end
    for _,item in ipairs(t.items or {}) do
        if counts then owned=owned+(counts[item.id] or 0)*(item.weight or 1) end
        if main then carried=carried+(main[item.id] or 0)*(item.weight or 1) end
    end
    local remaining=r.total~=nil and math.max(0,t.target-r.total) or nil
    return {total=r.total,origin=r.origin,observed_at=r.observed_at,target=t.target,remaining=remaining,
        owned=owned,main=carried,deliverable=remaining and carried and math.min(remaining,carried) or nil,
        completed=r.total~=nil and r.total>=t.target,history_count=#(r.history or {}),
        server_total=r.server_total,server_at=r.server_at,source_revision=r.source_revision}
end
local origins={user_reported=true,npc_reported=true,server_event=true}
function M.set_count(c,id,total,origin,now)
    if not integer(total,0,2147483647) or not origins[origin] then return false end
    local r=counter(c,id,true);if not r then return false end
    if r.total==total and r.origin==origin then return false end
    push(r,count_fields);r.total=total;r.origin=origin;r.observed_at=time(now);return true
end
function M.add_count(c,id,delta,now)
    if not integer(delta,1,2147483647) then return false end
    local r=counter(c,id,false)
    if not r or r.total==nil or r.total+delta>2147483647 then return false end
    return M.set_count(c,id,r.total+delta,'user_reported',now)
end
function M.undo_count(c,id)
    local r=counter(c,id,false);if not r or not r.history then return false end
    local old=table.remove(r.history);if not old then return false end
    for _,key in ipairs(count_fields) do r[key]=old[key] end
    -- Keep the most recent server observation separately, even if the user
    -- deliberately restores a previous personal record with Undo.
    return true
end
function M.observe_fish(c,observation,now)
    if type(observation)~='table' or observation.source~='server_event' or
        observation.zone~=232 or observation.npc~=17727613 or observation.event~=309 or
        not integer(observation.total,0,2147483647) then return false end
    local changed=M.set_count(c,'lu_shang',observation.total,'server_event',now)
    local r=counter(c,'lu_shang',true);local at=time(now)
    if r.server_total~=observation.total or r.server_at~=at then changed=true end
    r.server_total=observation.total;r.server_at=at;r.source_revision=observation.source_revision
    if r.origin=='server_event' and r.total==observation.total then r.observed_at=at end
    return changed
end
local function linked(c,state,step)
    local s=Steps.status(c,state,step.quest_key)
    local out={};for k,v in pairs(step) do out[k]=v end
    out.complete=s.completed;out.label=s.label;out.active=s.active;out.key=step.quest_key
    out.location=step.location or ((step.area or '')..(step.npc and (' | '..step.npc) or '')..(step.grid and (' ('..step.grid..')') or ''))
    return out
end
function M.chain_status(c,state,id)
    local t=M.templates[id];if not t or t.kind~='chain' then return nil end
    local out={template=t,steps={},prerequisites={},alternatives={},done=0,total=#(t.steps or {}),completed=false}
    for _,step in ipairs(t.steps or {}) do
        local row=linked(c,state,step);out.steps[#out.steps+1]=row
        if row.complete then out.done=out.done+1 elseif not out.next_step then out.next_step=row end
    end
    for _,step in ipairs(t.prerequisites or {}) do out.prerequisites[#out.prerequisites+1]=linked(c,state,step) end
    for _,step in ipairs(t.alternative_routes or {}) do
        local row=linked(c,state,step);row.alternative=true;out.alternatives[#out.alternatives+1]=row
        if row.complete then out.alternative_route=row;out.completed=true;out.next_step=nil
        elseif row.active and not out.completed then out.alternative_route=row;out.next_step=row end
    end
    if out.total>0 and out.done==out.total then out.completed=true;out.next_step=nil end
    if out.alternative_route and out.alternative_route.complete then
        out.completion_label='Objective fulfilled via '..out.alternative_route.title..' ('..out.alternative_route.label..')'
    elseif out.completed then out.completion_label='Linked quest checks complete; confirm the unlock in game.'
    else out.completion_label=out.done..' / '..out.total..' linked quests complete' end
    for _,job in ipairs(Jobs.rows) do
        if job.goal==id then
            local s=Jobs.status(c,state,job.id)
            if s.unlocked and (s.source=='journal' or s.source=='manual') then
                out.completed=true;out.next_step=nil;out.job_confirmation=s
                out.completion_label=job.name..': '..s.label..'. Earlier checklist evidence is retained separately.'
            end
            break
        end
    end
    return out
end
local guild_fields={'rank','rank_at','gp','gp_at','purchase','purchase_cost','purchase_at'}
local function craft_valid(name)
    for _,craft in ipairs(RF.crafts) do if craft==name then return true end end;return false
end
function M.guild_status(c,craft)
    local g=M.ensure(c).guild;craft=craft or g.craft[1]
    if not craft_valid(craft) then craft='Cooking' end
    local r=g.records[craft] or {};local effective,origin=RF.effective(c,craft)
    return {craft=craft,live_skill=RF.live[craft],effective_skill=effective,skill_origin=origin,
        rank=r.rank,rank_at=r.rank_at,gp=r.gp,gp_at=r.gp_at,purchase=r.purchase,
        purchase_cost=r.purchase_cost,purchase_at=r.purchase_at,
        remaining=r.gp~=nil and r.purchase_cost~=nil and math.max(0,r.purchase_cost-r.gp) or nil,
        history_count=#(r.history or {})}
end
function M.set_guild(c,values,now)
    if type(values)~='table' or not craft_valid(values.craft) then return false end
    local rank=type(values.rank)=='string' and values.rank:sub(1,64) or ''
    local purchase=type(values.purchase)=='string' and values.purchase:sub(1,128) or ''
    local gp=values.gp;local cost=values.purchase_cost
    if gp~=nil and not integer(gp,-1,2147483647) then return false end
    if cost~=nil and not integer(cost,-1,2147483647) then return false end
    if gp and gp<0 then gp=nil end;if cost and cost<0 then cost=nil end
    if not rank:match('%S') then rank=nil end
    if not purchase:match('%S') then purchase=nil;cost=nil end
    local g=M.ensure(c).guild;g.records[values.craft]=g.records[values.craft] or {history={}}
    local r=g.records[values.craft];local selection=g.craft[1]~=values.craft
    g.craft[1]=values.craft
    if r.rank==rank and r.gp==gp and r.purchase==purchase and r.purchase_cost==cost then return selection end
    push(r,guild_fields);local at=time(now)
    if r.rank~=rank then r.rank_at=rank and at or nil end
    if r.gp~=gp then r.gp_at=gp~=nil and at or nil end
    if r.purchase~=purchase or r.purchase_cost~=cost then r.purchase_at=purchase and at or nil end
    r.rank=rank;r.gp=gp;r.purchase=purchase;r.purchase_cost=cost;return true
end
function M.undo_guild(c,craft)
    local g=M.ensure(c).guild;craft=craft or g.craft[1]
    local r=g.records[craft];if not r or not r.history then return false end
    local old=table.remove(r.history);if not old then return false end
    for _,key in ipairs(guild_fields) do r[key]=old[key] end;return true
end
local function location(t)
    return (t.area or ('Zone '..tostring(t.zone or '?')))..(t.npc and (' | '..t.npc) or '')..(t.grid and (' ('..t.grid..')') or '')
end
function M.opportunities(c,state,zone,counts)
    local out={};if not zone then return out end
    for _,row in ipairs(M.active_rows(c)) do
        local t=row.template
        if t.kind=='counter' and (t.zone_id or t.zone)==zone then
            local count=M.counter_status(c,row.id,counts)
            out[#out+1]={name=t.name,location=location(t),source=t.source,
                text='Check your personal total with '..(t.npc or 'the NPC')..'. '..(count.main~=nil and (count.main..' carp currently in Inventory; not counted as delivered.') or 'Inventory count unknown.')}
        elseif t.kind=='chain' and Availability.goal(row.id) then
            local chain=M.chain_status(c,state,row.id);local nextstep=chain.next_step
            for _,prereq in ipairs(chain.prerequisites) do
                if not prereq.complete then
                    -- Do not silently imply the next NPC can bypass an unmet
                    -- or unknown external prerequisite.
                    if nextstep then nextstep.blocker='Check prerequisite: '..prereq.title..' | '..prereq.label end
                end
            end
            if nextstep and (nextstep.zone_id or nextstep.zone)==zone then
                out[#out+1]={name=t.name,location=location(nextstep),source=nextstep.source or t.source,key=nextstep.quest_key,
                    text=(nextstep.blocker and (nextstep.blocker..'. ') or '')..'Next linked quest: '..nextstep.title..'. Confirm NPC prerequisites and travel safety.'}
            end
        end
    end
    -- Pinned detailed guides supply the next manually chosen location; this
    -- does not claim proximity or automatic arrival at the step.
    for key in pairs(c.goals or {}) do
        local s=Steps.status(c,state,key);local step=s.next_step
        if Availability.quest(key) and step and step.zone_id==zone and not Steps.hidden(c,state,key) then
            out[#out+1]={name=s.guide.name,location=(step.zone or '')..(step.where and (' | '..step.where) or ''),
                text='Saved next step: '..step.title..'. Progress is manual; same zone is not NPC proximity.',source=s.guide.source,key=key}
        end
    end
    table.sort(out,function(a,b)return a.name<b.name end);return out
end
return M
