-- Inventory is the acquisition authority. Collection credit never expires.
local R=require('mog_rank');local D=require('trophy_data')
local M={data=D}
M.categories={'All treasures','Notable treasures','Notable weapons','Signature accessories','Crafted luxuries','Prestige armor','Fishing keepsakes','Relic weapons','Relic armor','Chocobo keepsakes','Leveling luxuries'}
function M.ensure(c)
    local p=R.ensure(c);if type(p.trophies)~='table'then p.trophies={}end
    local t=p.trophies
    if type(t.wing)~='table' or (t.wing[1]~=0 and t.wing[1]~=1)then t.wing={0}end
    for _,k in ipairs({'families','items'})do if type(t[k])~='table'then t[k]={}end end
    t.points=tonumber(t.points) or 0;t.earned_xp=tonumber(t.earned_xp) or 0
    if t.pickup_schema~=1 or type(t.pickups)~='number'then
        t.pickups=0
        for _,record in pairs(t.items)do
            if type(record)=='table'then record.pickups=1;t.pickups=t.pickups+1 end
        end
        t.pickup_schema=1
    end
    return t
end
function M.scan(c,counts,now)
    if type(counts)~='table' or not R.ensure(c).owner then return false end
    local t=M.ensure(c);local changed=false;now=now or os.time()
    for id,d in pairs(D)do
        if type(counts[id])=='number' and counts[id]>0 and not t.items[tostring(id)]then
            t.items[tostring(id)]={first=now,pickups=1};t.pickups=t.pickups+1;changed=true
            local f=t.families[d.family] or {points=0,earned=0};t.families[d.family]=f
            local delta=math.max(0,d.points-f.points)
            if delta>0 then
                f.points=d.points;t.points=t.points+delta
                R.fixed_award(c,delta,'collection',d.name..' collected',now,true)
            end
        end
    end
    return changed
end
-- A confirmed personal NM treasure win is separate from owning the item.
-- The observer calls this only after inventory also confirms possession.
function M.hunt_reward(c,id,now)
    local d=D[id];local t=M.ensure(c);local r=t.items[tostring(id)]
    if not d or not r or not R.ensure(c).owner then return false end
    local f=t.families[d.family];local delta=math.max(0,d.xp-f.earned)
    if delta<=0 then return false end
    f.earned=d.xp;t.earned_xp=t.earned_xp+delta;r.hunt_earned=true
    R.fixed_award(c,delta,'trophy',d.name..' NM trophy',now,false);return true
end
-- One row per permanent family, with all variants visible inside it.
function M.groups()
    if M.group_cache then return M.group_cache end
    local by_key={};local order={};for i,name in ipairs(M.categories)do order[name]=i end
    for id,d in pairs(D)do
        local g=by_key[d.family]
        if not g then g={key=d.family,category=d.category,items={},ids={},search='',points=0};by_key[d.family]=g end
        g.ids[tostring(id)]=true
        g.items[#g.items+1]={id=id,data=d};g.points=math.max(g.points,d.points)
        g.search=g.search..' '..d.name..' '..(d.search or '')..' '..tostring(id)
        if d.family_name then g.name=d.family_name end
    end
    local groups={}
    for _,g in pairs(by_key)do
        table.sort(g.items,function(a,b)return a.data.points==b.data.points and a.data.name<b.data.name or a.data.points<b.data.points end)
        g.name=g.name or g.items[1].data.name
        g.search=(g.search..' '..g.name..' '..g.category):lower():gsub('[%p%s]','')
        groups[#groups+1]=g
    end
    table.sort(groups,function(a,b)
        local ac,bc=order[a.category] or 100,order[b.category] or 100
        return ac==bc and a.name<b.name or ac<bc
    end)
    M.group_cache=groups;return groups
end
function M.browse(c,query,category,collected_only)
    local t=M.ensure(c);local rows={};local terms={}
    for word in tostring(query or ''):lower():gmatch('%S+')do
        local term=word:gsub('[%p%s]','');if term~=''then terms[#terms+1]=term end
    end
    for _,g in ipairs(M.groups())do
        local collected=false
        for _,item in ipairs(g.items)do if t.items[tostring(item.id)]then collected=true;break end end
        local matches=(not collected_only or collected) and (not category or category=='All treasures' or g.category==category)
        if matches then
            for _,term in ipairs(terms)do
                local found=term:match('^%d+$') and g.ids[term] or not term:match('^%d+$') and g.search:find(term,1,true)
                if not found then matches=false;break end
            end
        end
        if matches then rows[#rows+1]={group=g,collected=collected}end
    end
    return rows
end
return M
