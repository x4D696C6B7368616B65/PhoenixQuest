local inventory=require('inventory')
-- Explicit upstream mappings; names alone never imply item requirements.
-- Sources: LandSandBoat scripts/enum/item.lua, quests/otherAreas/Its_Raining_Mannequins.lua,
-- zones/Windurst_Walls/npcs/Yoran-Oran.lua. Retrieved 2026-10-14.
local D=require('detector')
local Availability=require('phoenix_availability')
local recipes=require('recipes')
local filter=require('recipe_filter')
local prefs=require('preferences')
local Seasonal=require('seasonal')
local M={}
M.definitions={
 ['112:1']={port=0x70,id=1,name='Way of the Cook',mode='all',repeatable=false,
  items={['4359']=1,['912']=1},names={[4359]='Dhalmel Meat',[912]='Beehive Chip'},
  note='Trade 1 Dhalmel Meat + 1 Beehive Chip together to Rycharde, Mhaura (I-8). Accept first; deliver within 3 Vana\'diel days for full gil.'},
 ['96:25']={port=0x60,id=25,name="Mihgo's Amigo",mode='all',repeatable=true,
  items={['498']=4},names={[498]='Yagudo Necklace'},
  note='Trade 4 Yagudo Necklaces to Nanaa Mihgo, Windurst Woods (J-3), per repeatable turn-in for Norg fame. Completed journal status does not stop repeat trades. Confirm initial dialogue and any quest conflicts with the NPC. Fame is not estimated from necklace counts.'},
 ['112:18']={port=0x70,id=18,name='Only the Best',mode='any',repeatable=true,
  items={['629']=3,['4366']=5,['919']=1},names={[629]='Millioncorn',[4366]='La Theine Cabbage',[919]='Boyahda Moss'},
  note='Selbina: speak to Melyon, then trade 3 Millioncorn OR 5 La Theine Cabbages OR 1 Boyahda Moss per turn-in. Repeatable.'},
 ['104:43']={port=0x68,id=43,name='Pretty Little Things',mode='all',
  items={['771']=1},names={[771]='Yellow Rock'},
  note='Unlock your Jeuno Mog House exits: trade 1 Yellow Rock to Zona Shodhun in Port Jeuno (E-8).'},
 ['112:29']={port=0x70,id=29,name="It's Raining Mannequins!",mode='all',set_label='mannequin parts',
  items={['1601']=1,['1602']=1,['1603']=1,['1604']=1,['1605']=1},
  names={[1601]='Mannequin Head',[1602]='Mannequin Body',[1603]='Mannequin Hands',[1604]='Mannequin Legs',[1605]='Mannequin Feet'},
  note='Collect one of each part for Fyi Chalmwoh in Mhaura. Earlier NPC/key-item steps must also be finished; item counts do not verify those steps.'},
 ['96:34']={port=0x60,id=34,name='Mandragora-Mad',mode='any',repeatable=true,
  items={['17344']=1,['4369']=1,['1150']=1,['1154']=1,['934']=1},
  names={[17344]='Cornette',[4369]='Four-Leaf Mandragora Bud',[1150]='Snobby Letter',[1154]='Three-Leaf Mandragora Bud',[934]='Yuhtunga Sulfur'},
  note='Yoran-Oran in Windurst Walls accepts one of these alternatives per turn-in. Repeatable; a completed journal flag does not rule out further trades.'},
}
-- Broad reference relationships are suggestions, not complete quest requirements.
for key,ref in pairs(require('quest_reference')) do
    if not M.definitions[key] and #ref.trade_groups>0 then
        local req={}
        for _,group in ipairs(ref.trade_groups) do
            for id,n in pairs(group) do req[id]=math.max(req[id] or 0,n) end
        end
        M.definitions[key]={port=ref.port,id=ref.id,name=ref.name,mode='all',
            repeatable=ref.repeat_status=='Repeatable (conditions)',relationship_only=true,
            items=req,names=ref.item_names,
            note='Possible quest use; review requirements before trading.'}
    end
end
-- Pinned ToAU handlers permit completed-state repeat trades. Keep relationship-only readiness semantics.
for _,key in ipairs({'128:14','128:15'}) do
    assert(M.definitions[key] and M.definitions[key].relationship_only)
    M.definitions[key].repeatable=true
end
for key,extra in pairs(require('item_relationships')) do
    local existing=M.definitions[key]
    if not existing then M.definitions[key]=extra
    elseif existing.relationship_only then
        for item,need in pairs(extra.items) do
            existing.items[item]=math.max(existing.items[item] or 0,need)
            existing.names[tonumber(item)]=extra.names[tonumber(item)]
        end
        existing.note=existing.note..' '..extra.note
    end
end
for key,recipe in pairs(recipes) do M.definitions[key]=recipe end
for key,event in pairs(require('garrison').definitions) do M.definitions[key]=event end
for key,event in pairs(Seasonal.definitions) do M.definitions[key]=event end
function M.new() return {previous={},confirmed={},ready={}} end
function M.progress(def,counts)
    local have,total,batches,missing=0,0,nil,{}
    local main_batches=nil;local main=inventory.main(counts)
    for item,need in pairs(def.items) do
        local id=tonumber(item);local n=counts and (counts[id] or 0) or 0
        total=total+1
        if n>=need then have=have+1 else missing[#missing+1]={id=id,name=def.names[id],quantity=need-n} end
        local mb=math.floor((main and (main[id] or 0) or 0)/need)
        if def.mode=='any' then main_batches=(main_batches or 0)+mb else main_batches=main_batches and math.min(main_batches,mb) or mb end
        local b=math.floor(n/need)
        if def.mode=='any' then batches=(batches or 0)+b else batches=batches and math.min(batches,b) or b end
    end
    table.sort(missing,function(a,b)return a.id<b.id end)
    return {main_ready=not def.relationship_only and (main_batches or 0)>0,main_batches=main_batches or 0,have=have,total=total,batches=batches or 0,missing=missing,ready=not def.relationship_only and (batches or 0)>0}
end
function M.evaluate(tracker,counts,state,show_crafts,config)
    config=config or {};filter.ensure(config)
    if not counts then return {},{} end
    local matches,alerts,next_counts={},{},{}
    local eligible
    for key,def in pairs(M.definitions) do
        local completed
        if def.kind=='craft' or def.kind=='event' then completed=false else completed=D.flag(state,'completed',def.port,def.id) end
        local relevant=not Availability.later_gobbiebag(key) and (def.event~='seasonal' or Seasonal.hints_enabled(config))
        if def.kind=='craft' then
            relevant=false
            if show_crafts~=false and config.craft_enabled[def.craft][1] then
                eligible=eligible or filter.prepare_eligibility(config)
                if eligible(def) then
                    for item in pairs(def.items) do
                        if tonumber(item)~=def.crystal and (counts[tonumber(item)] or 0)>0 then relevant=true;break end
                    end
                end
            end
        end
        if relevant and (show_crafts~=false or def.kind~='craft') and (completed~=true or def.repeatable or def.kind=='craft') then
            local owned={}
            for item,need in pairs(def.items) do
                local id=tonumber(item);local have=counts[id] or 0
                local token=key..':'..item
                next_counts[token]=have
                if have>0 then
                    local row={id=id,name=def.names[id],have=have,need=need}
                    owned[#owned+1]=row
                    if def.kind~='craft' and (have>(tracker.previous[token] or 0) or (completed==false and not tracker.confirmed[token])) then
                        alerts[#alerts+1]={key=key,quest=def.name,item=row,hint=(completed~=nil or def.repeatable or def.kind=='craft') and def.note or 'Journal completion unknown; check this quest before using the item.'}
                    end
                    if completed~=nil then tracker.confirmed[token]=true end
                end
            end
            table.sort(owned,function(a,b)return a.id<b.id end)
            local progress=M.progress(def,counts)
            if #owned>0 and prefs.visible(config,key,def,counts) then matches[#matches+1]={key=key,definition=def,owned=owned,progress=progress} end
            if def.set_label and progress.ready and not tracker.ready[key] then
                alerts[#alerts+1]={key=key,aggregate=true,quest=def.name,item={name='Complete mannequin set',have=5},hint='5/5 distinct parts owned across bags. Move required items into INV before turn-in; NPC/key-item steps remain.'}
            end
            if def.kind=='craft' and progress.ready and not tracker.ready[key] then
                alerts[#alerts+1]={key=key,aggregate=true,kind='craft',quest=def.name,item={name='Material-funded synths',have=progress.batches},hint=(progress.main_ready and 'READY | INV. ' or 'OWNED | MOVE to INV. ')..def.note}
            end
            tracker.ready[key]=progress.ready
        end
    end
    local allowed={}
    for _,a in ipairs(alerts) do
        local def=M.definitions[a.key]
        local silent=prefs.silent(config,'uses',a.key)
        if a.aggregate then silent=silent or prefs.aggregate_silent(config,a.key,def.items)
        elseif a.item.id then silent=silent or prefs.silent(config,'items',a.item.id) end
        if not silent and prefs.visible(config,a.key,def,counts) then allowed[#allowed+1]=a end
    end
    alerts=allowed
    tracker.previous=next_counts
    table.sort(matches,function(a,b)
        if (a.definition.kind=='craft')~=(b.definition.kind=='craft') then return a.definition.kind~='craft' end
        if a.progress.ready~=b.progress.ready then return a.progress.ready end
        local ar=a.progress.have/a.progress.total;local br=b.progress.have/b.progress.total
        if ar~=br then return ar>br end
        if a.definition.name==b.definition.name then return a.key<b.key end
        return a.definition.name<b.definition.name
    end)
    table.sort(alerts,function(a,b)return a.quest..a.item.name<b.quest..b.item.name end)
    return matches,alerts
end
function M.goal(key)
    local d=M.definitions[key];if not d or d.kind=='craft' or d.kind=='event' then return nil end
    local req={};if not d.relationship_only then for id,n in pairs(d.items) do req[id]=n end end
    return {port=d.port,id=d.id,label=d.name,requirements=req,requirement_mode=d.mode}
end
return M
