-- One character/session-bound, typed progress queue. Presentation never changes
-- progress; journal navigation and pinning require explicit, revalidated clicks.
local D=require('detector')
local M={limit=4,max_age=45,clock=os.time}
local function number(v,lo,hi,default)
    return type(v)=='number' and v==v and v>=lo and v<=hi and v or default
end
function M.ensure(c)
    if type(c.quest_progress_popup)~='table' then c.quest_progress_popup={} end
    local p=c.quest_progress_popup
    for k,v in pairs({enabled=true,sound=false})do if type(p[k])~='table' or type(p[k][1])~='boolean' then p[k]={v} end end
    -- Old saves did not distinguish the seven-second default from a chosen seven.
    -- Migrate that legacy value once; later explicit choices (including seven) stay.
    if p.seconds_version==nil then
        if type(p.seconds)=='table' and p.seconds[1]==7 then p.seconds={15} end
        p.seconds_version=1
    end
    for k,v in pairs({seconds={3,30,15},width={220,480,300},x={0,16000,32},y={0,16000,260}})do
        p[k]={number(type(p[k])=='table' and p[k][1],v[1],v[2],v[3])}
    end
    if type(p.seen_steps)~='table' then p.seen_steps={} end
    if type(p.seen_order)~='table' then p.seen_order={} end
    return p
end
function M.reset() M.live=nil end
function M.bind(c,state)
    local owner=state and state.owner;local p=M.ensure(c)
    if type(owner)~='string' or owner=='' then M.reset();return end
    if p.owner~=owner then p.owner=owner;p.seen_steps={};p.seen_order={} end
    if not M.live or M.live.config~=c or M.live.owner~=owner or M.live.state~=state then
        M.live={config=c,owner=owner,state=state,active={},queue={},started={}}
    end
    M.live.state=state
    return M.live
end
local function typed(row)return row and (row.kind=='mission_handoff' or row.kind=='quest_successor' or row.kind=='wait_ready')end
local function validity(c,state,row)
    if row.kind=='mission_handoff' then return require('mission_handoff').valid(c,state,row) end
    if row.kind=='quest_successor' then return require('quest_successors').valid(c,state,row) end
    if row.kind=='wait_ready' then return require('wait_reminders').valid(c,state,row) end
    return true
end
-- Zoning retains identity-bound handoffs, but existing quest-start baselines and
-- ordinary step receipts still reset exactly as before. Loading is not a logout.
function M.suspend(c)
    local s=M.live;if not s or s.config~=c then return end
    s.active={};s.started={}
    local keep={};for _,row in ipairs(s.queue)do if typed(row)then keep[#keep+1]=row end end
    -- An already-presented event is consumed by leaving the area, not replayed
    -- for a new duration on return. Only never-shown typed notices defer.
    if typed(s.current) and not s.current.shown then table.insert(keep,1,s.current)end
    s.queue=keep;s.current=nil
end
local function remember(p,id)
    if p.seen_steps[id] then return false end
    p.seen_steps[id]=true;p.seen_order[#p.seen_order+1]=id
    while #p.seen_order>2048 do p.seen_steps[table.remove(p.seen_order,1)]=nil end
    return true
end
local function enqueue(c,row)
    local s=M.live;local p=M.ensure(c)
    if not s or s.config~=c or not p.enabled[1] then return false end
    row.at=M.clock()
    -- Coalesce multiple checkpoints for a single quest into one tiny receipt.
    for _,old in ipairs(s.queue)do
        if not typed(old) and old.key==row.key then old.count=(old.count or 1)+1;old.label=row.label;return true end
    end
    if s.current and not typed(s.current) and s.current.key==row.key then
        s.current.count=(s.current.count or 1)+1;s.current.label=row.label;return true
    end
    s.queue[#s.queue+1]=row
    while #s.queue>M.limit do table.remove(s.queue,1)end
    return true
end
-- Producers consume their witnessed event even when popups are disabled. Never
-- replay a completed handoff later because the user re-enabled notifications.
function M.offer(c,state,row)
    local s=M.bind(c,state);if not s or not typed(row)then return false end
    local valid=validity(c,state,row)
    if valid==false then return false end
    local p=M.ensure(c);if not p.enabled[1]then return false end
    row.at=M.clock();row.ready_at=valid==true and row.at or nil
    local function same(old)
        return old.kind==row.kind and (row.kind=='wait_ready' and old.target_kind==row.target_kind and old.key==row.key and old.wait_step==row.wait_step or row.kind~='wait_ready' and (row.kind=='mission_handoff' and old.group==row.group or old.key==row.key))
    end
    for n=#s.queue,1,-1 do if same(s.queue[n])then table.remove(s.queue,n)end end
    if s.current and same(s.current)then s.current=nil end
    s.queue[#s.queue+1]=row
    while #s.queue>M.limit do table.remove(s.queue,1)end
    return true
end
function M.collect(c,state,counts)
    M.bind(c,state)
    for _,module in ipairs({'mission_handoff','quest_successors','wait_reminders'})do
        local producer=require(module)
        local take=producer.take or producer.take_notice
        if take then
            for _=1,16 do
                local row=take(c,state,counts);if not row then break end
                M.offer(c,state,row)
            end
        end
    end
end
function M.observe(c,state)
    local s=M.bind(c,state);if not s then return end
    for port,log in pairs(D.logs)do
        local data=state.active[port];local prior=s.active[port]
        if data and prior and data~=prior then
            for id=0,(log.limit or 256)-1 do
                local byte=math.floor(id/8)+1;local bit=2^(id%8)
                local before=math.floor(prior:byte(byte)/bit)%2==1
                local after=math.floor(data:byte(byte)/bit)%2==1
                local key=port..':'..id
                if after and not before and not s.started[key] and D.flag(state,'completed',port,id)~=true then
                    s.started[key]=true;enqueue(c,{key=key,label='Quest started'})
                    require('quest_pipeline_trace').journal_started(c,state,key)
                end
            end
        end
        -- Missing sections after zoning deliberately require a new baseline.
        s.active[port]=data
    end
end
function M.completed_step(c,key,step,source)
    local s=M.live;if not s or s.config~=c or s.state.owner~=s.owner then return false end
    local port,id=key:match('^(%d+):(%d+)$');port,id=tonumber(port),tonumber(id)
    if not D.valid(port,id) or D.flag(s.state,'active',port,id)~=true then return false end
    local p=M.ensure(c);if not remember(p,key..'/'..tostring(step)) then return false end
    return enqueue(c,{key=key,label=source=='confirmed checkpoint' and 'Step checked (mapped evidence)' or 'Step complete (manual)'})
end
function M.hide(c)
    if M.live and M.live.config==c then M.live.current=nil end
end
function M.current(c,state,blocked)
    local s=M.bind(c,state);if not s then return end
    local p=M.ensure(c);local now=M.clock()
    if not p.enabled[1] then s.queue={};s.current=nil;return end
    if s.current then
        local valid=validity(c,state,s.current)
        if valid==false or now>=s.current.until_at then s.current=nil
        elseif valid~=true then return end
    end
    for n=#s.queue,1,-1 do
        local row=s.queue[n]
        local valid=validity(c,state,row)
        if typed(row) and valid==true and not row.ready_at then row.ready_at=now end
        local since
        if typed(row)then since=row.ready_at else since=row.at end
        if valid==false or since and now-since>M.max_age then table.remove(s.queue,n)end
    end
    if blocked then return end
    if not s.current then
        for n,row in ipairs(s.queue)do
            if validity(c,state,row)==true then
                s.current=table.remove(s.queue,n);s.current.until_at=now+p.seconds[1]
                return s.current,true
            end
        end
    end
    return s.current,false
end
local function actionable(c,state,row)
    local s=M.live
    return type(state)=='table' and type(row)=='table' and s and s.config==c and s.owner==state.owner and s.state==state and s.current==row
        and M.ensure(c).enabled[1] and validity(c,state,row)==true
end
-- Resolve the actual next required mission instruction at draw, never enqueue.
function M.presentation(c,state,row,catalog,counts)
    if not actionable(c,state,row)then return nil end
    if row.kind=='wait_ready'then return require('wait_reminders').describe(c,state,row)end
    if row.kind=='mission_handoff' then
        local mission=require('missions').data.by_key[row.key];if not mission then return nil end
        local view_config=c
        if type(c.mission_steps)~='table' or type(c.mission_steps[row.key])~='table'then
            -- Canonical view creates an empty record. Keep a first passive notice
            -- read-only; existing records use the original config for bound evidence.
            view_config={};for key,value in pairs(c)do view_config[key]=value end
            view_config.mission_steps={}
        end
        local objective,location=require('mission_steps').objective(view_config,row.key)
        return {label='Now: '..mission.name,title=objective or 'Open the current mission for guidance.',
            detail=location,open='Open mission',pin=not (c.mission_pins or {})[row.key] and 'Pin mission' or nil}
    elseif row.kind=='quest_successor' then
        local description=require('quest_successors').describe(c,state,row,counts)
        if not description then return nil end
        local action=description.action or description.objective or description.text
        if description.hint then action=(action and action..'\n' or '')..description.hint end
        return {label=description.label or 'Ready to continue',title=(catalog or {})[row.key] or row.key,
            detail=action,
            location=description.location,open='Open quest'}
    end
    return {label=row.label..((row.count or 1)>1 and (' (+'..(row.count-1)..')') or ''),
        title=(catalog or {})[row.key] or row.key,pin=not (c.goals or {})[row.key] and 'Add to journal' or nil}
end
function M.open(ctx,row)
    if not actionable(ctx.config,ctx.state,row) or not typed(row) or type(ctx.open_tracker_row)~='function'then return false end
    ctx.open_tracker_row({kind=row.kind=='wait_ready' and row.target_kind or row.kind=='mission_handoff' and 'mission' or 'quest',key=row.key});return true
end
function M.pin(c,state,row)
    if not actionable(c,state,row)then return false end
    if row.kind=='quest_successor' or row.kind=='wait_ready'then return false end
    if row.kind=='mission_handoff'then
        if (c.mission_pins or {})[row.key]then return false end
        return require('missions').set_pinned(c,state,row.key,true)
    end
    c.goals=c.goals or {};if c.goals[row.key] then return false end
    local port,id=row.key:match('^(%d+):(%d+)$');port,id=tonumber(port),tonumber(id)
    if not D.valid(port,id) then return false end
    c.goals[row.key]=require('quest_items').goal(row.key) or {port=port,id=id,label=require('catalog')[row.key] or row.key,requirements={}}
    return true
end
return M
