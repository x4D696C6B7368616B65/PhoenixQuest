local Q=require('quest_items')
local RF=require('recipe_filter')
local P=require('preferences')
local Costs=require('recipe_costs')
local Signature=require('recipe_signature')
local M={}
-- One bounded result cache, owned by the current character/configuration. No
-- persistent settings or observer revisions are added. Inventory snapshots may
-- be replaced without a material change, so compare the relevant values too.
local function scalar(v,field)
    if field then return type(v)=='table' and v[field]==true or false end
    local kind=type(v)
    if kind=='number' or kind=='boolean' or kind=='string' then return v end
end
local function same_map(t,snapshot,field)
    if not snapshot then return false end
    for k,v in pairs(t or {})do if scalar(v,field)~=snapshot[k] then return false end end
    for k,v in pairs(snapshot)do if scalar(t and t[k],field)~=v then return false end end
    return true
end
local function snapshot(t,field)
    local out={};for k,v in pairs(t or {})do out[k]=scalar(v,field)end;return out
end
local function same_list(a,b)
    if not b or #a~=#b then return false end
    for n,v in ipairs(a)do if v~=b[n]then return false end end
    return true
end
-- Only ingredient quantities feed Q.progress and P.trigger. Metadata and a new
-- equivalent inventory table must not invalidate every recipe. Compare both
-- directions so removals and in-place edits are observed; nil/false mean zero
-- exactly as in those consumers. The effective main bag is compared separately.
local function quantity_changes(t,old,by_item,changed)
    for id,value in pairs(t or {})do
        if by_item[id] and (value or 0)~=(old[id] or 0)then changed[id]=true end
    end
    for id,value in pairs(old)do
        if (t and t[id] or 0)~=value then changed[id]=true end
    end
end
local function quantities(t,by_item)
    local out={};for id,value in pairs(t or {})do if by_item[id]then out[id]=value or 0 end end;return out
end
local function inputs(ctx,scope,craft,query)
    local c,u=ctx.config,ctx.config.ui
    local out={c,ctx.state and ctx.state.owner or false,c.quest_shares and c.quest_shares.owner or false,
        c.mog_rank and c.mog_rank.owner or false,scope,craft,query,u.show_crafts[1],u.skillups_only[1],u.skillup_subcrafts[1],u.signable_only[1],u.hq_output_filter[1],Signature.data,u.npc_ingredients[1],Costs.revision(c),Costs.price_map(c),c.vendor_quotes or false,u.material_filter[1]}
    for _,name in ipairs(RF.crafts)do
        out[#out+1]=RF.live[name] or false
        for _,key in ipairs({'craft_enabled','craft_enabled_mode','craft_override','craft_levels','craft_support','craft_hq_bonus'})do
            local v=c[key] and c[key][name];out[#out+1]=v and v[1] or false
        end
    end
    return out
end
function M.reset()
    M.data=nil;M.index=nil;M.cached=nil;M.counts=nil;M.count_values=nil;M.main_values=nil;M.available=nil
    M.key=nil;M.results=nil;M.uses=nil;M.items=nil;M.pins=nil;M.shares=nil;M.abilities=nil
    M.by_item=nil;M.context=nil;M.members=nil
end
local function visible(row,c,u,counts,scope,craft,query)
    local d=row.definition;local selected=craft=='All crafts' or d.craft==craft or craft=='Fishing bait' and d.fishing
    local ok=selected and (not P.hidden(c,'uses',row.key) or require('quest_share').recipe_visible(c,row.key))
    if scope>0 then ok=ok and RF.visible(d,c,craft,row.progress.ready,false) end
    if scope==2 then ok=ok and P.trigger(c,d,counts) end
    if u.skillups_only[1] then ok=ok and select(3,RF.skillup(d,c)) end
    return not not (ok and (not u.signable_only[1] or Signature.matches(d)) and Costs.visible(c,d,u.npc_ingredients[1]) and RF.material_visible(row.progress,u.material_filter[1]) and row.search:find(query,1,true) and RF.hq_output_matches(d,c,u.hq_output_filter[1]))
end
function M.rows(ctx,scope,craft,query)
    RF.ensure(ctx.config);P.ensure(ctx.config);Costs.ensure(ctx.config)
    scope=scope or 0;query=(query or ''):lower()
    local c,u=ctx.config,ctx.config.ui
    local data=require('recipes')
    if M.data~=data then
        M.data=data;M.index={};M.by_item={};M.cached=nil;M.results=nil
        for key,d in pairs(data)do
            local search=d.name;for _,name in pairs(d.names)do search=search..' '..name end
            M.index[#M.index+1]={key=key,definition=d,search=search:lower()}
            -- Crystals matter too: their stock affects ready/batches. Keep row
            -- indices stable even when the UI sorts the separate result array.
            for item in pairs(d.items)do
                local id=tonumber(item)
                if id then M.by_item[id]=M.by_item[id] or {};M.by_item[id][#M.by_item[id]+1]=#M.index end
            end
        end
    end
    local counts=ctx.counts;local main=require('inventory').main(counts)
    local context={c,ctx.state and ctx.state.owner or false,c.quest_shares and c.quest_shares.owner or false,c.mog_rank and c.mog_rank.owner or false}
    local affected,ready_order_changed={},false
    if not M.cached or M.available~=(counts~=nil) or not same_list(context,M.context) then
        M.cached={}
        for _,entry in ipairs(M.index)do M.cached[#M.cached+1]={key=entry.key,definition=entry.definition,search=entry.search,progress=Q.progress(entry.definition,counts)}end
        M.count_values=quantities(counts,M.by_item);M.main_values=quantities(main,M.by_item)
        M.available=counts~=nil;M.context=context;M.results=nil;M.members=nil
    else
        local changed={}
        quantity_changes(counts,M.count_values,M.by_item,changed);quantity_changes(main,M.main_values,M.by_item,changed)
        for id in pairs(changed)do for _,index in ipairs(M.by_item[id])do affected[index]=true end end
        for index in pairs(affected)do
            local row=M.cached[index];local old=row.progress
            row.progress=Q.progress(row.definition,counts)
            if u.sort_order and u.sort_order[1]==1 and M.members and M.members[row] and old.main_ready~=row.progress.main_ready then ready_order_changed=true end
        end
        if next(changed)then M.count_values=quantities(counts,M.by_item);M.main_values=quantities(main,M.by_item)end
    end
    M.counts=counts
    local key=inputs(ctx,scope,craft,query)
    local shares=c.quest_shares and c.quest_shares.recipes
    if M.results and not ready_order_changed and same_list(key,M.key) and same_map(c.dismissals.uses,M.uses) and same_map(c.dismissals.items,M.items)
        and same_map(c.recipe_pins,M.pins) and same_map(shares,M.shares,'active') and same_map(RF.abilities,M.abilities) then
        local unchanged=true
        for index in pairs(affected)do
            local row=M.cached[index]
            if visible(row,c,u,counts,scope,craft,query)~=(M.members[row]==true)then unchanged=false;break end
        end
        -- Progress references above are current even when membership and sort
        -- keys stay unchanged. Preserve the UI's already-sorted result identity.
        if unchanged then return M.results end
    end
    local rows={};M.members={}
    for _,row in ipairs(M.cached)do
        if visible(row,c,u,counts,scope,craft,query)then rows[#rows+1]=row;M.members[row]=true end
    end
    M.key=key;M.results=rows
    M.uses=snapshot(c.dismissals.uses);M.items=snapshot(c.dismissals.items);M.pins=snapshot(c.recipe_pins)
    M.shares=snapshot(c.quest_shares and c.quest_shares.recipes,'active');M.abilities=snapshot(RF.abilities)
    return rows
end
return M
