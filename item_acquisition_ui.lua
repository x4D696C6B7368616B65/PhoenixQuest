-- Exact source destination for Job Tree scroll links. Read-only source reference;
-- no live price, ownership, spawn or drop rate is inferred.
local Catalog=require('item_catalog')
local Vendors=require('vendors')
local Help=require('ui_help')
local Theme=require('theme')
local M={visible={false}}
local function norm(v)return tostring(v or ''):lower():gsub('[^%w]','')end
local K={vendor='vendor',npc='vendor',buy='vendor',shop='vendor',monster='monster',nm='monster',mob='monster',drop='monster',farm='monster',bcnm='battlefield',ksnm='battlefield',enm='battlefield',battlefield='battlefield',battle='battlefield'}
local function kind(v)return K[norm(v)] or norm(v)end
-- Published NPC map references. Grid/floor/shop information only: inventory and
-- gil come from the Phoenix item source catalog, not retail shop lists.
local spell_vendors={
 [ 'Chutarmire' ]={'Selbina','H-9','Magic scroll merchant','https://ffxi.gamerescape.com/wiki/Chutarmire'},
 [ 'Dohdjuma' ]={'Selbina','G-10','Beach level near the fishing nets','https://ffxi.gamerescape.com/wiki/Dohdjuma'},
 [ 'Ensasa' ]={'Windurst Waters','H-9','North map, Catalyst Shop','https://ff11db.sakura.ne.jp/database/shop/win_m.html'},
 [ 'Gekko' ]={'Port Jeuno','H-8','Lower level, Duty-Free Shop','https://wiki.ffo.jp/html/17174.html'},
 [ 'Hasim' ]={'Lower Jeuno','H-9','Waag-Deeg’s Magic Shop','https://ffxi.gamerescape.com/wiki/Hasim'},
 [ 'Kususu' ]={'Port Windurst','H-8','Kususu’s Hoodoos','https://ffxi.gamerescape.com/wiki/Kususu'},
 [ 'Quelpia' ]={'Selbina','H-9','Magic scroll merchant','https://www.ffxiah.com/item/4637/banish-ii'},
 [ 'Shohrun-Tuhrun' ]={'Windurst Waters','G-7','South map, Federal Magic Reserve','https://ffxi.gamerescape.com/wiki/Shohrun-Tuhrun'},
}
local function source_copy(s)
 local out={};for k,v in pairs(s)do out[k]=v end;return out
end
local function zone_matches(a,b)
 if not b or b=='' then return true end
 a,b=norm(a),norm(b)
 return a==b or #b>0 and a:sub(1,#b)==b
end
local function vendor_data(r,id)
 local out=source_copy(r)
 local fixed=spell_vendors[r.name]
 if r.location and r.location~='' and r.location~=r.zone then out.location=r.location
 elseif fixed and zone_matches(r.zone,fixed[1])then
  out.location=fixed[1]..' ('..fixed[2]..') — '..fixed[3];out.location_ref=fixed[4]
 else out.location=r.location or r.zone or '' end
 local map=require('spell_vendor_locations').get(r.name,r.zone)
 if map and (not r.location or r.location=='' or r.location==r.zone)then out.location=map.location;out.location_ref=map.location_ref end
 -- For non-scroll items, preserve shared ingredient/vendor reference location.
 for _,s in ipairs(Vendors.expand(require('ingredient_sources')[id]))do
  if s.kind=='BUY' and norm(s.name)==norm(r.name) and zone_matches(r.zone,s.zone) then
   if s.grid or not map then out.location=Vendors.location(s)..(s.location_note and (' — '..s.location_note) or '')end
   out.stock_note=s.stock_note;break
  end
 end
 local d=Vendors.data[r.name];local p=d and d.prices and d.prices[id]
 if not out.price and p and p.kind=='guild' then out.price=string.format('%d–%d gil each (stock-based reference)',p.min,p.max)
 elseif not out.price and p and p.base then out.price=tostring(p.base)..' gil each (base reference)' end
 if not out.price then local v=tostring(r.detail or ''):match('[Bb]ase reference%s+([%d,]+)%s+gil')
  if v then out.price=v..' gil each (base reference)' end end
 if d then out.hours=out.hours or d.hours;out.holiday=out.holiday or d.holiday end
 return out
end
local function monster_data(r)
 local out=source_copy(r);out.location=r.location or r.zone or ''
 -- Some catalog entries carry rates, but a general source row has only level
 -- range. Never turn a table weight or unknown rate into a probability.
 if type(r.rate)=='number' and r.rate>=0 and r.rate<=100 and r.rate_unit=='percent' then
  out.drop_rate=tostring(r.rate)..'% (source reference; not live)'
 elseif type(r.rate)=='string' and r.rate~='' then out.drop_rate=r.rate
 else out.drop_rate='No verified drop rate in the mapped source.' end
 return out
end
-- Exact names + zones first, all same-kind alternatives second.
-- Target may be a source record, source name, or nil for all kind matches.
function M.sources(item_id,source_kind,target,zone)
 local rows={};local r=Catalog.get(item_id)
 if not r then return rows,false end
 if type(target)=='table' then zone=zone or target.zone;source_kind=source_kind or target.kind;target=target.name or target.target end
 local filter=kind(source_kind);local focused=false
 local combined,seen={},{}
 local function add(s)
  local key=kind(s.kind)..'|'..norm(s.name)..'|'..norm(s.zone)
  if not seen[key]then seen[key]=true;combined[#combined+1]=s end
 end
 -- Same reviewed stock/reward data used by the spell inspector; put source-
 -- checked records before older generic references, then dedupe.
 for _,s in ipairs(require('job_tree_spell_source_verified')[r.id] or {})do add(s)end
 -- The full sources view links exact item-ID matched orb/ENM rewards as well,
 -- so a vendor detail does not dead-end when another acquisition path exists.
 local verified_battle={}
 local acquisition=require('job_tree_spell_acquisition').get({method='scroll',item_id=r.id,name=r.name})
 for _,s in ipairs(acquisition.rows or {})do
  if s.kind=='battle'then
   verified_battle[norm(s.name)]=true
   add({kind=s.group:upper(),name=s.name,zone=s.zone,detail=s.detail,fight_id=s.fight_id,group=s.group,source=s.source})
  end
 end
 for _,s in ipairs(Catalog.sources(r.id))do
  if kind(s.kind)~='battlefield' or not verified_battle[norm(s.name)]then add(s)end
 end
 for _,s in ipairs(combined)do
  local cat=kind(s.kind)
  if filter=='' or cat==filter then
   local row=cat=='vendor' and vendor_data(s,r.id) or cat=='monster' and monster_data(s) or source_copy(s)
   row.focused=target~=nil and norm(target)==norm(s.name) and zone_matches(s.zone,zone)
   if row.focused then focused=true end
   rows[#rows+1]=row
  end
 end
 if focused then
  -- Stable sort by focus, retaining the catalog's deterministic order otherwise.
  local a,b={},{};for _,s in ipairs(rows)do local t=s.focused and a or b;t[#t+1]=s end
  for _,s in ipairs(b)do a[#a+1]=s end;rows=a
 end
 return rows,focused
end
local function owner(c)return c and c.mog_rank and c.mog_rank.owner end
function M.open(config,item_id,source_kind,target,zone)
 local r=Catalog.get(item_id);if not r or not config then return false end
 if type(target)=='table' then zone=zone or target.zone;source_kind=source_kind or target.kind;target=target.name or target.target end
 local rows,matched=M.sources(r.id,source_kind,target,zone)
 M.state={config=config,owner=owner(config),id=r.id,kind=source_kind,target=target,zone=zone,rows=rows,matched=matched,raise=true,all=false}
 M.visible[1]=true;return true
end
function M.close()M.visible[1]=false;M.state=nil end
local function text(i,color,s)
 i.PushStyleColor(0,color);Help.literal(i,tostring(s or ''),true);i.PopStyleColor()
end
function M.draw(i,ctx)
 if not M.visible[1] then return end
 local m=M.state
 if not m or ctx.config~=m.config or owner(ctx.config)~=m.owner then M.close();return end
 local item=Catalog.get(m.id);if not item then M.close();return end
 if i.SetNextWindowSize then i.SetNextWindowSize({650,440},4)end
 if i.SetNextWindowSizeConstraints then i.SetNextWindowSizeConstraints({320,230},{100000,100000})end
 if m.raise then if i.SetNextWindowFocus then i.SetNextWindowFocus()end;m.raise=false end
 local c=Theme.colors;local back=false;local navigated=false
 -- Standard scrollable window: avoid nested shrinking child panels on Deck.
 if i.Begin('Item Acquisition###pq_item_acquisition',M.visible,0)then
  if ctx.return_job_tree and i.Button('Back to Job Tree##pq_acquisition_back')then back=true end
  require('item_effects_ui').title(i,item.id,item.name..' | #'..item.id,c.accent)
  require('item_effects_ui').effects(i,item.id,item)
  if item.learn then text(i,c.text,'Teaches: '..item.learn)end
  if m.target then text(i,c.muted,'Selected source: '..tostring(m.target)..(m.zone and (' | '..m.zone) or ''))end
  if m.target and not m.matched then text(i,c.amber,'That exact source is not mapped for this item. Other known references follow; no substitution is implied.')end
  if not m.all and m.kind and i.Button('Show all acquisition sources##pq_acquisition_all')then
   m.all=true;m.rows,m.matched=M.sources(m.id,nil,m.target,m.zone)
  elseif m.all and m.kind and i.Button('Show selected source type##pq_acquisition_selected')then
   m.all=false;m.rows,m.matched=M.sources(m.id,m.kind,m.target,m.zone)
  end
  text(i,c.muted,#m.rows..' source references | Offline data, not guaranteed live stock/availability')
  if #m.rows==0 then text(i,c.amber,'No source mapped for this category. Show all acquisition sources to check other routes.')end
  for idx,s in ipairs(m.rows) do
   i.Separator()
   local k=kind(s.kind)
   text(i,s.focused and c.green or c.accent,(s.focused and 'SELECTED • ' or '')..(k=='vendor' and 'BUY FROM NPC' or k=='monster' and 'MONSTER DROP' or tostring(s.kind))..' | '..s.name)
   local place=s.location or s.zone or ''
   if place~='' then text(i,c.text,place)else text(i,c.muted,'Location not mapped.')end
   if k=='vendor' then
    text(i,c.amber,s.price or 'Price not mapped in the source reference.')
    if s.stock_note then text(i,c.text,s.stock_note)end
    if s.hours or s.holiday then text(i,c.muted,'Hours: '..(s.hours or 'Unknown')..' | Holiday: '..(s.holiday or 'Unknown'))end
   elseif k=='monster' then text(i,c.muted,s.drop_rate)end
   if s.detail and s.detail~='' then text(i,c.text,s.detail)end
   if s.location_ref then text(i,c.muted,'Location reference: '..s.location_ref)end
   if s.fight_id and ctx.open_battle_reward and i.Button('Open fight in Atlas##pq_acquisition_battle_'..idx)then
    if ctx.open_battle_reward(s.fight_id,s.group)then navigated=true end
   end
   if s.quest and (ctx.open_tracker_row or ctx.open_quest) and i.Button('Open quest##pq_acquisition_quest_'..idx)then
    if ctx.open_tracker_row then ctx.open_tracker_row({kind='quest',key=s.quest})
    else ctx.config.visible[1]=true;ctx.open_quest(s.quest)end
    navigated=true
   end
   if s.recipe and ctx.open_recipe and i.Button('View recipe##pq_acquisition_recipe_'..idx)then ctx.open_recipe(s.recipe)end
  end
 end
 i.End()
 if navigated then M.close()elseif back or not M.visible[1] then M.close();if ctx.return_job_tree then ctx.return_job_tree()end end
end
return M
