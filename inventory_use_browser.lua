-- Inventory Uses presents the current scan's rows; it never reevaluates quest
-- logs or emits alerts. Keep the three mode results for the current inputs;
-- data/filter changes clear all modes; equivalent scans refresh row references.
local RF=require('recipe_filter')
local P=require('preferences')
local Costs=require('recipe_costs')
local Signature=require('recipe_signature')
local Seasonal=require('seasonal')
local I=require('inventory')
local M={}
local function scalar(v,field)
    if field then return type(v)=='table' and v[field]==true or false end
    local kind=type(v);if kind=='number' or kind=='boolean' or kind=='string' then return v end
end
local function same_map(t,old,field)
    if not old then return false end
    for k,v in pairs(t or {})do if scalar(v,field)~=old[k] then return false end end
    for k,v in pairs(old)do if scalar(t and t[k],field)~=v then return false end end
    return true
end
local function snapshot(t,field)
    local out={};for k,v in pairs(t or {})do out[k]=scalar(v,field)end;return out
end
local function same_list(a,b)
    if not b or #a~=#b then return false end
    for n,v in ipairs(a)do if v~=b[n] then return false end end;return true
end
-- Bundled definition maps are immutable between source scans. Replacing a map,
-- definition, source row or source array refreshes the precomputed search text.
-- Source replacement also sees any edited map contents without a per-frame
-- traversal of every ingredient name and skill requirement in the database.
local definition_fields={'name','kind','event','craft','crystal','fishing','result_id','yield_count'}
local function same_sources(rows,old,replaced)
    if not old or #rows~=#old then return false end
    for n,row in ipairs(rows)do
        local e=old[n];local d,p=row.definition,row.progress
        if row.key~=e.key or d~=e.definition
            or p.ready~=e.ready or p.main_ready~=e.main_ready or #p.missing~=e.missing then return false end
        for _,key in ipairs(definition_fields)do if d[key]~=e[key] then return false end end
        if d.names~=e.names or d.items~=e.items or d.skills~=e.skills or d.hq_outputs~=e.hq_outputs then return false end
        for tier=1,3 do
            local output=type(d.hq_outputs)=='table' and d.hq_outputs[tier]
            if (type(output)=='table' and output.id or false)~=e.output_ids[tier]
                or (type(output)=='table' and output.count or false)~=e.output_counts[tier] then return false end
        end
        if (replaced or row~=e.row or p~=e.progress) and (not same_map(d.names,e.name_values)
            or not same_map(d.items,e.item_values) or not same_map(d.skills,e.skill_values)) then return false end
    end
    return true
end
local function sources(rows,old)
    local out=old or {}
    for n,row in ipairs(rows)do
        local d,p=row.definition,row.progress;local e=out[n] or {}
        local search=d.name;for _,name in pairs(d.names)do search=search..' '..name end;e.search=search:lower()
        e.row=row;e.key=row.key;e.definition=d;e.progress=p;e.ready=p.ready;e.main_ready=p.main_ready;e.missing=#p.missing
        e.names=d.names;e.items=d.items;e.skills=d.skills;e.hq_outputs=d.hq_outputs
        e.output_ids={};e.output_counts={}
        for tier=1,3 do
            local output=type(d.hq_outputs)=='table' and d.hq_outputs[tier]
            e.output_ids[tier]=type(output)=='table' and output.id or false
            e.output_counts[tier]=type(output)=='table' and output.count or false
        end
        e.name_values=snapshot(d.names);e.item_values=snapshot(d.items);e.skill_values=snapshot(d.skills)
        for _,key in ipairs(definition_fields)do e[key]=d[key] end
        out[n]=e
    end
    for n=#out,#rows+1,-1 do out[n]=nil end
    return out
end
local setting_fields={'craft_enabled','craft_enabled_mode','craft_override','craft_levels','craft_support','craft_hq_bonus'}
local function inputs(ctx,craft,query)
    local c,u,s=ctx.config,ctx.config.ui,ctx.state
    local out={c,s or false,s and s.owner or false,c.quest_shares and c.quest_shares.owner or false,
        c.mog_rank and c.mog_rank.owner or false,craft,query,u.show_crafts[1],u.skillups_only[1],u.skillup_subcrafts[1],u.signable_only[1],Signature.data,u.npc_ingredients[1],Costs.revision(c),Costs.price_map(c),c.vendor_quotes or false,u.material_filter[1],
        ctx.counts~=nil,Seasonal.hints_enabled(c),require('quest_items').definitions,require('recipes')}
    for _,name in ipairs(RF.crafts)do
        out[#out+1]=RF.live[name] or false
        for _,key in ipairs(setting_fields)do local v=c[key] and c[key][name];out[#out+1]=v and v[1] or false end
    end
    return out
end
function M.reset()
    M.source=nil;M.entries=nil;M.results=nil;M.modes=nil;M.key=nil;M.counts=nil;M.main=nil
    M.uses=nil;M.items=nil;M.active=nil;M.completed=nil;M.pins=nil;M.shares=nil;M.abilities=nil
end
function M.rows(ctx,craft,query)
    RF.ensure(ctx.config);P.ensure(ctx.config);Costs.ensure(ctx.config)
    query=(query or ''):lower();craft=craft or 'All crafts'
    local c,u,s=ctx.config,ctx.config.ui,ctx.state or {}
    local rows=ctx.item_matches or {};local key=inputs(ctx,craft,query)
    local replaced=M.source~=ctx.item_matches
    local semantic_changed=not same_sources(rows,M.entries,replaced)
    local source_changed=replaced or semantic_changed
    if not source_changed then
        for n,row in ipairs(rows)do if row~=M.entries[n].row or row.progress~=M.entries[n].progress then source_changed=true;break end end
    end
    local shares=c.quest_shares and c.quest_shares.recipes
    local unchanged=not semantic_changed and M.modes and same_list(key,M.key)
        and same_map(ctx.counts,M.counts) and same_map(I.main(ctx.counts),M.main)
        and same_map(c.dismissals.uses,M.uses) and same_map(c.dismissals.items,M.items)
        and same_map(s.active,M.active) and same_map(s.completed,M.completed)
        and same_map(c.recipe_pins,M.pins) and same_map(shares,M.shares,'active') and same_map(RF.abilities,M.abilities)
    if not unchanged then M.modes={}
    elseif source_changed then
        -- Ordinary scans create fresh rows even with identical visibility and
        -- sort inputs. Retain each mode's membership/order, but never its old
        -- progress references: details must see the latest quantities/metadata.
        local fresh={}
        for n,row in ipairs(rows)do
            local e=M.entries[n];fresh[e.row]=row;e.row=row;e.progress=row.progress
        end
        for _,cached in pairs(M.modes)do
            for n,row in ipairs(cached)do cached[n]=fresh[row] end
        end
    end
    if source_changed then
        M.source=ctx.item_matches
        if not unchanged then M.entries=sources(rows,M.entries) end
    end
    local mode=u.use_filter[1]
    if M.modes[mode] then M.results=M.modes[mode];return M.results end
    local result={}
    for _,e in ipairs(M.entries)do
        local row,d=e.row,e.definition;local is_craft=d.kind=='craft'
        local type_ok=(u.use_filter[1]~=1 or not is_craft) and (u.use_filter[1]~=2 or is_craft)
        local skill_ok=not is_craft or not u.skillups_only[1] or select(3,RF.skillup(d,c))
        local signature_ok=not is_craft or not u.signable_only[1] or Signature.matches(d)
        if type_ok and skill_ok and signature_ok and Costs.visible(c,d,u.npc_ingredients[1]) and (d.event~='seasonal' or Seasonal.hints_enabled(c)) and P.visible(c,row.key,d,ctx.counts)
            and RF.visible(d,c,craft,row.progress.ready,false) and (not is_craft or RF.material_visible(row.progress,u.material_filter[1]))
            and e.search:find(query,1,true) then result[#result+1]=row end
    end
    M.key=key;M.results=result;M.modes[mode]=result;M.counts=snapshot(ctx.counts);M.main=snapshot(I.main(ctx.counts))
    M.uses=snapshot(c.dismissals.uses);M.items=snapshot(c.dismissals.items);M.active=snapshot(s.active);M.completed=snapshot(s.completed)
    M.pins=snapshot(c.recipe_pins);M.shares=snapshot(shares,'active');M.abilities=snapshot(RF.abilities)
    return result
end
return M
