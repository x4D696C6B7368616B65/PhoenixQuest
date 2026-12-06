-- Transient popup queue; the share inbox owns invitations and read markers.
local Share=require('quest_share')
local M={}
function M.ensure(c)
    local s=Share.ensure(c)
    if type(s.notifications)~='table'then s.notifications={}end
    local p=s.notifications
    for _,k in ipairs({'popups','marker'})do if type(p[k])~='table' or type(p[k][1])~='boolean'then p[k]={true}end end
    local n=type(p.seconds)=='table' and p.seconds[1]
    if type(n)~='number' or n~=n or n%1~=0 or n<3 or n>60 then p.seconds={7}end
    return p
end
function M.reset()
    require('invite_sound').stop()
    require('invite_sound').clear_pending()
    M.live=nil
end
local function live(c)
    local owner=Share.ensure(c).owner
    if not M.live or M.live.config~=c or M.live.owner~=owner then require('invite_sound').cancel();M.live={config=c,owner=owner,queue={}}end
    return M.live
end
function M.group_id(r)return r.local_test and (r.test_group or r.id) or r.key end
function M.counts(c)
    local total,unread=0,0
    for _,g in ipairs(Share.groups(c))do
        total=total+1
        for _,r in ipairs(g.records)do if not r.notification_read then unread=unread+1;break end end
    end
    return total,unread
end
function M.enqueue(c,r)
    if not r then return false end
    local s=live(c);local id=M.group_id(r)
    if s.current and s.current.id==id then return false end
    for _,queued in ipairs(s.queue)do if queued==id then return false end end
    if not r.local_test and not M.ensure(c).popups[1]then return false end
    s.queue[#s.queue+1]=id;return true
end
function M.hide(c,id)
    require('invite_sound').cancel(c,id)
    require('invite_sound').clear_pending(c,id)
    local s=live(c)
    if s.current and (not id or s.current.id==id)then s.current=nil end
    if id then for n=#s.queue,1,-1 do if s.queue[n]==id then table.remove(s.queue,n)end end end
end
function M.read(c,id)
    local changed=false
    for _,g in ipairs(Share.groups(c))do if not id or g.id==id then
        M.hide(c,g.id)
        for _,r in ipairs(g.records)do
            if not r.notification_read then r.notification_read=true;if not r.local_test then changed=true end end
        end
    end end
    return changed
end
function M.dismiss(c,group)
    M.hide(c,group.id)
    if group.records[1].local_test then Share.dismiss_test(group.id);return false end
    return Share.dismiss_entry(c,group.key)
end
function M.current(c,now,clock_now)
    local s=live(c);local p=M.ensure(c);local groups={}
    require('invite_sound').guard(c)
    for _,g in ipairs(Share.groups(c))do groups[g.id]=g end
    local function eligible(id)return groups[id] and (p.popups[1] or groups[id].records[1].local_test)end
    if s.current and not eligible(s.current.id)then M.hide(c,s.current.id)end
    for n=#s.queue,1,-1 do if not eligible(s.queue[n])then
        require('invite_sound').clear_pending(c,s.queue[n])
        table.remove(s.queue,n)
    end end
    if not s.current and #s.queue>0 then s.current={id=table.remove(s.queue,1),remaining=p.seconds[1],last=now}end
    if s.current then
        local group=groups[s.current.id]
        if not s.current.audio_started then
            s.current.audio_started=true
            local duration=require('invite_sound').start_alert(c,group)
            if duration then
                s.current.remaining=math.max(s.current.remaining,duration)
                -- Rendering can take time for a full track. Start its lifetime after playback starts.
                if clock_now then s.current.last=clock_now()end
            end
            require('invite_sound').clear_pending(c,group.id)
        end
        return group,s.current,#s.queue
    end
end
function M.tick(c,now,hovered)
    local s=live(c);local current=s.current
    if not current or type(now)~='number' or now~=now then return end
    local elapsed=math.max(0,now-(current.last or now))
    if not hovered and not current.hovered then current.remaining=current.remaining-elapsed end
    current.last=now;current.hovered=hovered
    if current.remaining<=0 then M.hide(c,current.id)end
end
return M
