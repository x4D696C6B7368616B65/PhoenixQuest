-- Encounter ledger: an own claim is valuable, but it pays only on a credited kill.
local R=require('mog_rank');local D=require('nm_data');local B=require('rank_boost')
local M={data=D,bases={75,150,300,500},tiers={'Routine','Notable','Challenging','Major'}}
function M.ensure(c,now)
    local p=R.ensure(c);if type(p.hunts)~='table'then p.hunts={}end
    local h=p.hunts
    for _,k in ipairs({'records','recent','receipts'})do if type(h[k])~='table'then h[k]={}end end
    h.sequence=tonumber(h.sequence) or 0
    local day=require('rank_clock').day(now)
    if now==nil and type(h.day)=='table' and type(h.day.key)=='string'then return h end
    if type(h.day)~='table' or type(h.day.key)~='string' or h.day.key<day then h.day={key=day,claims={},count=0}end
    return h
end
function M.record(c,key,now)
    if not D.rows[key]then return end
    local h=M.ensure(c,now);local r=h.records[key]
    if not r then r={claims=0,party_claims=0,kills=0,samples=0,loot={}};h.records[key]=r end
    return r
end
function M.claim(c,key,personal,now)
    if not R.ensure(c).owner then return false end
    local r=M.record(c,key,now);if not r then return false end
    local k=personal and 'claims' or 'party_claims';r[k]=r[k]+1;return true
end
function M.pop(c,key,receipt,now)
    if not R.ensure(c).owner or not receipt or receipt.owner~=R.ensure(c).owner then return false end
    local r=M.record(c,key,now);if not r then return false end
    r.pops=(r.pops or 0)+1;r.last_pop=now;r.last_popper=receipt.owner:match(':(.+)$')
    r.pop_items=r.pop_items or {}
    for id,qty in pairs(receipt.items)do local k=tostring(id);r.pop_items[k]=(r.pop_items[k] or 0)+qty end
    return true
end
function M.kill(c,key,personal,now,tier,source)
    if not R.ensure(c).owner then return end
    now=now or os.time();local r=M.record(c,key,now);if not r then return end
    local h=M.ensure(c,now);local base=M.bases[tier] or M.bases[D.rows[key].tier];r.tier=tier or D.rows[key].tier;r.kills=r.kills+1;r.last=now
    if not r.first then r.first=now;h.rank_points=(h.rank_points or 0)+base;R.fixed_award(c,base,'nm',D.rows[key].name..' first victory',now,false)end
    if personal and h.day.key==require('rank_clock').day(now) and not h.day.claims[key]then
        h.rank_points=(h.rank_points or 0)+base;h.day.claims[key]=true;h.day.count=h.day.count+1;B.hunter(c,h.day.count,now)
        R.hunt_award(c,base,D.rows[key].name..(source=='pop' and ' pop victory' or ' claim victory'),now)
    end
    h.sequence=h.sequence+1;return h.sequence
end
function M.sample(c,key,drops,now)
    local r=M.record(c,key,now);if not r then return false end
    r.samples=r.samples+1
    local ids={};for _,id in ipairs(D.rows[key].items)do ids[id]=true end
    for id in pairs(drops)do ids[id]=true end
    for id in pairs(ids)do
        local k=tostring(id);local item=r.loot[k] or {drops=0,quantity=0,received=0,dry=0,longest=0};r.loot[k]=item
        local n=drops[id] or 0
        if n>0 then item.drops=item.drops+1;item.quantity=item.quantity+n;item.dry=0
        else item.dry=item.dry+1;item.longest=math.max(item.longest,item.dry)end
    end
    return true
end
function M.received(c,key,id,quantity,now)
    local r=M.record(c,key,now);if not r then return false end
    local k=tostring(id);local item=r.loot[k] or {drops=0,quantity=0,received=0,dry=0,longest=0};r.loot[k]=item
    item.received=item.received+quantity;return true
end
return M
