-- Original, bounded ASCII-font accents. No textures, Unicode, particles,
-- timers, entity reads or per-frame effect objects. At most three pooled fonts.
local M={}
local function visible(font,value)font.visible=value end
local function destroy(font)font:destroy()end
local function draw(self,x,y,rgb,brightness,speed,now)
 local strength=brightness/100
 for i=1,3 do
  local font=self.fonts[i]
  local px,py,alpha
  if self.style=='glow' then
   local height=self.size+8-i*2
   local wave=now and .82+.18*math.cos(now*2*math.pi/2.4*speed+(i-1)*.45) or 1
   alpha=math.floor((20+i*18)*strength*wave+.5)
   px=x-height*3/14+(i==1 and -1 or i==2 and 1 or 0)
   py=y-(height+self.size)/2-2+(i==3 and -1 or 0)
  else
   -- Three authored resting points; animation only nudges their orbit and
   -- staggers twinkle. Static mode always uses this balanced composition.
   local angle=i==1 and -2.35 or i==2 and -.65 or 1.55
   local phase=now and now*2*math.pi/2.4*speed+(i-1)*2*math.pi/3 or nil
   if phase then angle=angle+.10*math.sin(phase)end
   local wave=phase and .45+.55*(.5+.5*math.cos(phase))^2 or .8
   alpha=math.floor((80+i*18)*strength*wave+.5)
   local height=math.max(8,math.floor(self.size*.45+.5))
   px=x+math.cos(angle)*self.size*.8-height*.25
   py=y-self.size*.6-2+math.sin(angle)*self.size*.68-height*.4
  end
  font.color=alpha*0x1000000+rgb
  font.position_x=px;font.position_y=py;font.visible=true
 end
end
function M.new(load)
 load=load or require
 local self={fonts={},style=nil,size=nil,failed=false}
 local function cleanup()
  local safe=true
  for i=1,3 do
   local font=self.fonts[i]
   if font then
    local hidden=pcall(visible,font,false)
    if pcall(destroy,font)then self.fonts[i]=nil elseif not hidden then safe=false end
   end
  end
  self.unsafe=not safe
  return safe,self.fonts[1]==nil and self.fonts[2]==nil and self.fonts[3]==nil
 end
 function self:hide()
  for i=1,3 do
   local font=self.fonts[i]
   if font and not pcall(visible,font,false)then self.failed=true;local safe=cleanup();return safe end
  end
  return true
 end
 function self:stop()
  local safe,empty=cleanup()
  if safe and empty then self.style=nil;self.size=nil;self.failed=false;return true end
  self.failed=true;return false
 end
 function self:prepare(style,size)
  if self.style~=style or self.size~=size then
   if not self:stop()then return false end
   self.style=style;self.size=size
  end
  if self.failed then return false end
  if style=='classic' then return true end
  if self.fonts[1] and self.fonts[2] and self.fonts[3]then return true end
  local ok=pcall(function()
   for i=1,3 do if not self.fonts[i]then
    local height=style=='glow' and size+8-i*2 or math.max(8,math.floor(size*.45+.5))
    self.fonts[i]=assert(load('fonts').new({visible=false,can_focus=false,locked=true,font_height=height,
     text=style=='glow' and '!' or '*',background={visible=false,can_focus=false}}),'Accent font unavailable')
   end end
  end)
  if not ok then self.failed=true;cleanup();return false end
  return true
 end
 function self:draw(x,y,rgb,brightness,speed,now)
  if self.failed then return false end
  if self.style=='classic' then return true end
  if not pcall(draw,self,x,y,rgb,brightness,speed,now)then self.failed=true;cleanup();return false end
  return true
 end
 return self
end
return M
