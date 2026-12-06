-- Target-only first slice: twelve Jeuno references, no entity scan or game actions.
-- Blue ! is an exact NPC guide interaction; gold ! is a possible starter.
-- Saved progress is not a verified server substage; starter eligibility is unknown.
local Data=require('npc_quest_marker_data')
local Guides=require('quest_guides')
local Journal=require('journal').data
local Availability=require('phoenix_availability')
local Projection=require('npc_marker_projection')
local Style=require('npc_marker_style')
local Accents=require('npc_marker_accents')
local M={}
local function finite(n)return type(n)=='number' and n==n and math.abs(n)<1e9 end
local function integer(n,a,b)return finite(n) and n%1==0 and n>=a and n<=b end
local function table_or_empty(v)return type(v)=='table' and v or {} end
local candidates={}
for key,row in pairs(Data)do
 for _,step in ipairs(row.steps)do if step.npc then
  local id=step.zone..':'..step.npc;candidates[id]=candidates[id] or {};candidates[id][key]=true
 end end
end
function M.enabled(c)
 local p=type(c)=='table' and c.npc_markers
 return p==nil or type(p)=='table' and (p.enabled==nil or p.enabled==true)
end
function M.pulse_enabled(c)
 local _,_,_,_,animated=Style.read(c)
 return animated
end
local function schema(key)
 local expected,g=Data[key],Guides[key]
 if not expected or type(g)~='table' or g.name~=expected.name or g.category~=expected.category or g.repeatable~=false
  or type(g.steps)~='table' or #g.steps~=#expected.steps then return end
 for i,s in ipairs(expected.steps)do
  local v=g.steps[i]
  if type(v)~='table' or v.id~=s.id or v.zone_id~=s.zone or v.where~=s.where then return end
 end
 return expected
end
local function flags(state,key)
 local id=tonumber(key:match('^104:(%d+)$'));if not id or type(state.seen)~='table' or type(state.active)~='table' or type(state.completed)~='table' then return end
 if not integer(state.seen and state.seen[104],1,2147483647) or not integer(state.seen and state.seen[168],1,2147483647)
  or state.saved and state.saved[104]==true then return end
 local a=state.active and state.active[104];local b=state.completed and state.completed[104]
 if type(a)~='string' or type(b)~='string' or #a~=32 or #b~=32 then return end
 local index=math.floor(id/8)+1;local mask=2^(id%8)
 return math.floor(a:byte(index)/mask)%2==1,math.floor(b:byte(index)/mask)%2==1
end
local function hidden(c,key)
 local uses=table_or_empty(table_or_empty(c.dismissals).uses)
 if uses[key]=='hide' then return true end
 local categories=table_or_empty(table_or_empty(c.quest_steps).hidden_categories)
 if categories['region:104']==true or categories['category:Jeuno']==true then return true end
 local reference=Journal[key]
 if reference and reference.activity and categories['activity:'..reference.activity]==true then return true end
 return false
end
-- Pure read path: no ensure(), migration, writes, inventory inference or automatic checkoff.
function M.resolve(c,state,ctx,name)
 if type(c)~='table' or not M.enabled(c) or type(state)~='table' or type(ctx)~='table' or not Availability.zone(ctx.zone)
  or type(ctx.owner)~='string' or ctx.owner=='' or state.owner~=ctx.owner or state.bound_config~=c
  or table_or_empty(c.mog_rank).owner~=ctx.owner then return end
 if c.quest_steps~=nil and type(c.quest_steps)~='table' then return end
 local q=table_or_empty(c.quest_steps)
 if q.progress~=nil and type(q.progress)~='table' then return end
 local keys=candidates[tostring(ctx.zone)..':'..tostring(name)];if not keys then return end
 local best
 for key in pairs(keys)do
  local g=schema(key);local active,complete=flags(state,key)
  if g and Availability.quest(key) and active~=nil and complete==false and not hidden(c,key)then
   local q=table_or_empty(c.quest_steps);local records=table_or_empty(q.progress);local record=records[key]
   if record==nil or type(record)=='table' and (record.done==nil or type(record.done)=='table') then
    local r=record or {};local done=table_or_empty(r.done)
    if r.manual_complete~=true and r.repeat_run~=true then
     local step;for _,s in ipairs(g.steps)do if done[s.id]~=true then step=s;break end end
     local marker
     if active and step and step.id~='accept' and step.zone==ctx.zone and step.npc==name then
      marker={key=key,step=step.id,state='guide',text='!',color=0xFF73C7FF,description='Current NPC guide interaction; server substage not verified',priority=2}
     elseif not active and step and step.id=='accept' and g.steps[1].zone==ctx.zone and g.steps[1].npc==name then
      local progress=false;for _,v in pairs(done)do if v==true then progress=true;break end end
      if not progress then marker={key=key,state='unknown',text='!',color=0xFFFFD700,description='Possible quest; eligibility unknown',priority=1}end
     end
     if marker then
      marker.pinned=table_or_empty(c.goals)[key]~=nil
      if not best or marker.priority>best.priority or marker.priority==best.priority and marker.pinned and not best.pinned
       or marker.priority==best.priority and marker.pinned==best.pinned and key<best.key then best=marker end
     end
    end
   end
  end
 end
 return best
end
function M.new(load)
 load=load or require
 local self={font=nil,message='Target-only markers: twelve Jeuno quests',failed=false,owner=nil,zone=nil,accents=Accents.new(load)}
 local function visible(font,value)font.visible=value end
 local function destroy(font)font:destroy()end
 local function hide()
  local core_hidden=not self.font or pcall(visible,self.font,false)
  local accents_hidden=self.accents:hide()
  return core_hidden and accents_hidden
 end
 function self:stop(reason)
  hide();self.owner=nil;self.zone=nil;self.pulse_time=nil;self.pulse_unavailable=nil
  local clean=self.accents:stop()
  if self.font then
   if pcall(destroy,self.font)then self.font=nil else clean=false end
  end
  if not clean then self.message='Marker renderer cleanup pending';return false end
  self.appearance_style=nil;self.appearance_size=nil
  self.message=reason or 'Markers hidden';return true
 end
 function self:fence(state)
  local seen=table_or_empty(state and state.seen)
  self.lifecycle=nil;self.unavailable_context=true
  self.receipt_fence={state=state,owner=state and state.owner,active=seen[104] or 0,completed=seen[168] or 0}
  self:stop('Waiting for both Jeuno journal sections after zoning')
 end
 function self:retry()if self:stop()then self.failed=false end end
 function self:begin_frame()
  if not hide()then self.failed=true;self:stop('Marker hide failed');return false end
  return true
 end
 -- One existing glyph, no effect objects or entity reads. Keep RGB meaning and
 -- at least 220/255 opacity; missing/bad/rolled-back UI clocks stay fully opaque.
 local function color(c,base,ui,speed)
  if self.pulse_unavailable or not M.pulse_enabled(c) or type(ui.GetTime)~='function' then self.pulse_time=nil;return base end
  local ok,now=pcall(ui.GetTime)
  if not ok or not finite(now) or now<0 then return base end
  if self.pulse_time and now<self.pulse_time then return base end
  self.pulse_time=now
  local alpha=math.floor(237.5+17.5*math.cos(now*2*math.pi/2.4*speed)+0.5)
  return alpha*0x1000000+base%0x1000000,now
 end
 local function set_color(font,value)font.color=value end
 local function snapshot(core,settings,ctx)
  if not ctx then return nil,'Character unavailable or zoning',true end
  local mm=core:GetMemoryManager();local e=mm:GetEntity();local i=mm:GetTarget():GetTargetIndex(0)
  if not integer(i,1,2047)then return nil,'Target a supported nearby NPC' end
  local id=e:GetServerId(i)
  if not integer(id,1,4294967295) or id%4096~=i or math.floor(id/4096)%512~=ctx.zone
   or e:GetSpawnFlags(i)~=2 or e:GetType(i)~=1 then return nil,'Target is not a verified town NPC' end
  local name=e:GetName(i);if type(name)~='string' or name==''then return nil,'NPC identity unavailable' end
  local pi=mm:GetParty():GetMemberTargetIndex(0)
  if not integer(pi,1,2047) or tostring(e:GetServerId(pi))..':'..e:GetName(pi)~=ctx.owner then return nil,'Player identity unavailable' end
  local a={e:GetLocalPositionX(i),e:GetLocalPositionY(i),e:GetLocalPositionZ(i)}
  local b={e:GetLocalPositionX(pi),e:GetLocalPositionY(pi),e:GetLocalPositionZ(pi)};local distance=0
  for n=1,3 do if not finite(a[n])or not finite(b[n])then return nil,'Position unavailable' end;distance=distance+(a[n]-b[n])^2 end
  if distance>900 then return nil,'Target beyond marker range (30 yalms)' end
  return {owner=ctx.owner,zone=ctx.zone,name=name,point={a[1],a[3]-1.5,a[2]}}
 end
 function self:tick(core,settings,c,state,diagnostic,imgui)
  if not self:begin_frame()then return end
  if diagnostic or not M.enabled(c)then self:stop(diagnostic and 'Projection test active' or 'Markers hidden');return end
  if self.failed then self:stop('Marker renderer unavailable; /pq markers show retries');return end
  local ok,message=pcall(function()
   local ctx=load('fame').context(core,settings)
   if ctx then
    local prior=self.lifecycle
    if prior and (prior.owner~=ctx.owner or prior.zone~=ctx.zone or prior.config~=c or prior.state~=state)then self:fence(state)end
    self.lifecycle={owner=ctx.owner,zone=ctx.zone,config=c,state=state}
   end
   local target,why,unavailable=snapshot(core,settings,ctx)
   if unavailable and not self.unavailable_context then self:fence(state)end
   self.unavailable_context=unavailable==true
   if not target then self:stop(why);return self.message end
      self.owner,self.zone=target.owner,target.zone
   local fence=self.receipt_fence
   if fence and fence.state==state and fence.owner==state.owner then
    local seen=table_or_empty(state.seen)
    if not integer(seen[104],1,2147483647) or not integer(seen[168],1,2147483647)
     or seen[104]<=fence.active or seen[168]<=fence.completed then return 'Waiting for both Jeuno journal sections after zoning' end
   end
   self.receipt_fence=nil
   local marker=M.resolve(c,state,target,target.name);if not marker then return 'No supported marker for this target or fresh journal unavailable' end
   local device=load('d3d8').get_device();if not device then return 'Camera unavailable' end
   local rv,v=device:GetTransform(2);local rp,p=device:GetTransform(3);local rr,r=device:GetViewport()
   if rv~=0 or rp~=0 or rr~=0 then return 'Camera read unavailable' end
   local ui=imgui or load('imgui');local size=ui.GetIO().DisplaySize
   local point,reason=Projection.project(target.point,v,p,r,tonumber(size.x or size[1]),tonumber(size.y or size[2]))
   if not point then return reason end
   local style,height,brightness,speed=Style.read(c)
   if point.y<height*2+8 then return 'Marker at screen edge' end
   if self.appearance_style~=style or self.appearance_size~=height then
    if not self:stop()then return self.message end
    self.appearance_style=style;self.appearance_size=height;self.owner,self.zone=target.owner,target.zone
   end
   -- Create the optional halo first, then the opaque core; only a style/size
   -- change rebuilds the pool. Accent failure never removes a usable core !.
   local accents_ok=self.accents:prepare(style,height)
   if self.accents.unsafe then error('Accent cleanup pending')end
   if not self.font then self.font=load('fonts').new({visible=false,can_focus=false,locked=true,font_height=height,text='',background={visible=false,can_focus=false}})end
   self.font.text=marker.text
   if not accents_ok then self.pulse_unavailable=true end
   local shade,now=color(c,marker.color,ui,speed)
   if accents_ok and not self.accents:draw(point.x,point.y,marker.color%0x1000000,brightness,speed,now)then
    self.pulse_unavailable=true;self.pulse_time=nil;shade=marker.color
   end
   if self.accents.unsafe then error('Accent cleanup pending')end
   if shade~=marker.color then
    if not pcall(set_color,self.font,shade)then self.pulse_unavailable=true;self.pulse_time=nil;self.font.color=marker.color end
   else self.font.color=marker.color end
   self.font.position_x=point.x-height*3/14;self.font.position_y=point.y-height-2;self.font.visible=true
   return marker.description..'; target only, no wall-occlusion test'..(self.pulse_unavailable and '; effect unavailable, static marker' or '')
  end)
  if not ok then self.failed=true;self:stop('Marker renderer unavailable; /pq markers show retries')else self.message=message end
 end
 function self:status()return self.message end
 return self
end
return M
