-- Saved personal ENM observations. A held key item never implies entry or victory.
local Data=require('recurring_data')
local M={groups=Data.groups,live={}}
local map={};for _,g in ipairs(M.groups) do map[g.id]=g end
local function number(v,lo,hi) return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
function M.ensure(c)
    c.enm=c.enm or {};local p=c.enm
    p.records=p.records or {};p.selected=p.selected or {0}
    if not number(p.selected[1],0,#M.groups-1) then p.selected={0} end
    return p
end
function M.record(c,id)
    if not map[id] then return nil end
    local p=M.ensure(c);p.records[id]=p.records[id] or {hours=120,basis='entry',history={}}
    local r=p.records[id]
    if not number(r.hours,1,720) then r.hours=120 end
    if r.basis~='pickup' and r.basis~='entry' then r.basis='entry' end
    r.history=r.history or {};return r
end
local fields={'hours','basis','picked_at','entered_at','reward_at','held','due','origin','clock_at'}
local function push(r)
    local old={};for _,k in ipairs(fields) do old[k]=r[k] end
    r.history[#r.history+1]=old;while #r.history>20 do table.remove(r.history,1) end
end
function M.configure(c,id,hours,basis)
    local r=M.record(c,id)
    if not r or not number(hours,1,720) or (basis~='entry' and basis~='pickup') then return false end
    if r.hours==hours and r.basis==basis then return false end
    push(r);r.hours=hours;r.basis=basis;return true
end
function M.mark(c,id,action,at)
    local r=M.record(c,id)
    if not r or not number(at,0,9999999999) or not ({pickup=true,entry=true,reward=true,missing=true,clear=true})[action] then return false end
    push(r)
    if action=='pickup' then
        r.picked_at=at;r.entered_at=nil;r.reward_at=nil;r.held=true
        r.due=r.basis=='pickup' and at+r.hours*3600 or nil
        r.origin=r.due and 'pickup' or nil;r.clock_at=r.due and at or nil
    elseif action=='entry' then
        r.entered_at=at;r.reward_at=nil;r.held=false
        if r.basis=='entry' and r.origin~='npc_reported' then r.due=at+r.hours*3600;r.origin='entry';r.clock_at=at end
    elseif action=='reward' then r.reward_at=at;require('mog_rank').event(c,'enm:'..id,at,at)
    elseif action=='missing' then r.held=false
    else
        r.picked_at=nil;r.entered_at=nil;r.reward_at=nil;r.held=nil;r.due=nil;r.origin=nil;r.clock_at=nil
    end
    return true
end
function M.report_remaining(c,id,hours,now)
    local r=M.record(c,id)
    if not r or type(hours)~='number' or hours~=hours or hours<0 or hours>720 or not number(now,0,9999999999) then return false end
    push(r);r.due=now+math.floor(hours*3600);r.origin='npc_reported';r.clock_at=now;return true
end
function M.undo(c,id)
    local r=M.record(c,id);local old=r and table.remove(r.history)
    if not old then return false end
    for _,k in ipairs(fields) do r[k]=old[k] end;return true
end
function M.reset_live() M.live={} end
function M.refresh(core)
    local next_live={}
    local ok,p=pcall(function()
        local player=core:GetMemoryManager():GetPlayer()
        if player:GetIsZoning()~=0 or player:GetMainJobLevel()<=0 then return nil end
        return player
    end)
    if ok and p then
        for _,g in ipairs(M.groups) do
            local valid,value=pcall(function()return p:HasKeyItem(g.key_item)end)
            if valid and type(value)=='boolean' then next_live[g.id]=value end
        end
    end
    M.live=next_live
end
function M.status(c,id,now)
    local r=M.record(c,id);if not r then return nil end
    local held,origin=M.live[id],'live key item'
    if held==nil then held=r.held;origin='your note' end
    local cooldown=r.due and math.max(0,r.due-now) or nil
    local label=held==true and 'Entry item held' or (cooldown and cooldown>0 and 'Cooling down' or (cooldown==0 and 'Check pickup' or 'Check NPC'))
    return {label=label,held=held,held_origin=origin,remaining=cooldown,due=r.due,clock_origin=r.origin,
        tracked=r.tracked==true,record=r}
end
function M.track(c,id,on)
    local r=M.record(c,id);if not r or type(on)~='boolean' or (r.tracked==true)==on then return false end
    r.tracked=on or nil;return true
end
return M
