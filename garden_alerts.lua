-- Local, optional reminders for the last server-reported NEXT CHECK, never wilt.
local D=require('garden_data')
local M={thresholds={3600,1800,300}}
function M.ensure(g)
    if type(g.check_alerts)~='table' or type(g.check_alerts[1])~='boolean' then g.check_alerts={false} end
    if type(g.check_notified)~='table' then g.check_notified={} end
end
function M.state(p,now,live)
    local state='unknown'
    if p and p.installed then
        if p.dried or p.stage==11 then state='wilt'
        elseif p.stage==0 then state='empty'
        elseif p.stage==10 then state='harvest'
        elseif p.stage==4 or p.stage==7 then state='feedready'
        elseif D.stages[p.stage] then state='growing' end
    end
    local due=p and p.installed and not p.dried and type(p.stage)=='number' and p.stage>0 and p.stage<10
        and type(p.next_at)=='number' and p.next_at>0 and now>=p.next_at or false
    local stale=p and (not live or not p.seen_at or now<p.seen_at or now-p.seen_at>300) or false
    return state,due,stale
end
local function next_checks(c,ctx,now,skip)
    -- Check owner before even initializing settings. A login/loading mismatch is silent.
    if type(now)~='number' or now~=now or now%1~=0 or now<0 then return false end
    local rank=c.mog_rank
    if type(rank)~='table' or type(rank.owner)~='string' or not ctx or ctx.owner~=rank.owner
        or type(ctx.zone)~='number' or ctx.zone<1 or ctx.zone>65535 then return false end
    local g=rank.garden;if type(g)~='table' then return false end
    M.ensure(g);if not g.check_alerts[1] then return false end
    local groups,changed,active={},false,{}
    for _,p in pairs(g.pots or {}) do
        if p.installed and not p.dried and type(p.stage)=='number' and p.stage>0 and p.stage<10
            and type(p.next_at)=='number' and p.next_at>0 and type(p.planted)=='number' and p.planted>0 then
            -- Stage is server-observed; a timestamp change alone is a reschedule.
            -- Keep only the current stage of each recorded pot, bounding this ledger
            -- by current verified slots rather than all historical plant cycles.
            local key=D.key(p)..':'..D.cycle(p)..':stage:'..p.stage
            active[key]=true
            local delta=p.next_at-now
            -- No retrospective threshold burst on login or after a clock jump.
            if not (skip and skip[D.key(p)]) and delta>0 and delta<=3600 then
                local threshold=delta<=300 and 300 or delta<=1800 and 1800 or 3600
                local seen=g.check_notified[key];if type(seen)~='table' then seen={};g.check_notified[key]=seen end
                if not seen[tostring(threshold)] then
                    groups[threshold]=groups[threshold] or {};table.insert(groups[threshold],D.location(p))
                    -- Mark skipped wider thresholds too; reschedules must not replay them.
                    for _,t in ipairs(M.thresholds)do if t>=threshold then seen[tostring(t)]=true end end
                    changed=true
                end
            end
        end
    end
    for key in pairs(g.check_notified)do if not active[key] then g.check_notified[key]=nil;changed=true end end
    local lines={}
    for _,t in ipairs(M.thresholds)do if groups[t] then
        table.sort(groups[t]);lines[#lines+1]=string.format('%s: %s',t==3600 and 'within 1h' or t==1800 and 'within 30m' or 'within 5m',table.concat(groups[t],', '))
    end end
    return changed,#lines>0 and ('Garden next check '..table.concat(lines,' | ')..'. Last server observation; not a wilt deadline. /pq garden') or nil
end
function M.poll(c,ctx,now)
    local changed,attention,skip=require('garden_attention').poll(c,ctx,now)
    local timer_changed,timer=next_checks(c,ctx,now,skip)
    -- One chat line at most, even when a different pot has a timed check due.
    return changed or timer_changed,attention and (timer and (attention..' | '..timer) or attention) or timer
end
return M
