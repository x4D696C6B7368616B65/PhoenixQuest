-- Auto-fit tooltips must establish their own positive wrap width before text.
-- Wrap positions are tooltip-local X coordinates, never parent/screen edges.
local M={}
local function component(v,key,index)
 local ok,n=pcall(function()return v[key] or v[index]end)
 return ok and type(n)=='number' and n or nil
end
local function call(i,name)
 if type(i[name])~='function'then return end
 local ok,a,b=pcall(i[name]);if ok then return a,b end
end
local function positive(n)return type(n)=='number' and n==n and n>0 and n<100000 end
local function viewport_width(i)
 local viewport=call(i,'GetMainViewport')
 if viewport then
  local ok,size=pcall(function()return viewport.WorkSize or viewport.Size end)
  local n=ok and component(size,'x',1);if positive(n)then return n end
 end
 local io=call(i,'GetIO')
 if io then
  local ok,size=pcall(function()return io.DisplaySize end)
  local n=ok and component(size,'x',1);if positive(n)then return n end
 end
end
function M.begin(i)
 -- Read viewport/font before entering the new auto-fit window. Do not use
 -- GetContentRegionAvail: it may be a narrow child or an unmeasured tooltip.
 local line=call(i,'GetTextLineHeight');line=positive(line) and line or 16
 local available=viewport_width(i)
 local content=math.min(560,math.max(360,line*24))
 if available then content=math.max(1,math.min(content,available-32))end
 i.BeginTooltip()
 local x=call(i,'GetCursorPosX')
 if type(x)~='number'then local a=call(i,'GetCursorPos');x=type(a)=='number' and a or component(a,'x',1)end
 x=type(x)=='number' and x or 0
 -- Account for actual tooltip padding, including customized wide padding.
 if available then content=math.max(1,math.min(content,available-2*math.max(0,x)-16))end
 local wrapped=type(i.PushTextWrapPos)=='function' and type(i.PopTextWrapPos)=='function'
 if wrapped then i.PushTextWrapPos(x+content)end
 return {width=content,wrapped=wrapped}
end
function M.finish(i,tip)
 if tip.wrapped then i.PopTextWrapPos()end
 i.EndTooltip()
end
return M
