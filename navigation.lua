-- Character-owned navigation. Search text and page offsets stay temporary.
local M={}
local tabs={Stats=true,Themes=true,Notifications=true,Crafting=true,Items=true,Pinned=true,Quests=true,Missions=true,Tasks=true,Settings=true}
local views={['Battle Atlas']=true,['Battle Momentum']=true,['Money & trade']=true,['Party parse']=true,['Chat ranks']=true,['Pets & chocobos']=true,['Mog House']=true,['Mog life']=true,Gardening=true,['Activity ranks']=true,['NM journal']=true,['Monster journal']=true,['Treasures & relics']=true,['Skills & gathering']=true,TeleTaxi=true,['PhoenixQuest rank']=true,Travel=true,Gear=true,Progress=true,Fame=true,['Shared quests']=true,['Daily / weekly']=true,Shopping=true,Chocobos=true,Seasonal=true,['XP rings']=true}
local function integer(v,max,default)
    return type(v)=='number' and v==v and v%1==0 and v>=0 and v<=max and v or default
end
function M.ensure(c)
    c.ui=c.ui or {}
    local n=type(c.ui.navigation)=='table' and c.ui.navigation or {}
    c.ui.navigation=n
    n.tab=tabs[n.tab] and n.tab or 'Quests'
    n.filter=integer(n.filter,3,2);n.region=integer(n.region,11,0)
    n.craft_panel=integer(n.craft_panel,7,0)
    n.nearby=n.nearby==true;n.task_view=views[n.task_view] and n.task_view or 'Progress'
    n.task_group=require('task_menu_ui').valid(n.task_group)
    if n.task_view=='Seasonal' and n.task_group=='daily' then n.task_group='everyday' end
    if type(n.selected)~='string' or not require('catalog')[n.selected] then n.selected=nil end
    return n
end
function M.capture(ui)
    return {tab=ui.tab,filter=ui.filter[1],region=ui.region[1],selected=ui.selected,
        craft_panel=integer(type(ui.craft_panel)=='table' and ui.craft_panel[1] or nil,7,0),
        nearby=ui.nearby_mode and ui.nearby_mode[1]==true or false,task_view=ui.task_view or 'Progress',task_group=require('task_menu_ui').valid(ui.task_group)}
end
function M.restore(c,ui)
    local n=M.ensure(c)
    ui.tab=n.tab;ui.filter={n.filter};ui.region={n.region};ui.selected=n.selected
    ui.nearby_mode={n.nearby};ui.task_view=n.task_view;ui.task_group=n.task_group
    ui.craft_panel={n.craft_panel}
    ui.task_nav_owner=c;ui.task_nav_view=n.task_view;ui.task_nav_reveal=true;ui.task_pages={} -- preserve the saved category until an explicit route changes
end
function M.persist(c,ui,before)
    local after=M.capture(ui)
    for _,key in ipairs({'tab','filter','region','selected','nearby','task_view','task_group','craft_panel'}) do
        if before[key]~=after[key] then c.ui.navigation=after;M.ensure(c);return true end
    end
    return false
end
return M
