local H=require('craft_history');local C=require('craft_cosmetics');local T=require('theme');local M={page=1,search={''}}
local function text(i,c,s)i.PushStyleColor(0,c);i.TextWrapped(s);i.PopStyleColor()end
local function item(ctx,id)return ctx.item_name and ctx.item_name(id) or ('Item '..tostring(id))end
local function xp(i,ctx)
 local X=require('activity_xp');local now=os.time();local a=X.view(ctx.config,'craft_success',now);local b=X.view(ctx.config,'craft_failure',now)
 text(i,T.colors.muted,string.format('Synth XP today: success %d / 30 | failure %d / 10 | shared craft %d / 50',a.today,b.today,a.shared))
 text(i,T.colors.muted,'Each confirmed success or failure: +1 XP until its daily cap. HQ, titles and material quantities add no extra XP.')
end
local function summary(i,t)
 text(i,T.colors.text,string.format('%d successful synths | %d verified HQ | %d unique recipes',t.success,t.hq,t.unique))
 text(i,T.colors.muted,string.format('%d failed synths | %d ingredient units lost',t.failed,t.lost_units))
end
-- Selection is display-only and scoped to the current character/configuration.
M.history_states=setmetatable({},{__mode='k'})
local Fit=require('board_tile_ui').fit
local Tip=require('card_tooltip_ui')
local function width(v)return type(v)=='number' and v or type(v)=='table' and (v.x or v[1])end
local function available(i)return math.max(1,width(i.GetContentRegionAvail()) or 1)end
local function padding(i)
 if i.GetStyle then local ok,v=pcall(function()return width(i.GetStyle().FramePadding)end);if ok and type(v)=='number'then return v end end
 return 7
end
local function button(i,label,id)return i.SmallButton(Fit(i,label,math.max(0,available(i)-2*padding(i)))..id)end
local function quality(r)return r.hq==true and 'HQ' or r.hq==false and 'NQ' or 'Quality unknown'end
local function name(ctx,r)return r.recipe_name or (r.output_id and item(ctx,r.output_id)) or 'Unresolved recipe'end
local function result(r)
 if r.failed then return 'Failed' end
 if r.outcome=='desynth_success'then return 'Desynthesis' end
 return quality(r)
end
local function tip(i,s)
 if i.IsItemHovered and i.IsItemHovered() and i.BeginTooltip then local open=Tip.begin(i);i.TextWrapped(s);Tip.finish(i,open)end
end
local function history_xp(i,ctx)
 local X=require('activity_xp');local now=os.time();local a=X.view(ctx.config,'craft_success',now);local b=X.view(ctx.config,'craft_failure',now)
 text(i,T.colors.muted,string.format('XP today: success %d/30 | failure %d/10 | shared %d/50',a.today,b.today,a.shared))
end
function M.history(i,ctx)
 local t=H.ensure(ctx.config);local owner=tostring(ctx.config.mog_rank.owner or '');local s=M.history_states[ctx.config]
 if not s or s.owner~=owner then s={page=1,owner=owner};M.history_states[ctx.config]=s end
 -- Character switches may reuse the same config table and receipt numbers.
 -- Scope every history control so an old press cannot activate the new owner.
 local scoped=type(i.PushID)=='function' and type(i.PopID)=='function'
 if scoped then i.PushID('craft_history:'..owner)end
 summary(i,t.total);history_xp(i,ctx)
 local pages=math.max(1,math.ceil(#t.history/10));s.page=math.max(1,math.min(s.page,pages))
 if #t.history>10 then
  s.page=require('list_browser_ui').pager(i,s.page,pages,'Newer##synth','Older##synth')
  text(i,T.colors.muted,'Page '..s.page..' / '..pages)
 end
 if button(i,'Help','##synth')then s.help=not s.help end
 if s.help then
  text(i,T.colors.muted,'Recorded while observed. Earlier crafts are unknown. HQ is unknown without a matching self animation. No inventory backfill.')
  text(i,T.colors.muted,'Each confirmed success or failure: +1 XP until its daily cap. HQ, titles and material quantities add no extra XP. Desynthesis is tracked separately and does not award synth XP.')
  text(i,T.colors.muted,'Latest '..#t.history..' results retained; lifetime totals survive history pruning. Desynthesis successes: '..t.total.desynth)
 end
 if #t.history==0 then text(i,T.colors.muted,'No completed synths recorded yet.');if scoped then i.PopID()end;return end
 local first=(s.page-1)*10+1;local last=math.min(#t.history,s.page*10);local selected
 for index=first,last do local r=t.history[index];if r.receipt_id==s.selected then selected=r;break end end
 if not selected then selected=t.history[first];s.selected=selected.receipt_id end
 for index=first,last do local r=t.history[index]
  local label=result(r)..' | '..name(ctx,r)..' | '..os.date('%m-%d %H:%M',r.at)
  local color=r.failed and T.colors.amber or T.colors.green
  i.PushStyleColor(0,color)
  if i.Selectable(Fit(i,label,available(i))..'###synth:'..r.receipt_id,r.receipt_id==s.selected)then selected=r;s.selected=r.receipt_id end
  i.PopStyleColor();tip(i,label)
 end
 if i.Separator then i.Separator()end
 local r=selected
 text(i,T.colors.text,name(ctx,r)..' | '..os.date('%Y-%m-%d %H:%M',r.at))
 text(i,r.failed and T.colors.amber or T.colors.green,r.outcome..' | '..(r.craft or 'Craft unresolved'))
 if r.successful then text(i,T.colors.text,item(ctx,r.output_id)..' x'..r.output_count..' | '..quality(r))end
 if r.failed then
  text(i,T.colors.amber,r.lost_units..' ingredient units lost')
  local ids={};for id in pairs(r.lost_counts)do ids[#ids+1]=tonumber(id)end;table.sort(ids)
  for _,id in ipairs(ids)do text(i,T.colors.muted,item(ctx,id)..' x'..(r.lost_counts[id] or r.lost_counts[tostring(id)]))end
 end
 text(i,T.colors.muted,r.recipe_key or ('Recipe: '..r.recipe_status))
 local source=r.outcome=='desynth_success' and 'Desynthesis (no synth XP)' or (r.successful and 'craft_success' or 'craft_failure')
 text(i,T.colors.muted,'+'..tostring(r.xp or 0)..' XP | Source: '..source)
 if r.recipe_key and ctx.open_recipe then
  if button(i,'View recipe','##synth:'..r.receipt_id)then ctx.open_recipe(r.recipe_key)end
  tip(i,'View recipe')
 end
 if scoped then i.PopID()end
end
function M.trophies(i,ctx)
    if require('trophy_wall_ui').gate(i,ctx,'craft',M.selected)then return end
 local t=H.ensure(ctx.config);summary(i,t.total);xp(i,ctx)
 text(i,T.colors.muted,'Crafting accomplishments are separate from owning a crafted item. Titles and palettes are cosmetic; synthesis titles reflect recorded synth counts, not game skill.')
 if i.CollapsingHeader('Crafting progress')then require('activity_goals_ui').browser(i,ctx,'crafting')end
 local A=require('activity_ranks');C.register(A,ctx.config)
 if i.InputText('Find crafting title',M.search,100)then end
 local query=M.search[1]:lower();local count=0
 for _,key in ipairs(A.order)do if key:match('^synth_')then local d=A.data[key];local n=C.count(ctx.config,key)
  local earned_titles={};for j,title in ipairs(d.titles)do if n>=d.thresholds[j]then earned_titles[#earned_titles+1]=title end end
  if #earned_titles>0 and (d.name..' '..table.concat(earned_titles,' ')):lower():find(query,1,true)then
   count=count+1
   if i.CollapsingHeader(d.name..' | '..n..'##crafttrophy:'..key)then
    for j,title in ipairs(d.titles)do local earned=n>=d.thresholds[j]
     if earned then text(i,d.color,title..' | '..n..' / '..d.thresholds[j]..' | EARNED') end
     if earned then
      if i.SmallButton('Use title##crafttitle:'..key..':'..j)then A.set_title_rank(ctx.config,key,j);ctx.save()end
      i.SameLine();if i.SmallButton('Use palette##craftpalette:'..key..':'..j)then A.set_theme(ctx.config,key,j);ctx.save()end
     end
    end
   end
  end
 end end
 if count==0 then text(i,T.colors.muted,'No matching recorded crafting accomplishments.')end
 text(i,T.colors.muted,'Crafting titles appear here as you earn them from observed results. Cancellations do not count.')
 if i.CollapsingHeader('Recipe milestones')then
  for _,target in ipairs({1,10,25,50,100})do
   if t.total.unique>=target then text(i,T.colors.green,target..' unique successful recipes | '..t.total.unique..' / '..target)
   else text(i,T.colors.muted,'')end
  end
  text(i,t.total.hq>0 and T.colors.green or T.colors.muted,t.total.hq>0 and 'First verified HQ | EARNED' or '')
 end
end
return M
