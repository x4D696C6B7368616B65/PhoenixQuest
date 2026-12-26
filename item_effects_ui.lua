local E=require('item_effects')
local Help=require('ui_help')
local Theme=require('theme')
local Catalog=require('item_catalog')
local Visual=require('craft_visual_ui')
local Icons=require('craft_item_icons')
local M={}
local function text(i,c,s)
 if not s or s==''then return end
 i.PushStyleColor(0,c);Help.literal(i,tostring(s),true);i.PopStyleColor()
end
function M.icon(i,id,size)
 size=size or 32
 local visible=true
 if type(i.IsRectVisible)=='function'then local ok,v=pcall(i.IsRectVisible,{size,size});visible=not ok or v~=false end
 local h=visible and type(i.Image)=='function' and Icons.get(id)
 if h then i.Image(h,{size,size})
 elseif type(i.Dummy)=='function'then i.Dummy({size,size})
 else return false end
 return h~=nil and h~=false
end
function M.title(i,id,name,color)
 local has=M.icon(i,id,32)
 if type(i.SameLine)=='function'then i.SameLine()end
 text(i,color or Theme.colors.accent,name)
 if not has then Help.tip(i,'Native item artwork unavailable or loading. No substitute image.')end
end
function M.effects(i,id,r)
 r=r or Catalog.get(id)
 local c=Theme.colors
 local native=E.description(id)
 if native then text(i,c.accent,'IN-GAME DESCRIPTION');text(i,c.text,native)
 else text(i,c.muted,'In-game description unavailable from this client resource.')end
 local gear,source_error=require('gear_effects').get(id)
 if gear then
  if #gear.base>0 then text(i,c.accent,'PHOENIX EQUIPMENT STATS');text(i,c.text,table.concat(gear.base,' | '))end
  if #gear.conditional>0 then
   text(i,c.amber,'CONDITIONAL / LATENT STATS')
   for _,v in ipairs(gear.conditional)do text(i,c.text,v)end
  end
  if #gear.technical>0 then
   local show=not native and #gear.base==0 and #gear.conditional==0
   if show or i.CollapsingHeader and i.CollapsingHeader('Additional source modifiers##pq_gear_mods_'..id)then
    text(i,c.muted,'Internal server modifier values; see the native description for their player-facing meaning.')
    for _,v in ipairs(gear.technical)do text(i,c.text,v)end
   end
  end
 elseif r and r.stats and r.stats~='' then text(i,c.muted,'Indexed gear stats');text(i,c.text,r.stats)end
 if source_error then text(i,c.muted,'Phoenix equipment data unavailable for this item; local description and indexed stats retained.')end
 local src=E.get(id)
 if src then
  text(i,c.accent,src.kind=='reference' and 'PHOENIX ITEM REFERENCE' or 'PHOENIX SERVER EFFECTS')
  local duration=E.duration(src.duration)
  if duration then text(i,c.amber,'Duration: '..duration)end
  for _,s in ipairs(src.stats)do text(i,c.text,s)end
  if src.note and src.note~=''then text(i,c.muted,src.note)end
  text(i,c.muted,'Public Phoenix source; live settings may differ.')
 elseif not native and not gear and not (r and r.stats and r.stats~='')then
  text(i,c.muted,'No additional effect verified; not evidence of no effect.')
 end
end
function M.full(i,ctx,id,source_name)
 local r=Catalog.get(id);local c=Theme.colors
 M.title(i,id,(r and r.name or source_name or 'Item')..'  |  #'..id,c.accent)
 if r then
  text(i,c.muted,r.kind..(r.rare and ' | Rare' or '')..(r.ex and ' | Exclusive' or '')..' | Stack '..r.stack)
  if r.level then text(i,c.text,'Lv '..r.level..' | '..require('weapon_types').label(r));text(i,c.muted,r.jobs or '')end
  if r.learn then text(i,c.text,'Teaches: '..r.learn)end
  if r.luxury_note then text(i,c.amber,r.luxury_note)end
 end
 M.effects(i,id,r)
 local n=ctx.counts and ctx.counts[id] or nil
 if n~=nil then text(i,n>0 and c.green or c.muted,'Owned: '..n)end
end
function M.row(i,ctx,id,label,key)
 local r=Catalog.get(id);local c=Theme.colors
 -- Reuse the bounded native texture cache and a wrapped selectable hit target.
 local hit=Visual.select(i,label..'###pq_reward_item_'..key,false,c.text,id,28)
 local s=E.summary(r,id)
 if s and s~=''then
  -- Don't force entire long gear stat blocks into every reward row.
  if #s>180 then s=s:match('^(.-) | ') or s end
  text(i,c.muted,s)
 end
 return hit
end
return M
