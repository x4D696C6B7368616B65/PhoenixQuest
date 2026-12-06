local B=require('ninja_tool_bundling')
local I=require('inventory')
local M={}
local unavailable='Bagging task controls unavailable until your character is loaded.'
local function writable(ctx)
 local c,state=ctx.config,ctx.state
 if type(state)~='table' or type(state.owner)~='string' or not state.owner:match('^[1-9]%d*:[A-Za-z]+$')
  or state.bound_config~=c or type(ctx.garden_plan_context)~='function' then return false end
 local owner=state.owner
 local ok,live=pcall(ctx.garden_plan_context)
 return ok and type(live)=='table' and live.owner==owner and ctx.config==c and ctx.state==state
  and state.owner==owner and state.bound_config==c
end
local function can_write(imgui,ctx)
 if writable(ctx) then return true end
 imgui.TextWrapped(unavailable);return false
end
local function instructions(imgui,ctx,id,suffix)
 local tool=B.tools[id]
 imgui.TextWrapped('99 '..tool.name..' + 1 Wijnruit -> 1 Toolbag ('..tool.name..').')
 local rows,owned,ready=B.requirements(id,ctx.counts)
 imgui.TextWrapped(type(ctx.counts)=='table' and type(ctx.counts._main)=='table' and ('Materials: '..I.ready_label(owned,ready)..' | One bag') or 'Inventory unknown')
 for _,r in ipairs(rows) do
  local name=r.id==951 and 'Wijnruit' or tool.name
  imgui.TextWrapped(name..': INV '..tostring(r.main_have or '?')..' / '..r.need..' | Owned '..tostring(r.have or '?')..' '..I.location(ctx.counts,r.id))
 end
 imgui.TextWrapped('Free slot: not checked. Keep at least 1 empty Inventory slot BEFORE trading. Trade the tools and Wijnruit together.')
 if imgui.CollapsingHeader('NPC / Wijnruit sources##'..suffix) then
  imgui.TextWrapped('Visit any Ominous Cloud:')
  imgui.TextWrapped("Southern San d'Oria -> x -41.550, z -2.845")
  imgui.TextWrapped('Port Bastok -> x 146.962, z -63.316')
  imgui.TextWrapped('Windurst Woods -> x -20.632, z -40.554')
  imgui.TextWrapped("Wijnruit: Pourette -> Southern San d'Oria (x 33.283, z -12.920), or Taraihi-Perunhi -> Windurst Woods (x 99.642, z -59.969). Their nation must control Derfland; check shop stock.")
 end
end
local function checklist(imgui,ctx,id,suffix)
 local t=B.get(ctx.config,id)
 local labels={
  'Gather 99 '..B.tools[id].name..' + 1 Wijnruit in Inventory',
  'Visit Ominous Cloud with 1 empty Inventory slot',
  'Trade together and receive the toolbag',
 }
 imgui.TextWrapped('Manual checklist | '..B.progress(ctx.config,id)..'/3. Tick after each action; owning an old bag does not complete this task.')
 if not can_write(imgui,ctx) then return end
 for i,label in ipairs(labels) do
  local checked={type(t.steps)=='table' and t.steps[tostring(i)]==true}
  if imgui.Checkbox(label..'##'..suffix..'_'..i,checked) and can_write(imgui,ctx) and B.mark(ctx.config,id,i,checked[1]) then ctx.save() end
 end
end
function M.recipe(imgui,ctx,def,key)
 if not B.supported(def) then return end
 if not imgui.CollapsingHeader('Bag Ninja Tools##'..key) then return end
 local id=def.result_id;local suffix='bag_recipe_'..key
 instructions(imgui,ctx,id,suffix)
 local t=B.get(ctx.config,id)
 if not can_write(imgui,ctx) then return end
 if imgui.Button((t and t.pinned==true and 'Update MogJournal task##' or 'Add to MogJournal##')..suffix) and can_write(imgui,ctx) then B.add(ctx.config,def,key);ctx.save();t=B.get(ctx.config,id) end
 if t and t.pinned==true then checklist(imgui,ctx,id,suffix) end
end
function M.pinned(imgui,ctx)
 local rows=B.pinned(ctx.config)
 if #rows>0 then imgui.TextWrapped('NINJA TOOL BAGGING | '..#rows) end
 for _,id in ipairs(rows) do
  local t=B.get(ctx.config,id);local suffix='bag_task_'..id
  if imgui.CollapsingHeader('Bag '..B.tools[id].name..' | '..B.progress(ctx.config,id)..'/3##'..suffix) then
   instructions(imgui,ctx,id,suffix);checklist(imgui,ctx,id,suffix)
   if type(t.recipe)=='string' and ctx.open_recipe and imgui.Button('Open recipe##'..suffix) then ctx.open_recipe(t.recipe) end
   if writable(ctx) and imgui.Button('Unpin bagging task##'..suffix) and can_write(imgui,ctx) then B.unpin(ctx.config,id);ctx.save() end
  end
 end
 return #rows
end
return M
