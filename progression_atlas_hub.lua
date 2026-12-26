-- One native window for all three progression maps. Tabs preserve their own
-- selected nodes, filters and scroll state, rather than spawning overlapping windows.
local Nav=require('colored_nav_ui')
local Style=require('atlas_style')
local Menu=require('task_menu_ui')
local M={visible={false}}
local modules={missions='mission_tree_ui',quests='quest_tree_ui',battles='battle_atlas_ui'}
local entries={
 {key='missions',label='Missions',id='pq_progression_atlas_missions',color=Nav.colors.ice,tip='Nation stories, Zilart, Chains of Promathia and Treasures of Aht Urhgan'},
 {key='quests',label='Quests',id='pq_progression_atlas_quests',color=Nav.colors.green,tip='All quests, prerequisite chains, rewards and eligibility references'},
 {key='battles',label='Battles',id='pq_progression_atlas_battles',color=Nav.colors.gold,tip='BCNM, KSNM, ENM, Assault and Nyzul Isle'}
}
local mission_alias={sandy='sandoria',sandoria='sandoria',bastok='bastok',windy='windurst',windurst='windurst',zm='zilart',zilart='zilart',pm='cop',cop='cop',toau='toau',au='toau'}
local battles={all=true,bcnm=true,ksnm=true,enm=true,assault=true,nyzul=true}
local function owner(c)return c and c.mog_rank and c.mog_rank.owner end
local function clear()
 for _,name in pairs(modules)do local ui=package.loaded[name];if ui and ui.close then ui.close()end end
end
function M.close()M.visible[1]=false;M.state=nil;clear()end
-- Will be called only on an explicit navigation action. No state or
-- per-character progress is edited by opening or switching the hub.
function M.open(c,tab,section)
 if not modules[tab or 'battles'] then return false end
 tab=tab or 'battles'
 if tab=='missions' and section then section=mission_alias[section];if not section then return false end end
 if tab=='battles' and section and not battles[section]then return false end
 if not M.state or M.state.config~=c or M.state.owner~=owner(c)then
  clear();M.state={config=c,owner=owner(c),tab=tab,raise=true}
 end
 local ui=require(modules[tab])
 if section or not ui.state or ui.state.config~=c or not ui.visible[1] then
  if not ui.open(c,section)then return false end
 end
 M.state.tab=tab;M.state.raise=true;M.visible[1]=true;return true
end
-- Universal crossover from ordinary walkthrough details. Focus by exact
-- catalog key, not by current mission, title search, or last Atlas tab.
function M.show_in_tree(c,kind,key)
 if kind=='mission' then
  local mission=require('missions').data.by_key[key]
  if not mission or not M.open(c,'missions') then return false end
  return require('mission_tree_ui').focus(c,key)
 elseif kind=='quest' then
  if not require('quest_tree').by_key[key] or not M.open(c,'quests') then return false end
  return require('quest_tree_ui').focus(c,key)
 end
 return false
end
-- Cross-link from an item/spell: focus its exact fight and make its whole
-- reward list visible, independent of the previous completion filter.
function M.open_reward(c,ctx,id,group)
 if not M.open(c,'battles',group)then return false end
 local ui=require('battle_atlas_ui')
 if not ui.open_reward(c,ctx,id,group) then return false end
 M.state.return_job=true;return true
end
function M.command(c,arg)
 arg=arg and arg:lower()
 if arg=='quests' or arg=='quest' then return M.open(c,'quests')end
 if arg=='missions' or arg=='mission' then return M.open(c,'missions')end
 if mission_alias[arg]then return M.open(c,'missions',arg)end
 if not arg or arg=='battles' or arg=='battle'or battles[arg]then return M.open(c,'battles',battles[arg] and arg or nil)end
 return false
end
function M.draw(i,ctx)
 local m=M.state
 if not M.visible[1]then return end
 if not m or m.config~=ctx.config or m.owner~=owner(ctx.config)then M.close();return end
 if i.SetNextWindowSize then i.SetNextWindowSize({900,625},4)end
 if i.SetNextWindowSizeConstraints then i.SetNextWindowSizeConstraints({390,330},{100000,100000})end
 if m.raise then if i.SetNextWindowFocus then i.SetNextWindowFocus()end;m.raise=false end
 local skin=Style.push(i)
 if i.Begin('Progression Atlas###pq_progression_atlas',M.visible,0)then
  local w=Menu.region(i,820,450)
  local tab=Nav.draw(i,entries,m.tab,w,3)
  if tab and tab~=m.tab then
   local nextui=require(modules[tab])
   if not nextui.state or nextui.state.config~=ctx.config or not nextui.visible[1]then nextui.open(ctx.config)end
   m.tab=tab
  end
  if m.return_job and ctx.return_job_tree and i.Button('Back to Job Tree##pq_atlas_return_job')then
   m.return_job=nil;M.visible[1]=false;m.keep=true;ctx.return_job_tree()
  end
  i.Separator()
  local ui=require(modules[m.tab])
  -- Child content never creates another window; only one draw path is active.
  local view={};for k,v in pairs(ctx)do view[k]=v end
  local opened=false
  if ctx.open_tracker_row then view.open_tracker_row=function(row)ctx.open_tracker_row(row);opened=true end end
  if M.visible[1] then ui.draw_content(i,view)end
  if opened then M.visible[1]=false;m.keep=true elseif not ui.visible[1] then M.visible[1]=false end
 end
 i.End();Style.pop(i,skin)
 if not M.visible[1]then if m.keep then m.keep=nil else M.close()end end
end
return M
