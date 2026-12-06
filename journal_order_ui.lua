local O=require('journal_order')
local M={}
function M.reset()M.token=nil;M.undo=nil;M.error=nil end
local function arrow(imgui,label,enabled)
 if not enabled then
  if type(imgui.BeginDisabled)=='function' and type(imgui.EndDisabled)=='function'then imgui.BeginDisabled();imgui.SmallButton(label);imgui.EndDisabled()
  else imgui.TextDisabled(label:match('^[^#]+'))end
  return false
 end
 return imgui.SmallButton(label)
end
function M.draw(imgui,ctx,getrows)
 if not imgui.CollapsingHeader('Journal order##journal_order')then return end
 local token=O.token(ctx)
 if not token then M.reset();imgui.TextWrapped('Journal order is available after this character is loaded.');return end
 if not M.token or M.token.config~=token.config or M.token.owner~=token.owner then M.reset();M.token=token end
 imgui.TextWrapped('Move sections or entries up/down. Manual entry order overrides automatic and focus priority within that section. Pins and quest progress stay unchanged.')
 imgui.TextWrapped('Hidden entries keep their order. New entries follow your saved entries. Travel and Objectives share the visible-objective limit; Crafting has its own.')
 local sections=O.sections(ctx.config);local rows=getrows()
 local function result(ok,value,reset)
  if ok then M.error=nil;M.undo=reset and value or nil else M.error=type(value)=='string' and value or 'Order did not change.'end
 end
 for i,section in ipairs(sections)do
  imgui.PushID('journal_order_'..section)
  if arrow(imgui,'Up##section',i>1)then result(O.move(ctx,token,'sections',section,-1))end
  imgui.SameLine()
  if arrow(imgui,'Down##section',i<#sections)then result(O.move(ctx,token,'sections',section,1))end
  imgui.SameLine();imgui.Text(O.labels[section])
  if section~='garden' and imgui.TreeNode('Entries##'..section)then
   local entries,seen={},{}
   for _,r in ipairs(rows)do local k=O.key(r);if O.section(r)==section and k and not seen[k]then entries[#entries+1]=r;seen[k]=true end end
   if #entries==0 then imgui.TextWrapped('No entries currently shown in this section.')end
   for n,r in ipairs(entries)do
    local key=O.key(r);imgui.PushID(key)
    if arrow(imgui,'Up##entry',n>1)then result(O.move(ctx,token,section,key,-1,getrows()))end
    imgui.SameLine()
    if arrow(imgui,'Down##entry',n<#entries)then result(O.move(ctx,token,section,key,1,getrows()))end
    imgui.SameLine();imgui.TextWrapped(r.title or key);imgui.PopID()
   end
   imgui.TreePop()
  end
  imgui.PopID()
 end
 if imgui.SmallButton('Reset journal order##journal_order_reset')then local ok,v=O.reset(ctx,token);result(ok,v,true)end
 if M.undo then
  imgui.SameLine()
  if imgui.SmallButton('Undo reset##journal_order_undo')then local ok,v=O.undo(ctx,token,M.undo);result(ok,v);if ok then M.undo=nil end end
 end
 if M.error then imgui.TextWrapped(M.error)end
end
return M
