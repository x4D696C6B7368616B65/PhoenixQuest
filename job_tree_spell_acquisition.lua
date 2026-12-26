-- Static, item-ID keyed acquisition links; no learned/owned inference.
local Catalog=require('item_catalog')
local Blue=require('blue_learning_sources')
local M={}
local cache={}
local battle
local function norm(s)
 return (tostring(s or ''):lower():gsub('[^%w]',''))
end
local function index()
 if battle then return end
 battle={}
 local function add(id,row)
  local out=battle[id] or {};battle[id]=out
  for _,v in ipairs(out)do if v.fight_id==row.id then return end end
  out[#out+1]={kind='battle',group=row.group,fight_id=row.id,name=row.name,zone=row.venue,
   detail=row.group:upper()..' | '..tostring(row.level or 'Level unknown')..' | '..tostring(row.cost_text or row.cost or 'Entry cost unknown'),source=row.source}
 end
 local ids=require('battle_atlas_orb_loot_ids')
 for _,row in ipairs(require('battle_atlas_orbs').rows({}))do
  local key=row.zone..':'..row.index
  for _,id in ipairs(ids[key] or {})do add(id,row)end
 end
 -- Exact item IDs for literal positive-weight ENM scroll/pact drops.
 local enm=require('job_tree_spell_enm_ids')
 for _,row in ipairs(require('battle_atlas_enm_data'))do
  for _,id in ipairs(enm[row.id] or {})do add(id,row)end
 end
 for _,out in pairs(battle)do table.sort(out,function(a,b)return a.group==b.group and a.name<b.name or a.group<b.group end)end
end
function M.get(spell)
 if type(spell)~='table'then return {kind='unknown',rows={}}end
 if spell.kind=='blue'then return {kind='blue',rows=Blue.camps(spell),message='Learn from monsters using this ability; no scroll.'}end
 if spell.method=='avatar'then return {kind='avatar',rows={},message='Unlock through the Summoner quest or avatar trial; no scroll.'}end
 if spell.method~='scroll'or not spell.item_id then return {kind='unknown',rows={}}end
 local id=spell.item_id
 if cache[id]then return cache[id]end
 local result={kind='scroll',item_id=id,rows={},battles=0,acquisition=0}
 local item=Catalog.get(id)
 result.name=item and (item.alias or item.name)or spell.name
 index()
 local matched={}
 for _,s in ipairs(battle[id] or {})do
  result.rows[#result.rows+1]=s;result.battles=result.battles+1;result.acquisition=result.acquisition+1
  matched[norm(s.name)]=true
 end
 local verified={}
 for _,s in ipairs(require('job_tree_spell_source_verified')[id] or {})do
  local k=norm(s.kind)..'|'..norm(s.name)..'|'..norm(s.zone)
  verified[k]=true
  result.rows[#result.rows+1]={kind='item',item_id=id,source_kind=s.kind,name=s.name,zone=s.zone,detail=s.detail,quest=s.quest,recipe=s.recipe,source=s.source}
  result.acquisition=result.acquisition+1
 end
 if item then
  for _,s in ipairs(Catalog.sources(id))do
   -- Remove redundant reference battlefield rows only when that same named
   -- fight is already tied to a verified reward table; no generic guess links.
   if not verified[norm(s.kind)..'|'..norm(s.name)..'|'..norm(s.zone)] and not ((s.kind=='BCNM'or s.kind=='Battlefield'or s.kind=='ENM'or s.kind=='KSNM') and matched[norm(s.name)])then
    local row={kind='item',item_id=id,source_kind=s.kind,name=s.name,zone=s.zone,detail=s.detail,quest=s.quest,recipe=s.recipe}
    result.rows[#result.rows+1]=row
    if s.kind~='Market'then result.acquisition=result.acquisition+1 end
   end
  end
 end
 for _,row in ipairs(result.rows)do
  if row.source_kind=='Vendor'then
   local map=require('spell_vendor_locations').get(row.name,row.zone)
   if map then row.location=map.location end
  end
 end
 -- NPC shops first, then verified fights, then direct drops and other paths.
 local rank={Vendor=1,battle=2,Monster=3,NM=3,Quest=4,Market=9}
 table.sort(result.rows,function(a,b)
  local x,y=rank[a.kind=='battle'and 'battle'or a.source_kind]or 5,rank[b.kind=='battle'and 'battle'or b.source_kind]or 5
  if x~=y then return x<y end
  return (a.name or '')..(a.zone or '')<(b.name or '')..(b.zone or '')
 end)
 cache[id]=result;return result
end
function M.open(ctx,row)
 if row.kind=='battle'then
  if ctx.open_battle_reward then return ctx.open_battle_reward(row.fight_id,row.group)~=false end
 elseif row.kind=='item'then
  if ctx.open_item_source then return ctx.open_item_source(row.item_id,row.source_kind,row.name,row.zone)~=false end
  if ctx.open_item then ctx.open_item(row.item_id);return true end
 end
 return false
end
return M
