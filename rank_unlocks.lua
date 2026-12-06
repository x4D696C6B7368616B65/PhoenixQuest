-- Character-owned earned unlock ledger. Presentation never selects a title or palette.
local R=require('mog_rank')
local M={live=setmetatable({},{__mode='k'}),duration=10}
function M.state(c)
    local p=R.ensure(c)
    if type(p.unlocks)~='table' or p.unlocks.owner~=p.owner then
        p.unlocks={owner=p.owner,seen={},unread={},recent={}}
    end
    local s=p.unlocks
    if type(s.seen)~='table'then s.seen={};s.initialized=false end
    if type(s.unread)~='table'then s.unread={}end
    if type(s.recent)~='table'then s.recent={}end
    if type(s.tab_pending)~='table'then s.tab_pending={};for id in pairs(s.unread)do s.tab_pending[id]=true end end
    return p.unlocks
end
function M.observe(c,current)
    local p=R.ensure(c);if not p.owner then return false end
    local s=M.state(c);local changed=false;local added={}
    if not s.initialized then
        for id in pairs(current)do s.seen[id]=true end
        s.initialized=true;return true
    end
    for id,row in pairs(current)do
        if not s.seen[id]then
            row.at=os.time();s.seen[id]=true;s.tab_pending[id]=true;s.unread[id]=row;s.recent[id]=row;added[#added+1]=row;changed=true
        end
    end
    if #added>0 then
        local now=os.time();local live=M.live[c]
        if not live or live.owner~=p.owner or now<live.at or now-live.at>=M.duration then
            live={owner=p.owner,at=now,titles=0,themes=0};M.live[c]=live
        end
        for _,row in ipairs(added)do
            live.titles=live.titles+(row.title and 1 or 0)
            live.themes=live.themes+(row.theme and 1 or 0)
        end
    end
    return changed
end
function M.notice(c,now)
    local n=M.live[c];now=now or os.time()
    if not n or n.owner~=R.ensure(c).owner then return end
    if now<n.at or now-n.at>=M.duration then M.live[c]=nil;return end
    if n.titles>0 and n.themes>0 then return 'New title and theme unlocked! | Hall of Mastery'
    elseif n.titles>0 then return 'New title unlocked! | Hall of Mastery'
    elseif n.themes>0 then return 'New theme unlocked! | Hall of Mastery'end
end
-- Shared presentation predicate: stored history is retained even when an old
-- zero-action starter is no longer eligible for a row or unread indicator.
function M.eligible(c,id)
    local key,index;if type(id)=='string'then key,index=id:match('^(.+):(%d+)$')end
    if not key then return true end
    index=tonumber(index)
    if key=='rank'then return index>=1 and index<=R.reward_tier(c)
    elseif key=='taxi'then return index>=1 and index<=require('tele_taxi').reward_tier(c)
    elseif require('activity_ranks').data[key]then return index>=1 and index<=require('activity_ranks').earned(c,key)end
    return true
end
function M.rows(c,include_read)
    local s=M.state(c);local source={}
    if include_read then for id,row in pairs(s.recent)do source[id]=row end end
    for id,row in pairs(s.unread)do source[id]=row end
    local rows={}
    for id,row in pairs(source)do
        if M.eligible(c,id) and type(id)=='string' and type(row)=='table' and type(row.name)=='string' and (row.title or row.theme)then
            rows[#rows+1]={id=id,row=row}
        end
    end
    table.sort(rows,function(a,b)
        local aa=tonumber(a.row.at) or 0;local bb=tonumber(b.row.at) or 0
        if aa~=bb then return aa>bb end;return a.id<b.id
    end)
    return rows
end
function M.count(c)return #M.rows(c)end
function M.tab_count(c)local n=0;for id,v in pairs(M.state(c).tab_pending)do if v==true and M.eligible(c,id) then n=n+1 end end;return n end
function M.tab_seen(c)local s=M.state(c);if next(s.tab_pending)==nil then return false end;s.tab_pending={};return true end
function M.is_unread(c,id)return type(id)=='string' and M.eligible(c,id) and M.state(c).unread[id]~=nil end
function M.reward_id(row)
 if type(row)~='table' or not row.earned then return nil end
 local prefix=row.kind=='rank' and 'rank' or row.kind=='taxi' and 'taxi' or row.kind=='activity' and row.key
 if type(prefix)=='string' and type(row.index)=='number'then return prefix..':'..row.index end
end
function M.viewed(c,id)
    local s=M.state(c);if not s.unread[id]then return false end
    s.unread[id]=nil
    local kept=0
    for _,entry in ipairs(M.rows(c,true))do
        if not s.unread[entry.id]then
            kept=kept+1;if kept>10 then s.recent[entry.id]=nil end
        end
    end
    return true
end
return M
