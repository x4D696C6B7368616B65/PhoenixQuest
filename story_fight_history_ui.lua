-- Read-only aggregate of source-verified story encounters and optional manual
-- notes. Never equate a roster with server participant credit or a journal clear.
local Party=require('battle_atlas_party')
local H=require('battle_atlas_history')
local Help=require('ui_help')
local Theme=require('theme')
local M={}
local function is_mission(key)return type(key)=='string' and key:match('^%a+:%d+$')~=nil end
local function time_of(r)return tonumber(r.finished or r.at or r.started or 0)or 0 end
local function history_module(key)return is_mission(key) and 'mission_fight_history' or 'quest_fight_history' end
local function has_guide_combat(key)
 local guides=require(is_mission(key) and 'mission_guides' or 'quest_guides')
 local guide=guides[key]
 for _,step in ipairs(guide and guide.steps or {})do
  local title=tostring(step.title or ''):lower()
  if title:find('defeat',1,true) or title:find('win ',1,true) or title:find('kill ',1,true) or title:find('battle',1,true) or title:find('fight ',1,true)then return true end
 end
 return false
end
local function valid(ctx)
 local p=ctx and ctx.config and ctx.config.mog_rank
 local state=ctx and ctx.state
 if not p or type(p.owner)~='string' or p.owner=='' then return end
 if state and (state.owner and state.owner~=p.owner or state.bound_config and state.bound_config~=ctx.config)then return end
 return p.owner
end
function M.rows(ctx,key)
 local owner=valid(ctx);if not owner then return {}end
 local out={}
 local function append(rows)
  for _,r in ipairs(rows or {})do if type(r)=='table' and r.owner==owner then out[#out+1]=r end end
 end
 append(require(history_module(key)).rows(ctx,key))
 append(require('story_field_fight_history').rows(ctx,key))
 append(H.read(ctx.config,'story:'..key))
 table.sort(out,function(a,b)return time_of(a)>time_of(b)end)
 return out
end
-- Avoid rescanning years of fight records every render. Only immutable
-- list boundaries change on append/trim, and ownership is checked before use.
local memo=setmetatable({},{__mode='k'})
local ledgers={'mission_fight_observed','quest_fight_history','story_field_fight_history','battle_atlas_manual'}
local function cached(ctx,key)
 local owner=valid(ctx);if not owner then return {}end
 local c=ctx.config;local p=c.mog_rank;local slot=memo[c]
 if not slot or slot.owner~=owner then slot={owner=owner,keys={}};memo[c]=slot end
 local sig={};for _,name in ipairs(ledgers)do
  local h=p[name];local r=type(h)=='table'and h.runs
  sig[#sig+1]=r or false;sig[#sig+1]=r and #r or 0;sig[#sig+1]=r and r[1] or false;sig[#sig+1]=r and r[#r]or false
 end
 local changed=not slot.sig
 if not changed then for i,v in ipairs(sig)do if v~=slot.sig[i]then changed=true;break end end end
 if changed then slot.keys={};slot.sig=sig end
 if not slot.keys[key]then
  if (slot.n or 0)>128 then slot.keys={};slot.n=0 end
  slot.keys[key]=M.rows(ctx,key);slot.n=(slot.n or 0)+1
 end
 return slot.keys[key]
end
function M.relevant(ctx,key)
 if not valid(ctx)then return false end
 local mod=require(history_module(key))
 local field=require('story_field_fight_history')
 return (mod.supported and mod.supported(key)) or (field.supported and field.supported(key)) or has_guide_combat(key) or #cached(ctx,key)>0
end
local function result(r)
 if r.result_source=='manual' or r.source=='manual' then return 'Self-reported '..(r.result=='win' and 'win' or r.result=='loss' and 'loss' or 'unknown result') end
 if r.source=='field-defeat' or r.result_source=='credited party defeat observed' or r.result_source=='credited party defeat' or r.field_observed or r.encounter_type=='field' or r.result=='defeat' or r.result=='credited defeat' then return 'Party defeat witnessed (not journal clear)' end
 if r.result=='win' and (r.observed or r.result_source=='victory exit') then return r.repeat_or_skip and 'Victory receipt observed (repeat/helper/skip flag)' or 'Victory receipt observed' end
 if r.result=='loss' then return 'Loss receipt observed' end
 return tostring(r.label or r.result_source or 'Result not confirmed')
end
function M.preview(ctx,key)
 local rows=cached(ctx,key);if #rows==0 then return {}end
 local r=rows[1];local label,roles=Party.summary(r)
 local lines={#rows..' fight record(s) · latest: '..tostring(r.name or 'Encounter')..' · '..result(r),label}
 if #roles>0 then lines[#lines+1]=table.concat(roles,' · ')end
 if #rows>1 then lines[#lines+1]='Open walkthrough for all '..#rows..' records.'end
 return lines
end
local limits=setmetatable({},{__mode='k'})
local function text(i,c,s)
 i.PushStyleColor(0,c);Help.literal(i,tostring(s),true);i.PopStyleColor()
end
local function title(key)
 if is_mission(key)then local r=require('mission_data').by_key[key];return r and r.name or key end
 return require('catalog')[key]or key
end
function M.draw(i,ctx,key)
 local rows=cached(ctx,key)
 if #rows==0 and not M.relevant(ctx,key) then return end
 local c=ctx.config
 local h=limits[c] or {};limits[c]=h
 local active=H.active(c);local ours=active and active.fight_id=='story:'..key
 if i.CollapsingHeader('Fight history ('..#rows..')##story_history_'..key) or ours then
  if #rows==0 then text(i,Theme.colors.muted,'No individual fight recorded. Earlier journal completion does not identify the party.')end
  local n=h[key]or 20
  for j=1,math.min(n,#rows)do
   local r=rows[j];local label,roles,matched=Party.summary(r)
   local stamp=time_of(r);local manual=r.result_source=='manual' or r.source=='manual'
   local color=manual and Theme.colors.amber or r.result=='win' and Theme.colors.green or Theme.colors.muted
   text(i,color,(r.name or 'Encounter')..' · '..result(r)..(stamp>0 and (' · '..os.date('%Y-%m-%d %H:%M',stamp))or ''))
   text(i,Theme.colors.muted,label)
   for _,role in ipairs(roles)do text(i,Theme.colors.text,role)end
   if r.roster_entry and r.roster_victory and not matched then
    text(i,Theme.colors.muted,'Entry roster (different or not fully matched):')
    for _,m in ipairs(r.roster_entry.members or {})do text(i,Theme.colors.text,(m.name or '?')..': '..Party.job(m))end
   end
   if r.credited_actor and r.roster_victory then
    for _,member in ipairs(r.roster_victory.members or {})do if member.id==r.credited_actor then text(i,Theme.colors.muted,'Killing blow: '..(member.name or '?'));break end end
   end
   if r.result_source and not manual then text(i,Theme.colors.muted,'Evidence: '..r.result_source)end
   if r.keys and #r.keys>1 then text(i,Theme.colors.muted,'Shared encounter; this receipt does not prove every linked story was cleared.')end
   i.Separator()
  end
  if #rows>n and i.Button('Show older records##story_history_more_'..key)then h[key]=n+20 end
  text(i,Theme.colors.muted,'Observed roster is local memory, not a server participant list. A fight victory does not prove a later quest turn-in.')
  if ctx.battle_context then
   if ours then
    text(i,Theme.colors.amber,'Manual fight note active (self-report, not an automatic clear).')
    for j,v in ipairs({{'win','Win'},{'loss','Loss'},{'unknown','Unknown'}})do
     if j>1 then i.SameLine()end
     if i.Button('Finish '..v[2]..'##story_finish_'..key..v[1])and H.finish(c,v[1],ctx.battle_context(),os.time())then ctx.save()end
    end
    if i.Button('Discard manual note##story_discard_'..key)and H.discard(c,ctx.battle_context())then ctx.save()end
   elseif not active then
    if i.Button('Start manual fight note##story_start_'..key)and H.start(c,{id='story:'..key,group='story',name=title(key)},ctx.battle_context(),os.time())then ctx.save()end
    Help.tip(i,'For unrecognized encounters or missed receipts only. Capture current roster; finish the note after the encounter. Does not change quest or mission completion.')
   else text(i,Theme.colors.muted,'Another manual encounter note is active in the Battle Atlas.')end
  end
 end
end
return M
