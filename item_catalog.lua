-- Shared item lookup. The public catalog is a reference, not a live availability feed.
local M={}
local W=require('weapon_types')
local Era=require('era_filter')
local Categories=require('item_categories')
local Holds=require('item_catalog_holds')
-- Shared ID-based quality metadata: curated goals plus reviewed catalog-only goals.
-- Do not infer luxury from level, Rare/Ex, name substrings or an arbitrary price.
local quality={
    [18294]={luxury=true,luxury_kind='Relic weapon',luxury_note='Relic weapon: a long-term Dynamis upgrade and currency commitment. Optional goal, not required equipment for leveling.'},
}
for _,goal in ipairs(require('gear_data').rows) do
    quality[goal.item_id]=goal
end
function M.quality(id) return quality[tonumber(id)] end
local function name_less(a,b)
    local an,bn=a.name:lower(),b.name:lower()
    if an~=bn then return an<bn end
    return a.id<b.id
end
local function equip_level(r)
    local n=r.level
    return type(n)=='number' and n==n and n>0 and n<math.huge and n or nil
end
function M.sort(rows,mode)
    table.sort(rows,function(a,b)
        if mode==1 or mode==2 then
            local al,bl=equip_level(a),equip_level(b)
            if (al~=nil)~=(bl~=nil) then return al~=nil end
            if al and al~=bl then
                if mode==1 then return al<bl end
                return al>bl
            end
        end
        return name_less(a,b)
    end)
    return rows
end
local function norm(s) return tostring(s or ''):lower():gsub('[%p%s]','') end
local function initialize()
    if M.by_id then return end
    M.by_id={};M.rows={};M.recipe_outputs={}
    for _,name in ipairs(require('item_catalog_data')) do
        for _,r in ipairs(require(name)) do
            M.by_id[r.id]=r;M.rows[#M.rows+1]=r
            W.apply(r)
            r.relic_currency=Categories.get(r.id)~=nil
            local q=M.quality(r.id)
            if q then
                r.luxury=q.luxury==true or q.priority=='luxury'
                r.luxury_kind=q.luxury_kind;r.luxury_note=q.luxury_note
            end
            r.search=norm(r.name..' '..r.alias..' '..(r.weapon_type or '')..' '..tostring(r.id))
        end
    end
    for key,r in pairs(require('recipes')) do
        local outputs={[r.result_id]='NQ'}
        for tier,output in ipairs(r.hq_outputs or {}) do
            if output.id and output.id~=r.result_id then outputs[output.id]=(outputs[output.id] and outputs[output.id]..' / ' or '')..'HQ'..tier end
        end
        for id,tier in pairs(outputs) do
            M.recipe_outputs[id]=M.recipe_outputs[id] or {}
            M.recipe_outputs[id][#M.recipe_outputs[id]+1]={kind='Craft',name=r.name,zone=r.craft..' cap '..r.cap,
                detail=tier..' output | Open for materials and requirements.',recipe=key}
        end
    end
    for _,rs in pairs(M.recipe_outputs) do table.sort(rs,function(a,b)return a.recipe<b.recipe end) end
end
function M.get(id) initialize();return M.by_id[tonumber(id)] end
-- Discovery policy never changes canonical identity or owned inventory Uses.
function M.discovery_visible(id,counts)return Holds.visible(id,counts)end
function M.sources(id)
    initialize();local r=M.get(id);if not r then return {} end
    if r.acquisition then return r.acquisition end
    local rows={};local seen={}
    local function add(s,base_zone)
        if not Era.available_source(s) then return end
        local k=s.kind..'|'..s.name..'|'..(base_zone or s.zone or '')..'|'..(s.recipe or '')
        if not seen[k] then rows[#rows+1]=s;seen[k]=#rows
        elseif s.ingredient and s.kind=='Vendor' then
            -- Keep original acquisition conditions while enriching the same NPC
            -- with the shared ingredient map grid, price and stock information.
            s.detail=(rows[seen[k]].detail or '')..' '..s.detail
            rows[seen[k]]=s
        end
    end
    for _,s in ipairs(r.sources or {}) do add(s) end
    for _,s in ipairs(M.recipe_outputs[r.id] or {}) do add(s) end
    local vendors=require('vendors')
    for _,source in ipairs(require('ingredient_sources')[r.id] or {}) do
        for _,s in ipairs(source.kind=='BUY' and vendors.expand({source}) or {source}) do
            local detail='Ingredient source reference. '..(s.stock_note or '')..' '..(s.uncertain or '')
            if s.location_note then detail=detail..' '..s.location_note end
            if s.kind=='BUY' then
                local d=vendors.data[s.name];local p=d and d.prices and d.prices[r.id]
                if p and p.kind=='guild' then detail=detail..string.format(' Guild reference: %d-%d gil; varies with stock.',p.min,p.max)
                elseif p and p.base then detail=detail..string.format(p.fixed and ' Reference base: %d gil.' or ' Reference base: %d gil; fame/server settings may change the price.',p.base) end
                if d then detail=detail..' Hours: '..(d.hours or 'Unknown')..'; holiday: '..(d.holiday or 'Unknown')..'. '..(d.note or '') end
            end
            add({kind=s.kind=='BUY' and 'Vendor' or s.kind=='FARM' and 'Monster' or s.kind=='FISH' and 'Fishing' or s.kind,
                name=s.name,zone=vendors.location(s),detail=detail,ingredient=true},s.kind=='BUY' and s.zone or nil)
        end
    end
    if r.ah then add({kind='Market',name='Auction House / player resale',zone='',detail='Tradable reference. Current listings, stock and prices are not read.'}) end
    table.sort(rows,function(a,b)return (a.kind..a.name..a.zone)<(b.kind..b.name..b.zone) end)
    r.acquisition=rows;return rows
end
function M.search(query,kind,counts,weapon,sort)
    initialize();local tokens={};for token in tostring(query or ''):gmatch('%S+') do tokens[#tokens+1]=norm(token) end
    local rows={}
    for _,r in ipairs(M.rows) do
        local ok=kind==nil or kind==0 or kind==1 and r.kind=='Gear' or kind==2 and r.kind=='Spell' or kind==3 and r.progression or kind==4 and counts and (counts[r.id] or 0)>0
        if ok and not Holds.visible(r.id,counts) then ok=false end
        if ok and not Era.available_item(r) then ok=false end
        if ok and not W.matches(r,weapon) then ok=false end
        if ok then for _,token in ipairs(tokens) do if not r.search:find(token,1,true) then ok=false;break end end end
        if ok then rows[#rows+1]=r end
    end
    return M.sort(rows,sort)
end
function M.source_matches(s,filter)
    return filter==0 or filter==1 and (s.kind=='Monster' or s.kind=='NM') or filter==2 and (s.kind=='BCNM' or s.kind=='Battlefield') or filter==3 and s.kind=='Quest' or filter==4 and s.kind=='Vendor' or filter==5 and s.kind=='Craft' or filter==6 and s.kind=='Market'
end
return M
