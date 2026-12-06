-- Explicit recipe membership from reviewed bundled recipe IDs, not runtime name matching.
local H=require('craft_history');local L=require('legendary_activity_data');local M={registration_cache=setmetatable({},{__mode='k'})}
M.sushi_recipes={['craft:73508']=true,['craft:73509']=true,['craft:72516']=true,['craft:74025']=true,['craft:73536']=true,['craft:74515']=true,['craft:72517']=true,['craft:73538']=true,['craft:74024']=true,['craft:72542']=true,['craft:72541']=true,['craft:73060']=true,['craft:74518']=true}
M.colors={Cooking={.94,.58,.32},Woodworking={.57,.76,.39},Smithing={.88,.48,.35},Goldsmithing={.95,.78,.37},Clothcraft={.73,.58,.89},Leathercraft={.70,.53,.38},Bonecraft={.86,.82,.67},Alchemy={.40,.82,.73}}
for _,color in pairs(M.colors)do color[4]=1 end
M.order={'Cooking','Woodworking','Smithing','Goldsmithing','Clothcraft','Leathercraft','Bonecraft','Alchemy'}
local function d(name,color,titles,thresholds)return {name=name,color=color,titles=titles,thresholds=thresholds,hidden=true,note='Observed crafting receipts only. Cosmetic title/color; no XP, historical backfill, or in-game skill claim.'}end
-- Immutable fixed descriptors are safe for wire decoding without discovering
-- owner items or appending synthesis tracks to the activity notification order.
M.fixed={
 synth_kitchen=d('Cooking mishaps',M.colors.Cooking,{'Kitchen Kalamity'},{1}),
 synth_sushi=d('Sushi synthesis',M.colors.Cooking,{'Sushi Ninja','Michelin Impossible','Sashimi Supreme'},{10,50,100}),
 ['synth_item:4303']=d('Persikos au Lait synthesis',M.colors.Cooking,{'Au Lait All Day','Grande Theft Latte','Venti Vandal','Foam Wrecker','Starbucks Slinger'},{10,25,50,75,101}),
}
M.fixed.synth_kitchen.palettes=require('cooking_mishap_rewards').palettes
local craft_titles={
 Cooking={'Pinch of Promise','Stirring Up Trouble','Banquet Brigadier'},
 Woodworking={'Chip off the Block','Against the Grain','Heartwood Hand'},
 Smithing={'First Sparks','Anvil Chorus','Darksteel Temper'},
 Goldsmithing={'Glimmer in the Rough','All That Glitters','Mythril Touch'},
 Clothcraft={'Loose Thread','Warp and Weft','Velvet Authority'},
 Leathercraft={'Hide and Seek','Tough Stitch','Dhalmel Dresser'},
 Bonecraft={'Bone to Pick','Fang Filer','Coral Crown'},
 Alchemy={'Bottled Curiosity','Volatile Personality','Elixir of Ingenuity'},
}
for _,craft in ipairs(M.order)do M.fixed['synth_craft:'..craft]=d(craft..' synthesis',M.colors[craft],craft_titles[craft],{1,25,100})end
for key,value in pairs(M.fixed)do value.legacy_tier_count=#value.titles;L.apply(key,value)end
function M.register(A,c,readonly)
 local function add(key,value)if not A.data[key]then A.order[#A.order+1]=key;A.data[key]=value end end
 add('synth_kitchen',M.fixed.synth_kitchen);add('synth_sushi',M.fixed.synth_sushi)
 for _,craft in ipairs(M.order)do local key='synth_craft:'..craft;add(key,M.fixed[key])end
 local history
 if readonly then local p=type(c)=='table' and c.mog_rank;history=type(p)=='table' and p.craft_history
 else history=H.ensure(c)end
 if type(history)~='table' or type(history.items)~='table'then return end
 local total=type(history.total)=='table' and history.total or {};local old=M.registration_cache[c]
 local version=table.concat({tostring(history),tostring(history.items),tostring(total.success),tostring(total.failed),tostring(total.unique)},'|')
 if old and old.catalog==A and old.version==version then return end
 local ids={};for id in pairs(history.items)do if type(id)=='string' and id:match('^%d+$') and type(history.items[id])=='table'then ids[#ids+1]=id end end;table.sort(ids,function(a,b)return tonumber(a)<tonumber(b)end)
 for _,id in ipairs(ids)do
  local key='synth_item:'..id
  if not A.data[key]then local row=require('item_catalog').get(tonumber(id));local name=row and row.name or ('Item '..id)
   local record=history.items[id]
   local value=M.fixed[key] or d(name..' synthesis',M.colors[record.craft] or {.65,.70,.85},{'First Spark: '..name,name..' in Rhythm','Signature Work: '..name},{1,10,50})
   if not value.legacy_tier_count then value.legacy_tier_count=#value.titles end
   L.apply(key,value);add(key,value)
  end
 end
 M.registration_cache[c]={catalog=A,version=version}
end
function M.count(c,key)
 local t=H.ensure(c)
 if key=='synth_kitchen'then return t.crafts.Cooking and t.crafts.Cooking.failed or 0 end
 if key=='synth_sushi'then local n=0;for id in pairs(M.sushi_recipes)do n=n+(t.recipes[id] and t.recipes[id].success or 0)end;return n end
 local craft=key:match('^synth_craft:(.+)$');if craft then return t.crafts[craft] and t.crafts[craft].success or 0 end
 local item=key:match('^synth_item:(%d+)$');return item and t.items[item] and t.items[item].success or 0
end
return M
