-- Appearance only. Reading/rendering never creates or repairs saved settings.
-- Quest eligibility, target scope and the gold/blue meaning stay outside this module.
local M={}
local styles={'classic','glow','sparkle'}
local style_index={classic=0,glow=1,sparkle=2}
local buffers=setmetatable({},{__mode='k'})
local function finite(n)return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
local function number(n,default,minimum,maximum,integer)
 if not finite(n)then return default end
 n=math.max(minimum,math.min(maximum,n))
 return integer and math.floor(n+0.5) or n
end
function M.read(c)
 local p=type(c)=='table' and c.npc_markers
 if type(p)~='table'then return 'glow',20,85,1,true end
 return style_index[p.style] and p.style or 'glow',number(p.size,20,14,32,true),
  number(p.brightness,85,40,100,true),number(p.speed,1,0.5,2,false),p.pulse~=false
end
function M.set(c,name,value)
 if type(c)~='table'then return false end
 if name=='style'then
  if not style_index[value]then return false end
 elseif name=='size'then
  if not finite(value)then return false end;value=number(value,20,14,32,true)
 elseif name=='brightness'then
  if not finite(value)then return false end;value=number(value,85,40,100,true)
 elseif name=='speed'then
  if not finite(value)then return false end;value=number(value,1,0.5,2,false)
 elseif name=='pulse'then
  if type(value)~='boolean'then return false end
 else return false end
 local p=c.npc_markers
 if type(p)~='table'then
  -- Malformed non-nil containers are disabled in the marker renderer. Preserve
  -- that hidden state while allowing appearance settings to be repaired.
  c.npc_markers={};if p~=nil then c.npc_markers.enabled=false end;p=c.npc_markers
 end
 if p[name]==value then return false end
 p[name]=value;return true
end
function M.reset(c)
 local changed=M.set(c,'style','glow')
 changed=M.set(c,'size',20) or changed
 changed=M.set(c,'brightness',85) or changed
 changed=M.set(c,'speed',1) or changed
 changed=M.set(c,'pulse',true) or changed
 return changed
end
local function width(imgui)
 if type(imgui.SetNextItemWidth)=='function'then imgui.SetNextItemWidth(150)end
end
function M.draw(imgui,ctx)
 if not imgui.CollapsingHeader('NPC marker appearance')then return end
 local c=ctx.config;if type(c)~='table'then return end
 local b=buffers[c]
 if not b then b={style={0},size={20},brightness={85},speed={1},pulse={true}};buffers[c]=b end
 local style,size,brightness,speed,animated=M.read(c)
 b.style[1]=style_index[style];b.size[1]=size;b.brightness[1]=brightness;b.speed[1]=speed;b.pulse[1]=animated
 local changed=false
 width(imgui)
 if imgui.Combo('Style##npc_markers',b.style,'Classic\0Glow\0Sparkle\0\0')then changed=M.set(c,'style',styles[b.style[1]+1]) or changed end
 width(imgui)
 if imgui.SliderInt('Size##npc_markers',b.size,14,32)then changed=M.set(c,'size',b.size[1]) or changed end
 width(imgui)
 if imgui.SliderInt('Effect brightness##npc_markers',b.brightness,40,100)then changed=M.set(c,'brightness',b.brightness[1]) or changed end
 width(imgui)
 if imgui.SliderFloat('Speed##npc_markers',b.speed,0.5,2,'%.1fx')then changed=M.set(c,'speed',b.speed[1]) or changed end
 if imgui.Checkbox('Animation##npc_markers',b.pulse)then changed=M.set(c,'pulse',b.pulse[1]) or changed end
 imgui.TextWrapped('Gold !: possible quest. Blue !: current NPC interaction. Effect brightness changes accents only; Classic has no accents.')
 if imgui.Button('Reset appearance##npc_markers')then changed=M.reset(c) or changed end
 if changed then ctx.save()end
end
return M
