-- Projection DIAGNOSTIC only. Never infers quest eligibility or sends game actions.
-- Official Ashita d3d8 wrappers: GetTransform(2=view,3=projection), GetViewport.
-- D3D row vectors: world position * view * projection; never object-world again.
local M={}
local function finite(n)return type(n)=='number' and n==n and math.abs(n)<1e9 end
local function integer(n,a,b)return finite(n) and n%1==0 and n>=a and n<=b end
local function near(a,b)return math.abs(a-b)<0.0001 end
local function matrix(m)
 local t={};if not m then return end
 for r=1,4 do for c=1,4 do local n=tonumber(m['_'..r..c]);if not finite(n) then return end;t[(r-1)*4+c]=n end end
 return t
end
local function mul(v,m)
 local o={};for c=1,4 do o[c]=v[1]*m[c]+v[2]*m[4+c]+v[3]*m[8+c]+v[4]*m[12+c] end;return o
end
function M.project(point,view,projection,viewport,width,height)
 local v,p=matrix(view),matrix(projection)
 if not v or not p then return nil,'Invalid camera matrix' end
 -- Camera basis must be approximately orthonormal; zero/stale UI views fail closed.
 for r=0,2 do
  local n=v[r*4+1]^2+v[r*4+2]^2+v[r*4+3]^2
  if math.abs(n-1)>0.02 then return nil,'Invalid camera basis' end
  for t=r+1,2 do
   if math.abs(v[r*4+1]*v[t*4+1]+v[r*4+2]*v[t*4+2]+v[r*4+3]*v[t*4+3])>0.02 then return nil,'Invalid camera basis' end
  end
 end
 -- Reject UI/orthographic matrices, degenerate scales and non-affine views.
 if not near(v[4],0) or not near(v[8],0) or not near(v[12],0) or not near(v[16],1)
  or not near(p[4],0) or not near(p[8],0) or not near(p[16],0) or math.abs(p[12])<0.5
  or math.abs(p[1])<0.001 or math.abs(p[6])<0.001 then return nil,'World perspective camera unavailable' end
 if not viewport or not finite(width) or not finite(height) or width<100 or height<100 then return nil,'Display size unavailable' end
 local x,y,w,h=tonumber(viewport.X),tonumber(viewport.Y),tonumber(viewport.Width),tonumber(viewport.Height)
 if not integer(x,0,16384) or not integer(y,0,16384) or not integer(w,100,16384) or not integer(h,100,16384)
  or x~=0 or y~=0 or not near(tonumber(viewport.MinZ) or -1,0) or not near(tonumber(viewport.MaxZ) or -1,1) then return nil,'Unsupported viewport' end
 -- Conservative diagnostic: do not guess backbuffer/menu/overlay scaling.
 if w~=width or h~=height then return nil,'Viewport/display scaling unsupported in this diagnostic' end
 -- Matching dimensions are still subject to the user's live font-alignment test.
 for i=1,3 do if not finite(point and point[i]) then return nil,'Invalid NPC position' end end
 local q=mul(mul({point[1],point[2],point[3],1},v),p)
 for i=1,4 do if not finite(q[i]) then return nil,'Invalid projection' end end
 if q[4]<=0.0001 or q[3]<=0 or q[3]>q[4] or math.abs(q[1])>=q[4] or math.abs(q[2])>=q[4] then return nil,'NPC outside camera' end
 local sx=(x+(q[1]/q[4]+1)*w/2)*width/w
 local sy=(y+(1-q[2]/q[4])*h/2)*height/h
 -- Leave room for the diagnostic label; never clamp an offscreen anchor inward.
 if sx<50 or sx>width-50 or sy<20 or sy>height-20 then return nil,'NPC at screen edge' end
 return {x=sx,y=sy},'Diagnostic visible; approximate anchor, no wall-occlusion test'
end
function M.ensure(c)
 if type(c.npc_markers)~='table' then c.npc_markers={} end
 if type(c.npc_markers.enabled)~='boolean' then c.npc_markers.enabled=true end
 return c.npc_markers
end
function M.new(load)
 load=load or require
 local self={active=false,message='Not started; explicit projection diagnostic',font=nil,binding=nil}
 local function hide()
  if self.font then return pcall(function()self.font.visible=false end)end
  return true
 end
 function self:stop(reason)
  self.active=false;self.binding=nil;hide()
  if self.font then
   local deleted=pcall(function()self.font:destroy()end)
   if deleted then self.font=nil else self.message='Renderer cleanup pending; retrying';return end
  end
  self.message=reason or 'Diagnostic stopped'
 end
 local function snapshot(core,settings)
  local ctx=load('fame').context(core,settings);if not ctx then return nil,'Character unavailable or zoning' end
  local mm=core:GetMemoryManager();local e=mm:GetEntity();local i=mm:GetTarget():GetTargetIndex(0)
  if not integer(i,1,2047) then return nil,'Target a nearby town NPC first' end
  local id=e:GetServerId(i)
  if not integer(id,1,4294967295) or id%4096~=i or math.floor(id/4096)%512~=ctx.zone
   or e:GetSpawnFlags(i)~=2 or e:GetType(i)~=1 then return nil,'Target is not a verified town NPC' end
  local name=e:GetName(i);if type(name)~='string' or name=='' then return nil,'NPC identity unavailable' end
  local pi=mm:GetParty():GetMemberTargetIndex(0)
  if not integer(pi,1,2047) or tostring(e:GetServerId(pi))..':'..e:GetName(pi)~=ctx.owner then return nil,'Player identity unavailable' end
  local function pos(n)return {e:GetLocalPositionX(n),e:GetLocalPositionY(n),e:GetLocalPositionZ(n)} end
  local a,b=pos(i),pos(pi);local d=0
  for n=1,3 do if not finite(a[n]) or not finite(b[n]) then return nil,'Position unavailable' end;d=d+(a[n]-b[n])^2 end
  if d>30*30 then return nil,'NPC beyond diagnostic range (30 yalms)' end
  -- Entity native coordinates are X,Z(vertical),Y in the SDK layout.
  -- Start with native component order and a small negative vertical head offset.
  return {owner=ctx.owner,zone=ctx.zone,index=i,id=id,name=name,point={a[1],a[3]-1.5,a[2]}}
 end
 function self:start(core,settings)
  self:stop()
  if self.font then return false,self.message end
  local ok,s,why=pcall(snapshot,core,settings)
  if not ok or not s then self.message=ok and why or 'Required entity API unavailable';return false,self.message end
  self.binding=s;self.active=true;self.message='Diagnostic armed; camera projection not yet verified'
  return true,self.message
 end
 function self:tick(core,settings,imgui)
  if not self.active then if self.font then self:stop()end;return end
  if not hide() then self:stop('Renderer hide failed');return end
  local ok,why=pcall(function()
   local s,reason=snapshot(core,settings);local b=self.binding
   if not s or not b or s.owner~=b.owner or s.zone~=b.zone or s.index~=b.index or s.id~=b.id or s.name~=b.name then
    self:stop(reason or 'Target or character changed; start again');return self.message
   end
   local device=load('d3d8').get_device();if device==nil then return 'D3D device unavailable' end
   local rv,v=device:GetTransform(2);local rp,p=device:GetTransform(3);local rr,r=device:GetViewport()
   if rv~=0 or rp~=0 or rr~=0 then return 'Camera read unavailable' end
   local io=(imgui or load('imgui')).GetIO();local size=io.DisplaySize
   local width,height=tonumber(size.x or size[1]),tonumber(size.y or size[2])
   local point,message=M.project(s.point,v,p,r,width,height)
   if not point then return message end
   if not self.font then self.font=load('fonts').new({visible=false,can_focus=false,locked=true,font_height=14,color=0xFFFFFFFF,text='[TEST]',background={visible=false,can_focus=false}}) end
   self.font.position_x=point.x-22;self.font.position_y=point.y-16;self.font.visible=true
   return message
  end)
  if not ok then self:stop('Diagnostic unavailable: required API or renderer failed')else self.message=why end
 end
 function self:status()return (self.active and 'NPC projection test: ' or 'NPC projection test off: ')..self.message end
 return self
end
return M
