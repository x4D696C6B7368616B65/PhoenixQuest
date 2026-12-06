-- Passive preparation references. No catch predictions, game input or XP awards.
local RF=require('recipe_filter')
local Q=require('quest_items')
local Preferences=require('preferences')
local M={entries={}}
for key,d in pairs(require('recipes'))do
 local broken
 for id,name in pairs(d.names or {})do
  if name:lower():find('broken',1,true) and name:lower():find('rod',1,true)then broken=tonumber(id)end
 end
 if d.fishing or broken then M.entries[#M.entries+1]={key=key,definition=d,broken=broken,kind=broken and 'repair' or 'bait'}end
end
table.sort(M.entries,function(a,b)
 if a.definition.cap~=b.definition.cap then return a.definition.cap<b.definition.cap end
 return a.key<b.key
end)
function M.snapshot(ctx)
 local before=require('job_unlock_nearby').context(ctx)
 if not before or type(ctx.treasure_holdings_snapshot)~='function'then return end
 local ok,counts=pcall(ctx.treasure_holdings_snapshot)
 local after=require('job_unlock_nearby').context(ctx)
 if not ok or type(counts)~='table' or counts~=ctx.counts or type(counts._main)~='table'
  or not after or after.owner~=before.owner or after.zone~=before.zone then return end
 return counts
end
function M.status(ctx,e,snapshot)
 local d=e.definition;local c=ctx.config;RF.ensure(c)
 local counts=snapshot==nil and M.snapshot(ctx) or snapshot or nil
 local live=require('job_unlock_nearby').context(ctx)
 local observed=counts and counts._holdings_context
 if not live or observed and (observed.owner~=live.owner or observed.zone~=live.zone)then counts=nil end
 local out={counts=counts,partial=counts and type(counts._unavailable)=='table' and #counts._unavailable>0,requirements={},materials=Q.progress(d,counts),known=true,at_cap=true,in_range=true}
 if live then out.ability=RF.ability(d)end
 for _,craft in ipairs(RF.crafts)do
  local cap=d.skills[craft]
  if cap then
   local skill,source=RF.effective(c,craft);if not live then skill=nil end
   local band=craft==d.craft and c.craft_support[craft][1] and 8 or 5
   out.requirements[#out.requirements+1]={craft=craft,cap=cap,skill=skill,source=source,band=band}
   if skill==nil then out.known=false;out.at_cap=false;out.in_range=false
   else if skill<cap then out.at_cap=false end;if skill+band<cap then out.in_range=false end end
  end
 end
 out.main_known=counts~=nil
 out.prepared=out.main_known and out.materials.main_ready and out.known and out.in_range and out.ability==true
 return out
end
function M.relevant(ctx,e,snapshot)
 local counts=snapshot==nil and M.snapshot(ctx) or snapshot or nil
 return e.broken and (type(counts)=='table' and ((counts[e.broken] or 0)>0 or (counts[e.definition.result_id] or 0)>0)
  or ctx.config.recipe_pins and ctx.config.recipe_pins[e.key]==true
  or e.key=='craft:3049' and ctx.config.progress_goals and ctx.config.progress_goals.active and ctx.config.progress_goals.active.lu_shang==true)
end
local function record(c,owner,create)
 local p=c.fishing_preparation
 if p~=nil and (type(p)~='table' or p.version~=1 or type(p.by_owner)~='table')then return end
 if not p and create then p={version=1,by_owner={}};c.fishing_preparation=p end
 if not p then return end
 local r=p.by_owner[owner]
 if r~=nil and type(r)~='table'then return end
 if not r and create then r={dismissed={}};p.by_owner[owner]=r end
 if r and type(r.dismissed)~='table'then return end
 return r
end
function M.rows(ctx,all)
 local v=require('job_unlock_nearby').context(ctx)
 if not v or type(ctx.counts)~='table'then return {}end
 local counts=M.snapshot(ctx) or false
 local saved=record(ctx.config,v.owner,false);local rows={}
 for _,e in ipairs(M.entries)do
  if M.relevant(ctx,e,counts) and not Preferences.hidden(ctx.config,'uses',e.key)then
   local s=M.status(ctx,e,counts);local skill=RF.effective(ctx.config,e.definition.craft)
   -- Historical credit is not current craft ability. Use current effective skill.
   if s.known and skill and skill>=e.definition.cap-5 then
    local phase=s.at_cap and 'cap' or 'near';local id=e.key..':'..phase
    if all or not(saved and saved.dismissed[id])then
     rows[#rows+1]={id='fishing-prep:'..id,key=e.key,nudge_id=id,kind='fishing_prep',owner=v.owner,
      title=e.definition.name..' repair',objective=s.at_cap and 'Recipe level reached' or ('Recipe level '..e.definition.cap..' coming up'),
      progress='Reference '..e.definition.craft..' '..e.definition.cap..' | Open repair requirements',
      automatic=true,compact=false,priority=40,auto_order=300+#rows,fingerprint=id}
     if not all and #rows>=2 then break end
    end
   end
  end
 end
 return rows
end
function M.current(ctx,row)
 if type(row)~='table'then return end
 for _,r in ipairs(M.rows(ctx,true))do if r.id==row.id and r.owner==row.owner then return r end end
end
function M.dismiss(ctx,row)
 local r=M.current(ctx,row);if not r then return false end
 local s=record(ctx.config,r.owner,true);if not s then return false end
 s.dismissed[r.nudge_id]=true;return true
end
function M.restore(ctx)
 local v=require('job_unlock_nearby').context(ctx);if not v then return false end
 local s=record(ctx.config,v.owner,false);if not s then return false end
 s.dismissed={};return true
end
return M
