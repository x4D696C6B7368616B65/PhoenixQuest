-- Absolute wall-clock deadlines persist in this character's settings.
-- Expiry is a reminder to check the NPC, never proof of completion.
local Rules=require('wait_rules')
local Notice=require('wait_notice_state')
local M={context={},retired=Rules.retired}
local function finite(n) return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
function M.copy(t)
    local out={};for k,v in pairs(type(t)=='table' and t or {}) do out[k]=type(v)=='table' and M.copy(v) or v end;return out
end
function M.record(c,kind,key)
    local rows
    if kind=='quest' then c.quest_steps=c.quest_steps or {};c.quest_steps.progress=c.quest_steps.progress or {};rows=c.quest_steps.progress
    elseif kind=='mission' then c.mission_steps=c.mission_steps or {};rows=c.mission_steps
    elseif kind=='task' then rows=c.planner and c.planner.tasks
    end
    if not rows then return nil end
    rows[key]=rows[key] or {};rows[key].timers=rows[key].timers or {}
    if kind~='task' then rows[key].done=rows[key].done or {} end
    return rows[key]
end
function M.rule(kind,key,step) return Rules[kind] and Rules[kind][key] and Rules[kind][key][step] end
function M.get(c,kind,key,step)
    if M.retired(kind,key,step)then return nil end
    local rows=kind=='quest' and c.quest_steps and c.quest_steps.progress or kind=='mission' and c.mission_steps or kind=='task' and c.planner and c.planner.tasks
    local r=rows and rows[key];return r and r.timers and r.timers[step] or nil
end
function M.deadline(rule,now,context)
    if not finite(now) then return nil end
    if rule.kind=='duration' and finite(rule.seconds) and rule.seconds>=0 then return now+rule.seconds end
    if rule.kind=='jst' then return (math.floor((now+32400)/86400)+1)*86400-32400 end
    local v=context or M.context
    if rule.kind=='vana' and finite(v.vana_seconds) and finite(v.at) and math.abs(v.at-now)<=604800 then
        -- Ashita exposes whole game minutes. Round upward (at most 2.4 real seconds).
        local phase=(v.vana_seconds+(now-v.at)*25)%86400
        return now+math.ceil((86400-phase)/25)
    end
end
function M.start(c,kind,key,step,now,source,custom,defer_notice)
    if M.retired(kind,key,step)then return false end
    local rule=custom or M.rule(kind,key,step);if not rule then return false end
    now=now or os.time();if not finite(now) then return false end
    local r=M.record(c,kind,key);if not r then return false end
    local prior;if not defer_notice then prior=Notice.retire(c,kind,key,step,true)end
    r.timers[step]={started=now,due=M.deadline(rule,now),clock=rule.kind,source=source or 'manual',
        zone_required=rule.zone~=nil,zone_after=rule.zone_after==true,start_zone=type(rule.zone)=='number' and rule.zone or M.context.zone,
        last_zone=M.context.zone,return_zone=rule.return_zone,
        note=rule.note,custom=custom~=nil}
    if not defer_notice then Notice.commit(c,kind,key,step,r.timers[step],now,'start',prior)end
    return true
end
function M.set_remaining(c,kind,key,step,minutes,now)
    if M.retired(kind,key,step)then return false end
    if not finite(minutes) or minutes<0 or minutes>43200 then return false end
    now=now or os.time();if not finite(now)then return false end
    local rule=M.rule(kind,key,step)
    local old=M.get(c,kind,key,step)
    local custom=not rule and {kind='duration',seconds=minutes*60} or nil
    local prior=Notice.retire(c,kind,key,step,old==nil)
    if not old and not M.start(c,kind,key,step,now,'manual remaining',custom,true) then return false end
    local t=M.get(c,kind,key,step);t.due=now+minutes*60;t.source='manual remaining'
    if t.zone_after then t.zoned=nil end
    Notice.commit(c,kind,key,step,t,now,old and 'correct' or 'start',prior)
    return true
end
function M.clear(c,kind,key,step)
    if M.retired(kind,key,step)then return false end
    local prior=Notice.retire(c,kind,key,step,false)
    local t=M.get(c,kind,key,step);if not t then return prior~=nil end
    M.record(c,kind,key).timers[step]=nil;return true
end
function M.trigger(c,kind,key,step,done,now,source)
    local changed=false
    for target,rules in pairs(Rules[kind] or {}) do for wait,rule in pairs(rules) do
        if rule.trigger_key==key and rule.trigger==step then
            if not done then
                changed=Notice.retire(c,kind,target,wait,true)~=nil or changed
                changed=M.clear(c,kind,target,wait) or changed
            elseif not rule.manual_only and not M.get(c,kind,target,wait) then changed=M.start(c,kind,target,wait,now,source) or changed end
        end
    end end
    return changed
end
function M.countdown(seconds)
    seconds=math.max(0,math.ceil(seconds));local h=math.floor(seconds/3600)
    return (h>0 and (h..'h ') or '')..string.format('%02dm %02ds',math.floor(seconds/60)%60,seconds%60)
end
function M.status(c,kind,key,step,now)
    local t=M.get(c,kind,key,step);local rule=M.rule(kind,key,step)
    if not t and not rule then return nil end
    now=now or os.time();local remaining=t and finite(t.due) and finite(now) and math.max(0,t.due-now) or nil
    local president=kind=='mission' and key=='toau:2' and step=='wait'
    local assertion=president and Notice.zone(c,kind,key,step)
    local zone_required=president or t and t.zone_required or not t and rule and rule.zone~=nil
    local recorded=t and t.zoned==true or assertion~=nil and assertion~=false
    local zone=zone_required and not recorded or false
    local prefix=t and t.clock=='vana' and 'Vana-day estimate: ' or 'Wait estimate: '
    if t and t.clock=='jst' and t.source~='manual remaining' and finite(t.due) and (t.due+32400)%86400==0 then prefix='JP-midnight estimate: ' end
    local label=not t and 'Wait clock not started - time unknown' or remaining and (remaining>0 and prefix..M.countdown(remaining) or president and 'Wait elapsed - check Naja' or 'Wait elapsed - check NPC') or 'Wait time unknown - set known remaining'
    local zone_label=zone_required and (recorded and ('Zone change recorded'..(assertion and ' (you confirmed)' or '')) or 'Zone change not recorded') or nil
    local source=t and ({manual='Manual start',['manual remaining']='Manual remaining correction',['manual checkpoint']='Explicit manual checkpoint',['confirmed checkpoint']='Live mapped checkpoint'})[t.source] or nil
    if t and not source then source='Recorded estimate; origin unconfirmed' end
    if t and t.clock=='jst' and t.source=='manual remaining' then source=source..'; JP-midnight rule; manually corrected' end
    local clock_label=label
    if zone_label then label=label..' | '..zone_label end
    local compact=label
    if kind=='mission' and key=='toau:5' and step=='wait'then compact='Optional wait: '..(remaining and (remaining>0 and M.countdown(remaining) or 'elapsed - check palace') or t and 'time unknown' or 'not started')end
    if president then compact='Time: '..(remaining and (remaining>0 and M.countdown(remaining) or 'elapsed - check Naja') or 'unknown')..' | Zone: '..(recorded and 'recorded' or 'not recorded')end
    return {label=label,compact_label=compact,clock_label=clock_label,source_label=source,zone_label=zone_label,
        check_label=president and 'Return to Naja to check.' or 'Check the NPC.',
        remaining=remaining,elapsed=remaining==0,zone_pending=zone,timer=t,zone_assertion=assertion}
end
-- Show an already-running wait while its preceding gathering step is current.
function M.for_step(c,kind,key,step,now)
    local st=M.status(c,kind,key,step,now);if st and st.timer then return st,step end
    local rows=kind=='quest' and c.quest_steps and c.quest_steps.progress or kind=='mission' and c.mission_steps or kind=='task' and c.planner and c.planner.tasks
    local r=rows and rows[key];local best,best_id
    for id,t in pairs(r and r.timers or {}) do
        if not M.retired(kind,key,id) and not (r.done and r.done[id]) and (not best or (tonumber(t.started) or 0)<(tonumber(best.timer.started) or 0) or t.started==best.timer.started and id<best_id) then
            best=M.status(c,kind,key,id,now);best_id=id
        end
    end
    if best then return best,best_id end
    return st,st and step
end
function M.reset_live() M.context={} end
function M.refresh(c,core,now)
    now=now or os.time();local zone
    local ok=pcall(function()
        local m=core:GetMemoryManager();local p=m:GetPlayer()
        if p:GetIsZoning()==0 and p:GetMainJobLevel()>0 then zone=m:GetParty():GetMemberZone(0) end
    end)
    M.context={at=now,zone=ok and zone or nil}
    if not zone or zone<=0 then return false end
    local tok,time=pcall(require,'ffxi.time')
    if tok then pcall(function()
        local raw=time.get_game_time_raw();local h=time.get_game_hours(raw);local m=time.get_game_minutes(raw)
        if finite(h) and h>=0 and h<24 and finite(m) and m>=0 and m<60 then M.context.vana_seconds=h*3600+m*60 end
    end) end
    local changed=false
    local groups={{'quest',c.quest_steps and c.quest_steps.progress or {}},{'mission',c.mission_steps or {}},{'task',c.planner and c.planner.tasks or {}}}
    for _,group in ipairs(groups) do for key,r in pairs(group[2]) do for step,t in pairs(type(r)=='table' and r.timers or {}) do
        if not M.retired(group[1],key,step) and t.zone_required and not t.zoned then
            local zone_ok=t.start_zone and zone~=t.start_zone
            if t.zone_after then zone_ok=t.last_zone and zone~=t.last_zone and (not t.return_zone or zone==t.return_zone) and finite(t.due) and now>=t.due end
            if zone_ok then t.zoned=true;changed=true end
            if t.last_zone~=zone then t.last_zone=zone;changed=true end
        end
    end end end
    return changed
end
return M
