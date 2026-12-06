local G=require('fishing_routes')
local D=G.data
local M={}
local function text(i,s)i.TextWrapped(s)end
local function save(ctx)if ctx.save_navigation then ctx.save_navigation()elseif ctx.save then ctx.save()end end
local function view(ctx)
 local c=G.context(ctx);if not c then M.session=nil;return end
 if not M.session or M.session.owner~=c.owner or M.session.config~=ctx.config then
  M.session={owner=c.owner,config=ctx.config,all={false}}
 end
 local s=M.session
 if not s.spot then for _,spot in ipairs(D.spots)do if spot.zone==c.zone then s.spot=spot.id;break end end end
 return s,c
end
local function select(i,label,entries,current)
 local names,index={},-1
 for n,r in ipairs(entries)do names[n]=r.name;if r.id==current then index=n-1 end end
 local v={index}
 if i.Combo(label,v,table.concat(names,'\0')..'\0\0')then return entries[v[1]+1] and entries[v[1]+1].id,true end
 return current,false
end
local function tackle_rows(map)
 local out={{id=0,name='Use equipped (if known)'}}
 local rest={};for id,r in pairs(map)do rest[#rest+1]={id=id,name=r.name}end
 table.sort(rest,function(a,b)return a.name<b.name end)
 for _,r in ipairs(rest)do out[#out+1]=r end
 return out
end
local bait_rows,rod_rows=tackle_rows(D.baits),tackle_rows(D.rods)
local function actual(s,c)return (s.bait and s.bait~=0)and s.bait or c.bait_id,(s.rod and s.rod~=0)and s.rod or c.rod_id end
local function recipe_links(i,ctx,bait_id,owner)
 if not bait_id then return end
 for _,e in ipairs(require('fishing_craft_guidance').entries)do
  if e.kind=='bait' and e.definition.result_id==bait_id then
   if i.SmallButton('Craft '..e.definition.name..'##fishroute_recipe:'..e.key)and ctx.open_tracker_row then local fresh=G.context(ctx);if fresh and fresh.owner==owner then ctx.open_tracker_row({kind='craft',key=e.key})end end
  end
 end
end
function M.open(ctx,row)
 if not G.current(ctx,row)then return false end
 local s=view(ctx);local g=G.goal(ctx);if not s or not g then return false end
 s.spot=g.spot;s.fish=g.fish;s.bait=g.bait;s.rod=g.rod;s.all[1]=true;M.open_requested=true
 if ctx.open_fishing then ctx.open_fishing()end
 return true
end
function M.nudge(i,ctx,row,interactive)
 if not G.current(ctx,row)then return end
 local g,c=G.goal(ctx);if not g then return end
 local names={}
 if D.baits[g.bait]then names[#names+1]=D.baits[g.bait].name end
 if D.rods[g.rod]then names[#names+1]=D.rods[g.rod].name end
 if #names>0 then text(i,table.concat(names,' | '))end
 if c.skill and c.skill>=D.fish[g.fish].cap then text(i,'Reference cap reached — choose another goal when ready.')end
 if i.SmallButton('Fishing details##fishroute_goal')and interactive~=false then M.open(ctx,row)end
 if i.SmallButton('Unpin##fishroute_goal')and interactive~=false and G.unpin(ctx,row)then save(ctx)end
end
function M.draw(i,ctx)
 if M.open_requested and type(i.SetNextItemOpen)=='function'then i.SetNextItemOpen(true);M.open_requested=nil end
 if not i.CollapsingHeader('Fishing waters & skill-up goal')then return end
 local s,c=view(ctx);if not s then text(i,'Waiting for your current character and zone.');return end
 text(i,'Fishing '..(c.skill and tostring(c.skill)or '?')..' | Preferred target: reference cap around '..(c.skill and tostring(c.skill+12)or 'your skill +12'))
 text(i,'Static reference waters, not live fish counts. +12 is a preference, not a guaranteed skill-up rate.')
 local function gear(kind,map)
  if map[c[kind..'_id']]then return map[c[kind..'_id']].name end
  local status=c[kind..'_status']
  if status=='empty'then return kind..' slot empty' end
  if status=='other'then return kind..' slot: item '..tostring(c[kind..'_other_id'])..' (outside reference tackle)'  end
  return kind..' unknown'
 end
 local equipped={gear('bait',D.baits),gear('rod',D.rods)}
 text(i,'Equipped: '..table.concat(equipped,' | '))
 i.Checkbox('Browse all supported waters##fishroute_all',s.all)
 local spots={}
 for _,r in ipairs(D.spots)do if s.all[1]or r.zone==c.zone then spots[#spots+1]={id=r.id,name=r.zone_name..' → '..r.area}end end
 if #spots==0 then text(i,'No reference waters in this zone yet. Browse supported waters; coverage is not exhaustive.');return end
 local visible=false;for _,r in ipairs(spots)do if r.id==s.spot then visible=true end end
 if not visible then s.spot=spots[1].id;s.fish=nil end
 local changed;s.spot,changed=select(i,'Water area##fishroute_spot',spots,s.spot);if changed then s.fish=nil end
 s.bait=select(i,'Compare bait##fishroute_bait',bait_rows,s.bait or 0)
 s.rod=select(i,'Compare rod##fishroute_rod',rod_rows,s.rod or 0)
 local bait,rod=actual(s,c)
 if (s.bait or 0)~=0 or (s.rod or 0)~=0 then text(i,'Comparison only — selected tackle is not automatically equipped.')end
 local spot=G.by_spot[s.spot]
 if not spot then return end
 if spot.zone~=c.zone then text(i,'Other zone — access and safety are not confirmed.')end
 if ctx.open_fishing_travel and i.SmallButton('Plan travel to '..spot.zone_name..'##fishroute_travel')then local fresh=G.context(ctx);if fresh and fresh.owner==c.owner then ctx.open_fishing_travel(spot.zone)end end
 local pool=G.pool(s.spot,bait,c.skill)
 if not bait then text(i,'Choose a comparison bait or equip known fishing tackle to see its fish mix.')
 elseif #pool==0 then text(i,'No matching fish in this reference water for that bait. This does not rule out other catches.')
 else
  text(i,'Fish matching '..D.baits[bait].name..' ('..#pool..') — high-cap fish stay visible:')
  for _,r in ipairs(pool)do
   local f=r.fish
   if i.Selectable(f.name..' | cap '..f.cap..' | '..r.label..'##fishroute_fish:'..f.id,s.fish==f.id)then s.fish=f.id end
  end
 end
 if bait==16998 and (s.spot=='116:5' or s.spot=='238:1' or s.spot=='239:1' or s.spot=='241:1')then
  text(i,'Insect Paste, pinned game-data reference: Lake Tepokalipuka matches only Moat Carp among fish, but lists monster hooks. Windurst Woods, Waters and Walls list no monster hooks, but Gold Carp can also bite on Halcyon. Both list junk. A bite does not guarantee a catch; these lists do not show carp per hour.')
 end
 text(i,'Items and monsters are separate from the bait fish mix. Conditions, key items and depletion are not checked.')
 if i.CollapsingHeader('Possible items & monsters##fishroute_other')then
  for _,id in ipairs(spot.items)do local item=D.fish[id];text(i,'Item: '..item.name..((item.keyitem>0 or item.quest_only)and ' | special conditions' or ''))end
  local count=0
  for _,m in ipairs(spot.monsters or {})do
   if m.bait==0 or m.bait==bait or m.alt_bait==bait then
    count=count+1;text(i,'Monster: '..m.name..(m.special and ' | special conditions' or ''))
   end
  end
  if #spot.items==0 then text(i,'No item entries in this reference area.')end
  if count==0 then text(i,'No matching monster entries in this reference area; not a live safety check.')end
 end
 recipe_links(i,ctx,bait,c.owner)
 local f=s.fish and D.fish[s.fish]
 if f then
  text(i,'Target: '..f.name..' | reference cap '..f.cap)
  text(i,G.rod_note(rod,f.id))
  if f.keyitem>0 or f.quest_only then text(i,'Special prerequisite applies; readiness is not verified.')end
  local matched=false;for _,r in ipairs(pool)do if r.fish.id==f.id then matched=true end end
  if matched and i.SmallButton('Pin this fish & water to MogJournal##fishroute_pin')then
   if G.pin(ctx,s.spot,f.id,bait,rod,c.owner)then save(ctx)end
  elseif not matched then text(i,'Selected target does not match this bait. Pick an alternative below.')end
  if i.CollapsingHeader('Compare bait mixes for '..f.name..'##fishroute_alternatives')then
   for _,r in ipairs(G.alternatives(s.spot,f.id))do
    local names={};for _,p in ipairs(r.pool)do names[#names+1]=p.fish.name..' ('..p.fish.cap..')'end
    if i.SmallButton(r.bait.name..'##fishroute_alt:'..r.bait.id)then s.bait=r.bait.id end
    text(i,table.concat(names,', '))
   end
  end
 end
 if i.CollapsingHeader('Skill-up goal suggestions##fishroute_suggestions')then
  text(i,'Closest to your preferred +12 cap first. These are reference options, not proof you can land them or enter the zone.')
  local suggestions=G.suggestions(ctx,not s.all[1])
  if #suggestions==0 then text(i,c.skill and 'No higher-cap reference targets in this scope.'or 'Current fishing skill is unknown; no level is guessed.')end
  for n=1,math.min(12,#suggestions)do
   local r=suggestions[n]
   if i.Selectable(r.fish.name..' | cap '..r.fish.cap..' | '..r.spot.zone_name..' → '..r.spot.area..'##fishroute_suggest:'..r.spot.id..':'..r.fish.id,false)then
    s.spot=r.spot.id;s.fish=r.fish.id
    local a=G.alternatives(s.spot,s.fish);if #a>0 then s.bait=a[1].bait.id end
   end
  end
 end
 local g=G.goal(ctx)
 if g then text(i,'Pinned goal stays selected until you change or unpin it; gaining skill never silently switches your target.')end
 if i.CollapsingHeader('Reference scope##fishroute_scope')then
  text(i,'32 water areas across 20 selected zones. Pinned Phoenix source reference, not deployed-server verification. Fish lists use area groups and bait affinity; no AH or live pool queries.')
  text(i,'Rod ratings are warnings, not break-proof recommendations. Craftable bait and rod repair details are under Fishing preparation.')
 end
end
return M
