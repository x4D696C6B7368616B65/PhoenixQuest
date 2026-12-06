-- Grouped local reminders from verified current garden observations.
local M={settle_seconds=10,max_wait_seconds=30,cooldown_seconds=60}
function M.ensure(g)
    if type(g.attention_alerts)~='table' or type(g.attention_alerts[1])~='boolean' then g.attention_alerts={true} end
    if type(g.attention_notified)~='table' then g.attention_notified={} end
    if type(g.attention_touched)~='table' then g.attention_touched={} end
end
function M.reset()M.pending=nil;M.owner=nil;M.zone=nil;M.config=nil end
M.reset()
local function valid_slot(key)
    if type(key)~='string' then return false end
    local bag,slot=key:match('^(%d+):(%d+)$');bag,slot=tonumber(bag),tonumber(slot)
    return (bag==1 or bag==9) and slot and slot>=1 and slot<=80
end
function M.poll(c,ctx,now)
    local rank=type(c)=='table' and c.mog_rank
    if type(now)~='number' or now~=now or now%1~=0 or now<0 or type(rank)~='table'
        or type(rank.owner)~='string' or not ctx or ctx.owner~=rank.owner
        or type(ctx.zone)~='number' or ctx.zone%1~=0 or ctx.zone<1 or ctx.zone>65535 then M.reset();return false end
    local g=rank.garden;if type(g)~='table' then M.reset();return false end
    if M.owner~=ctx.owner or M.zone~=ctx.zone or M.config~=c then M.reset();M.owner=ctx.owner;M.zone=ctx.zone;M.config=c end
    M.ensure(g)
    if not g.attention_alerts[1] then M.pending=nil;return false end
    local observed=require('garden_journal').attention_state(c,ctx,now)
    if not observed then M.pending=nil;return false end
    local changed=false
    for _,ledger in ipairs({g.attention_notified,g.attention_touched})do
        for key in pairs(ledger)do if not valid_slot(key) then ledger[key]=nil;changed=true end end
    end
    local unseen,signature,skip={}, {}, {}
    for key,p in pairs(observed)do
        local seen=g.attention_notified[key]
        local same=type(seen)=='table' and seen.cycle==p.cycle and seen.stage==p.stage
        if p.examine or p.feed then skip[key]=true end
        local examine=p.examine and not (same and seen.examine)
        local feed=p.feed and not (same and seen.feed)
        if examine or feed then
            unseen[key]={cycle=p.cycle,stage=p.stage,examine=examine,feed=feed}
            signature[#signature+1]=key..':'..p.cycle..':'..p.stage..':'..tostring(examine)..':'..tostring(feed)
        end
    end
    if #signature==0 then M.pending=nil;return changed,nil,skip end
    table.sort(signature);local token=table.concat(signature,'|');local pending=M.pending
    if not pending or now<pending.first or now<pending.changed then pending={first=now,changed=now,token=token};M.pending=pending
    elseif pending.token~=token then pending.token=token;pending.changed=now end
    if now-pending.changed<M.settle_seconds and now-pending.first<M.max_wait_seconds then return changed,nil,skip end
    local last=tonumber(g.attention_last_at)
    if last and last>now then g.attention_last_at=now;last=now;changed=true end
    if last and now-last<M.cooldown_seconds then return changed,nil,skip end
    -- Do not interrupt an acknowledged care interaction's in-flight updates.
    local journal=require('garden_journal')
    if journal.pending and journal.pending.at and now>=journal.pending.at and now-journal.pending.at<=15 then return changed,nil,skip end
    local examine,feed,total=0,0,0
    for key,p in pairs(unseen)do
        local seen=g.attention_notified[key]
        if type(seen)~='table' or seen.cycle~=p.cycle or seen.stage~=p.stage then seen={cycle=p.cycle,stage=p.stage};g.attention_notified[key]=seen end
        if p.examine then examine=examine+1;seen.examine=true end
        if p.feed then feed=feed+1;seen.feed=true end
        total=total+1
    end
    g.attention_last_at=now;M.pending=nil
    local task=examine>0 and (feed>0 and 'examine and feed' or 'examine') or 'feed'
    local detail=examine>0 and feed>0 and string.format(' (%d to examine, %d to feed)',examine,feed) or ''
    return true,string.format('Garden: %s your plants. %d pot%s %s attention%s. /pq garden',task,total,total==1 and '' or 's',total==1 and 'needs' or 'need',detail),skip
end
return M
