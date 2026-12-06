-- Read-only reference: learned spells never imply an equipped set or active trait.
local D=require('blue_traits_data');local P=require('progression')
local M={traits={},by_spell={}}
for category,t in pairs(D.traits)do
    local group={category=category,name=t.name,effect=t.effect,needed=t.needed,spells={},combos={}}
    for id,d in pairs(D.spells)do
        local r=P.by_id['spell:'..id]
        if d.category==category and r and r.kind=='blue' then group.spells[#group.spells+1]=r end
    end
    table.sort(group.spells,function(a,b)return a.spell_id<b.spell_id end)
    -- Minimal sufficient subsets, computed once; no per-frame powerset scan.
    local chosen={}
    local function visit(start,weight,cost,level)
        if weight>=t.needed then
            for _,r in ipairs(chosen)do if weight-D.spells[r.spell_id].weight>=t.needed then return end end
            local combo={spells={},cost=cost,level=level}
            for _,r in ipairs(chosen)do combo.spells[#combo.spells+1]=r end
            group.combos[#group.combos+1]=combo;return
        end
        for n=start,#group.spells do
            local r=group.spells[n];local d=D.spells[r.spell_id]
            chosen[#chosen+1]=r;visit(n+1,weight+d.weight,cost+d.cost,math.max(level,r.jobs.BLU));chosen[#chosen]=nil
        end
    end
    visit(1,0,0,0)
    table.sort(group.combos,function(a,b)
        if a.level~=b.level then return a.level<b.level end
        if a.cost~=b.cost then return a.cost<b.cost end
        local function key(v)local s={};for _,r in ipairs(v.spells)do s[#s+1]=r.id end;return table.concat(s,':')end
        return key(a)<key(b)
    end)
    for _,r in ipairs(group.spells)do M.by_spell[r.spell_id]=group end
    M.traits[#M.traits+1]=group
end
table.sort(M.traits,function(a,b)return a.name<b.name end)
-- A caller owns this sample for one draw only; nothing is retained by the module.
function M.sample(ctx)
    local c=ctx and ctx.config;local state=ctx and ctx.state
    local sample={ctx=ctx,config=c,state=state,owner=state and state.owner,learned={}}
    return sample
end
function M.valid(ctx,sample)
    local c=ctx and ctx.config;local state=ctx and ctx.state
    if not sample or sample.invalid then return false end
    if sample.ctx~=ctx or sample.config~=c or sample.state~=state or not c or not state
        or ctx.recommendation_ready~=true or state.bound_config~=c
        or not c.mog_rank or type(state.owner)~='string' or state.owner==''
        or c.mog_rank.owner~=state.owner or sample.owner~=state.owner then
        sample.invalid=true;sample.learned={};sample.current=nil;return false
    end
    if not sample.sampled then
        sample.sampled=true
        sample.current=require('blue_use_level').context(c,ctx)
        -- The host callback may have changed the binding while being sampled.
        return M.valid(ctx,sample)
    end
    return sample.current~=nil
end
function M.current(ctx,sample)
    return M.valid(ctx,sample) and sample.current or nil
end
function M.learned(ctx,r,sample)
    sample=sample or M.sample(ctx)
    if not M.valid(ctx,sample) then return 'Unknown' end
    if sample.learned[r.id] then return sample.learned[r.id] end
    local s=require('blue_collection').status(ctx.config,r)
    if not M.valid(ctx,sample) then return 'Unknown' end
    local label=s.confirmed and 'Learned' or s.missing and 'Not learned' or s.noted and 'Personal note only' or 'Unknown'
    sample.learned[r.id]=label;return label
end
function M.combos(group,id)
    if not id then return group.combos end
    local out={}
    for _,v in ipairs(group.combos)do for _,r in ipairs(v.spells)do if r.spell_id==id then out[#out+1]=v;break end end end
    return out
end
return M
