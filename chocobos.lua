-- Personal Chocobo timers, notes and checklists. No game-state inference.
local M={data=require('chocobo_data')}
local function number(v,lo,hi)
    return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi
end
local function copy(t)
    if type(t)~='table' then return t end
    local out={};for k,v in pairs(t) do out[k]=copy(v) end;return out
end
local function array(q,key,default,lo,hi)
    if type(q[key])~='table' or not number(q[key][1],lo,hi) then q[key]={default} end
end
function M.ensure(c)
    if type(c.chocobos)~='table' then c.chocobos={} end
    local q=c.chocobos
    array(q,'view',0,0,3);array(q,'egg',0,0,#M.data.eggs-1);array(q,'food',0,0,#M.data.foods-1)
    array(q,'day_hours',24,1,168);array(q,'breed_mode',0,0,1);array(q,'breed_hours',24,1,168)
    array(q,'care_hours',24,1,168);array(q,'day_input',0,0,999);array(q,'age_hours',0,0,167)
    array(q,'plan',0,0,3)
    array(q,'breed_elapsed',0,0,720)
    if type(q.notes)~='table' or type(q.notes[1])~='string' then q.notes={''} end
    q.notes[1]=q.notes[1]:sub(1,1000)
    if type(q.done)~='table' then q.done={} end
    if type(q.history)~='table' then q.history={} end
    if type(q.timers)~='table' then q.timers={} end
    for key,t in pairs(q.timers) do
        if (key~='breeding' and key~='care') or type(t)~='table' or not number(t.started,0,4102444800) or
            not number(t.due,t.started,4103050000) then q.timers[key]=nil end
    end
    local r=q.raising
    if r~=nil and (type(r)~='table' or not number(r.anchor,0,4102444800) or not number(r.day,0,999) or not number(r.period,3600,604800)) then q.raising=nil end
    while #q.history>20 do table.remove(q.history,1) end
    return q
end
local function snapshot(q)
    q.history[#q.history+1]={timers=copy(q.timers),raising=copy(q.raising),done=copy(q.done)}
    while #q.history>20 do table.remove(q.history,1) end
end
function M.next_jst(now)
    -- JST is UTC+9 without daylight saving. Next boundary, never host midnight.
    return (math.floor((now+32400)/86400)+1)*86400-32400
end
function M.start_timer(c,key,now,elapsed_hours)
    local q=M.ensure(c)
    if (key~='breeding' and key~='care') or not number(now,0,4102444800) or not number(elapsed_hours or 0,0,720) then return false end
    local start=now-(elapsed_hours or 0)*3600
    if start<0 then return false end
    local due=key=='breeding' and (q.breed_mode[1]==0 and M.next_jst(start) or start+q.breed_hours[1]*3600) or start+q.care_hours[1]*3600
    local method=key=='breeding' and (q.breed_mode[1]==0 and 'Next midnight JST' or 'Elapsed hours') or 'Personal reminder'
    local prior=q.timers[key]
    if prior and prior.started==start and prior.due==due then return false end
    snapshot(q);q.timers[key]={started=start,due=due,method=method};return true
end
function M.clear_timer(c,key)
    local q=M.ensure(c);if not q.timers[key] then return false end
    snapshot(q);q.timers[key]=nil;return true
end
function M.set_day(c,now,day,age_hours)
    local q=M.ensure(c)
    if not number(now,0,4102444800) or not number(day,0,999) or not number(age_hours,0,q.day_hours[1]-1) or now-age_hours*3600<0 then return false end
    local r={anchor=now-age_hours*3600,day=day,period=q.day_hours[1]*3600}
    local prior=q.raising
    if prior and prior.anchor==r.anchor and prior.day==day and prior.period==r.period then return false end
    snapshot(q);q.raising=r;return true
end
function M.clear_raising(c)
    local q=M.ensure(c);if not q.raising then return false end
    snapshot(q);q.raising=nil;return true
end
function M.check_step(c,id,value)
    local q=M.ensure(c)
    if not M.data.step_ids[id] or type(value)~='boolean' or (q.done[id]==true)==value then return false end
    snapshot(q);q.done[id]=value or nil;return true
end
function M.undo(c)
    local q=M.ensure(c);local prior=table.remove(q.history)
    if type(prior)~='table' then return false end
    q.timers=copy(prior.timers or {});q.raising=copy(prior.raising);q.done=copy(prior.done or {});M.ensure(c);return true
end
function M.reset_run(c)
    local q=M.ensure(c)
    if not next(q.done) and not next(q.timers) and not q.raising then return false end
    snapshot(q);q.done={};q.timers={};q.raising=nil;return true
end
function M.raising_status(c,now)
    local r=M.ensure(c).raising
    if not r or not number(now,0,4102444800) then return nil end
    if now<r.anchor then return {clock_error=true} end
    local age=r.day+math.floor((now-r.anchor)/r.period)
    local out={day=age,next_day=r.anchor+(age-r.day+1)*r.period,stage='Egg (estimate)',milestones={}}
    for _,m in ipairs(M.data.milestones) do
        if age>=m.day then out.stage=m.name end
        out.milestones[#out.milestones+1]={name=m.name,day=m.day,due=r.anchor+(m.day-r.day)*r.period,reached=age>=m.day}
    end
    return out
end
function M.remaining(due,now)
    if not number(due,0,4103050000) or not number(now,0,4102444800) then return 'Unknown' end
    local seconds=math.max(0,due-now)
    if seconds==0 then return 'Due - confirm with NPC' end
    local minutes=math.ceil(seconds/60)
    return string.format('%dd %dh %dm',math.floor(minutes/1440),math.floor(minutes/60)%24,minutes%60)
end
return M
