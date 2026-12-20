-- Read-only atlas of every minimal BLU set for every reachable trait rank.
-- Uses the same mapped Phoenix receipt data as the Equipped panel. Extra
-- spells do not create different routes or prevent a route from activating.
local Reference=require('blue_traits')
local D=require('blue_equipped_data')
local M={groups={},by_cat={},by_spell={},routes=0,ranks=0}
local ready=false
local function budget(level)
    -- Phoenix blueutils::GetTotal{Slots,BlueMagicPoints}, before merits.
    local step=math.floor((level-1)/10)
    return math.min(step*5+10,55),math.min(step*2+6,20)
end
local function earliest(level,cost,count)
    for l=level,75 do
        local points,slots=budget(l)
        if count<=slots and cost<=points then return l,false end
    end
    local points,slots=budget(75)
    if count<=slots and cost<=points+5 then return 75,true end
end
local function combos(group,tier)
    local routes={}
    local spells,remaining={},{}
    for _,r in ipairs(group.spells)do
        local d=D.spells[r.spell_id]
        if d and d.category==group.category and d.weight>0 and d.level<=75 then
            spells[#spells+1]={row=r,id=r.spell_id,name=r.name,level=d.level,weight=d.weight,cost=d.cost}
        end
    end
    remaining[#spells+1]=0
    for n=#spells,1,-1 do remaining[n]=spells[n].weight+remaining[n+1] end
    local chosen={}
    local function walk(start,weight,cost,level)
        if weight>=tier.need then
            for _,s in ipairs(chosen)do if weight-s.weight>=tier.need then return end end
            local first,merit=earliest(level,cost,#chosen)
            if first then
                local rows,ids={},{}
                for n,s in ipairs(chosen)do rows[n]=s;ids[n]=s.id end
                local key=table.concat(ids,':')
                routes[#routes+1]={id=group.category..':'..tier.need..':'..key,key=key,spells=rows,
                    cost=cost,level=first,merit=merit,weight=weight}
            end
            return
        end
        if start>#spells or weight+remaining[start]<tier.need or cost>=50 or #chosen>=20 then return end
        for n=start,#spells do
            local s=spells[n]
            if cost+s.cost<=50 then
                chosen[#chosen+1]=s
                walk(n+1,weight+s.weight,cost+s.cost,math.max(level,s.level))
                chosen[#chosen]=nil
            end
        end
    end
    walk(1,0,0,1)
    table.sort(routes,function(a,b)
        if a.level~=b.level then return a.level<b.level end
        if a.merit~=b.merit then return not a.merit end
        if a.cost~=b.cost then return a.cost<b.cost end
        if #a.spells~=#b.spells then return #a.spells<#b.spells end
        return a.key<b.key
    end)
    return routes
end
function M.catalog()
    if ready then return M end
    local priority={[2]=1,[14]=2} -- Quick tests for the two common auto traits.
    for _,g in ipairs(Reference.traits)do
        local section={category=g.category,name=g.name,group=g,ranks={},first=g.needed,total=0}
        for _,rank in ipairs(D.tiers[g.category] or {})do
            local routes=combos(g,rank)
            if #routes>0 then
                local block={need=rank.need,rank=rank.rank,routes=routes,
                    title=rank.rank>0 and ('Rank '..rank.rank) or 'Base rank'}
                section.ranks[#section.ranks+1]=block
                section.total=section.total+#routes
                for n,r in ipairs(routes)do
                    r.number=n
                    for _,s in ipairs(r.spells)do
                        if not M.by_spell[s.id]then M.by_spell[s.id]={section=section,route=r}end
                    end
                end
            end
        end
        if #section.ranks>0 then
            M.by_cat[g.category]=section;M.groups[#M.groups+1]=section
            M.routes=M.routes+section.total;M.ranks=M.ranks+#section.ranks
        end
    end
    table.sort(M.groups,function(a,b)
        local x,y=priority[a.category] or 3,priority[b.category] or 3
        return x==y and a.name<b.name or x<y
    end)
    for n,t in ipairs(M.groups)do t.index=n end
    ready=true
    return M
end
function M.trait_state(section,set)
    if not set then return 'unknown' end
    local weight=set.weights[section.category] or 0
    local rank
    for _,tier in ipairs(section.ranks)do if weight>=tier.need then rank=tier end end
    if rank then return 'active',rank,weight end
    return set.unmapped>0 and 'unknown' or 'inactive',nil,weight
end
function M.spell_state(spell,set)
    if not set then return 'unknown' end
    local e=set.by_id[spell.id]
    if not e then return 'missing' end
    return e.level_ok and 'set' or 'level'
end
function M.route_state(route,set)
    if not set then return 'unknown',0 end
    local count=0
    for _,spell in ipairs(route.spells)do
        if M.spell_state(spell,set)=='set' then count=count+1 end
    end
    return count==#route.spells and 'active' or 'inactive',count
end
return M
