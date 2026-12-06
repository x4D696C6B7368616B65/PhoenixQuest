local Routes=require('immortal_route_choice')
local Theme=require('theme')
local Help=require('ui_help')
local GridText=require('grid_text_ui')
local M={}
local function text(imgui,color,s)imgui.PushStyleColor(0,color);imgui.TextWrapped(s);imgui.PopStyleColor()end
function M.draw(imgui,ctx,v,options)
 options=options or {};local interactive=options.interactive~=false;local suffix=options.id_suffix or ''
 local ready=Routes.ready(ctx.config) and options.owner_ready~=false
 local r=ready and Routes.selection(ctx.config) or nil
 if not options.compact then
  text(imgui,Theme.colors.accent,v.checked.deliver and 'Supply delivery checked — route plan for reference' or 'Supply delivery: choose ANY ONE staging point')
  text(imgui,Theme.colors.muted,'Optional personal plan. Change or clear it anytime; your checkpoints stay intact. Any valid delivery counts, selected or not.')
 end
 if not ready then text(imgui,Theme.colors.amber,'Waiting for your character identity before saving a route plan.')end
 for _,option in ipairs(Routes.routes)do
  if not ready then text(imgui,Theme.colors.muted,option.label)
  elseif Theme.button(imgui,ctx.config,option.label..'##immortal_plan_'..option.id..suffix,r and r.id==option.id) and interactive then
   if Routes.choose(ctx.config,option.id) then (ctx.save_navigation or ctx.save)()end
   r=Routes.selection(ctx.config)
  end
  Help.tip(imgui,option.summary)
  if not r and not options.compact then text(imgui,Theme.colors.muted,option.summary)end
 end
 if r and imgui.Button('Clear route plan##immortal_plan_clear'..suffix) and interactive then
  if Routes.choose(ctx.config,nil)then (ctx.save_navigation or ctx.save)()end;r=nil
 end
 if r and not options.compact then
  if v.checked.deliver then
   text(imgui,Theme.colors.muted,'Delivery checkpoint already checked. The route plan is for reference; continue with the shared Naja return checkpoint.')
  else
   text(imgui,Theme.colors.accent,'First visit: '..r.label)
   text(imgui,Theme.colors.text,Routes.guidance(r))
   Help.tip(imgui,'Navigation follows public route guides; local special-entry/key behavior and current enemy safety are not source-verified. Verify the entrance before committing.')
  end
 end
 if not options.compact then text(imgui,Theme.colors.muted,'After delivery: Runic Portal, then Naja in Whitegate (I-10). Portal access alone does not complete the mission.')end
end
-- Transient display state only; the personal route itself is saved by Routes.choose.
function M.reset_journal()M.journal_config=nil;M.journal_owner=nil;M.journal_open={};M.journal_details={};M.journal_route={}end
M.reset_journal()
function M.draw_journal(imgui,ctx,row,interactive)
 local owner=ctx.state and ctx.state.owner
 if M.journal_config~=ctx.config or M.journal_owner~=owner then
  M.reset_journal();M.journal_config=ctx.config;M.journal_owner=owner
 end
 if row.kind~='mission' or row.key~='toau:1' or row.helping or row.completed_hold then return end
 local status=require('missions').status(ctx.state,row.key)
 if not status.current or status.completed then M.journal_open[row.id]=nil;return end
 local v=require('mission_steps').view(ctx.config,row.key);if not v then return end
 if v.checked.deliver then
  M.journal_open[row.id]=nil;M.journal_details[row.id]=nil
  return -- The current action is Naja return; do not solicit another delivery route.
 end
 local id=tostring(row.id);local opened=M.journal_open[id]==true
 local button=imgui.SmallButton or imgui.Button
 if button((opened and '[-] ' or '[+] ')..'Choose staging point##journal_staging:'..id) and interactive then
  opened=not opened;M.journal_open[id]=opened
 end
 Help.tip(imgui,'Choose or change your optional delivery route here. This does not check off a mission step.')
 local owner_ready=type(owner)=='string' and owner~='' and ctx.state.bound_config==ctx.config
  and type(ctx.config.mog_rank)=='table' and ctx.config.mog_rank.owner==owner
 local selected=owner_ready and Routes.selection(ctx.config) or nil
 if opened then M.draw(imgui,ctx,v,{interactive=interactive==true and owner_ready,owner_ready=owner_ready,compact=true,id_suffix=':journal:'..id})end
 selected=owner_ready and Routes.selection(ctx.config) or nil
 if selected then text(imgui,Theme.colors.muted,'Planned: '..selected.label)end
 local route=selected and selected.id or false
 if M.journal_route[id]~=route then M.journal_details[id]=nil;M.journal_route[id]=route end
 if selected then
  local details=M.journal_details[id]==true
  if button((details and '[-] ' or '[+] ')..'Route details##journal_staging_details:'..id) and interactive then
   details=not details;M.journal_details[id]=details
  end
  if details then
   GridText.wrapped(imgui,Theme.colors.text,Theme.colors.accent,Routes.guidance(selected))
   GridText.wrapped(imgui,Theme.colors.muted,Theme.colors.accent,'After delivery: Runic Portal → Naja, Whitegate (I-10).')
  end
 end
end
function M.journal_row(ctx,row)
 local state=ctx.state;local c=ctx.config
 if row.kind~='mission' or row.key~='toau:1' or row.helping or row.completed_hold or row.step_id~='deliver'
  or not state or state.bound_config~=c or not c.mog_rank or state.owner~=c.mog_rank.owner then return row end
 local r=Routes.selection(c);if not r then return row end
 local out={};for k,value in pairs(row)do out[k]=value end
 out.objective='Deliver Supplies Package to '..r.npc
 out.hint=r.summary
 return out
end
return M
