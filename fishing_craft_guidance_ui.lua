local G=require('fishing_craft_guidance')
local Theme=require('theme')
local Inventory=require('inventory')
local M={}
local function text(i,s)i.TextWrapped(s)end
local function open(ctx,key)
 if type(ctx.open_recipe)=='function'then ctx.open_recipe(key)
 elseif type(ctx.open_tracker_row)=='function'then ctx.open_tracker_row({kind='craft',key=key})end
end
function M.open(ctx,row)
 local r=G.current(ctx,row);if r then open(ctx,r.key);return true end
 return false
end
function M.nudge(imgui,ctx,row,interactive)
 if not G.current(ctx,row)then return end
 if imgui.SmallButton('Repair details##fishingprep:'..row.nudge_id) and interactive~=false then M.open(ctx,row)end
 if imgui.SmallButton('Dismiss##fishingprep:'..row.nudge_id) and interactive~=false and G.dismiss(ctx,row)then (ctx.save_navigation or ctx.save)()end
end
function M.draw(imgui,ctx)
 if not imgui.CollapsingHeader('Fishing preparation')then return end
 text(imgui,'Bait crafting and rod repairs • reference recipes, not PhoenixXI-verified.')
 text(imgui,'Recipe levels and your configured +5/+8 range are guidance, not proof a synth can be attempted or will succeed. Repair failures can lose materials.')
 local snapshot=G.snapshot(ctx) or false
 for _,kind in ipairs({'bait','repair'})do
  if imgui.CollapsingHeader((kind=='bait' and 'Bait recipes' or 'Rod repairs')..'##fishingprep')then
   for _,e in ipairs(G.entries)do
    if e.kind==kind then
     local d=e.definition;local s=G.status(ctx,e,snapshot)
     local label=d.name..' | '..d.craft..' '..d.cap
     if e.broken and G.relevant(ctx,e,snapshot)then label=label..' | Your rod / goal' end
     if imgui.CollapsingHeader(label..'##fishingprep:'..e.key)then
      for _,r in ipairs(s.requirements)do
       text(imgui,string.format('%s: %s / recipe %d%s',r.craft,r.skill and tostring(r.skill) or '?',r.cap,r.source=='Manual' and ' (manual)' or ''))
      end
      text(imgui,not s.known and 'Craft levels unknown' or s.at_cap and 'Recipe level reached' or s.in_range and 'Within configured recommendation range' or 'Outside configured recommendation range')
      if d.key_item and d.key_item>0 then text(imgui,(d.key_item_name or ('Key item '..d.key_item))..': '..(s.ability==true and 'confirmed' or s.ability==false and 'missing' or 'unknown'))end
      if s.partial then text(imgui,'Some bags are unavailable — owned totals are partial; missing elsewhere is unknown.')end
      local main=s.main_known and Inventory.main(s.counts)
      local ids={};for id in pairs(d.items)do ids[#ids+1]=tonumber(id)end;table.sort(ids)
      for _,id in ipairs(ids)do
       local need=d.items[tostring(id)] or d.items[id];local n=main and (main[id] or 0)
       local elsewhere=s.counts and main and math.max(0,(s.counts[id] or 0)-(n or 0))
       text(imgui,string.format('%s x%d | Inventory %s%s',d.names[id] or ('Item '..id),need,n and tostring(n) or '?',elsewhere and elsewhere>0 and (' | available elsewhere '..elsewhere) or ''))
      end
      text(imgui,s.prepared and 'Materials ready in Inventory; skill range and known key-item requirements met. Success not guaranteed.' or not s.main_known and 'Inventory unknown' or s.materials.main_ready and 'Materials ready; review craft and key-item requirements.' or s.materials.ready and 'Materials owned elsewhere — move to Inventory.' or s.partial and 'Not ready in Inventory; other bags are unavailable, so total ownership is unknown.' or 'Collect missing materials.')
      if imgui.SmallButton('Open recipe / ingredient sources##fishingprep:'..e.key)then open(ctx,e.key)end
     end
    end
   end
  end
 end
 if imgui.SmallButton('Restore repair reminders##fishingprep') and G.restore(ctx)then (ctx.save_navigation or ctx.save)()end
end
return M
