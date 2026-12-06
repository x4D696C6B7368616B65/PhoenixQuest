local R=require('mog_rank');local S=require('mastery');local Clock=require('rank_clock');local u,int=S.u,S.integer
local M={track={name='Party parse',color={1,.29,.36},titles={'Unmetered','Measured Striker','Podium Finisher','Battle Pacesetter','Crimson Headliner','Eclipse Executioner','Cataclysm Overdrive'},
 thresholds={0,3,12,40,100,250,600},note='Qualified local-observation podium points: 3 / 2 / 1. One credited result per ten minutes. Pet damage is merged only when its owner is observed.'}}
local damage={[1]=true,[2]=true,[67]=true,[77]=true,[110]=true,[157]=true,[185]=true,[187]=true,[197]=true,[227]=true,[252]=true,[264]=true,[317]=true,[352]=true,[353]=true,[576]=true,[577]=true}
local extra={[161]=true,[163]=true,[229]=true};local reaction={[44]=true,[132]=true,[536]=true}
function M.reset()M.owner=nil;M.zone=nil;M.encounters={};M.seen={};M.party=nil;M.online=nil end
M.reset()
function M.ensure(c)
 local p=R.ensure(c);if type(p.parse)~='table'then p.parse={}end;local g=p.parse
 for _,k in ipairs({'points','wins','podiums','battles','damage','xp'})do if not int(g[k],0,9007199254740991)then g[k]=0 end end
 if type(g.recent)~='table'then g.recent={}end
 if type(g.enabled)~='table' or type(g.enabled[1])~='boolean'then g.enabled={true}end
 return g
end
function M.context(core,settings)
 local ctx=require('party_context').context(core,settings);if not ctx then return end
 ctx.players={};ctx.pets={};ctx.complete=true;local names={}
 local mm=core:GetMemoryManager();local party=mm:GetParty()
 for _,m in ipairs(ctx.members)do ctx.players[m.id]=m;names[#names+1]=tostring(m.id)end
 table.sort(names);ctx.signature=table.concat(names,':')
 local ok=pcall(function()
  local ent=mm:GetEntity()
  for n=0,17 do
   local active=party:GetMemberIsActive(n);local id=party:GetMemberServerId(n)
   if active==1 or active==true then
    if not ctx.players[id]then ctx.complete=false
    else local ix=party:GetMemberTargetIndex(n)
     if not int(ix,1,2047) or ent:GetServerId(ix)~=id then ctx.complete=false
     else local pi=ent:GetPetTargetIndex(ix)
      if pi~=0 then local pid=int(pi,1,2047) and ent:GetServerId(pi)
       if int(pid,1,4294967295)then ctx.pets[pid]=id else ctx.complete=false end
      end
     end
    end
   end
  end
 end)
 if not ok then ctx.complete=false end
 return ctx
end
local function ready(c,ctx,now)
 local owner=R.ensure(c).owner
 if owner~=M.owner or ctx and ctx.zone~=M.zone then M.reset();M.owner=owner;M.zone=ctx and ctx.zone end
 if not ctx or ctx.owner~=owner or not int(now,0,4102444800) or not M.ensure(c).enabled[1] or not ctx.players then M.reset();return end
 return tonumber(owner:match('^(%d+):'))
end
function M.refresh(c,ctx,now)
 if not ready(c,ctx,now)then return false end
 if M.online and (now<M.online or now-M.online>15)then M.encounters={}end;M.online=now
 for id,r in pairs(M.encounters)do
  if now-r.last>120 or now<r.last then M.encounters[id]=nil
  elseif r.signature~=ctx.signature or not ctx.complete then r.partial=true end
 end
 M.party=ctx;return false
end
local function monster(id,zone)return int(id,16777216,4294967295) and math.floor(id/4096)%4096==zone and id%4096<1024 end
local function fresh(s,now)
 local old=M.seen[s];if old and now-old<10 then return false end
 M.seen[s]=now;local count=0
 for k,t in pairs(M.seen)do if now-t>=10 then M.seen[k]=nil else count=count+1 end end
 if count>1024 then M.seen={}end
 return true
end
local function credit_damage(ctx,actor,target,value,now)
 local player=ctx.players[actor] and actor or ctx.pets[actor]
 if not player or not monster(target,ctx.zone) or ctx.players[target] or ctx.pets[target] or not int(value,1,131071)then return end
 local r=M.encounters[target]
 if not r then
  local count=0;for _ in pairs(M.encounters)do count=count+1 end;if count>=64 then return end
  r={first=now,last=now,signature=ctx.signature,partial=not ctx.complete,players={},total=0};M.encounters[target]=r
 end
 if r.signature~=ctx.signature or not ctx.complete then r.partial=true end
 local row=r.players[player];if not row then local m=ctx.players[player];if not m then return end;row={name=m.name,job=m.job,damage=0,hits=0};r.players[player]=row end
 row.damage=row.damage+value;row.hits=row.hits+1;r.total=r.total+value;r.last=now
end
local function finish(c,ctx,id,own,now)
 local r=M.encounters[id];M.encounters[id]=nil;if not r then return false end
 if r.signature~=ctx.signature or not ctx.complete then r.partial=true end
 local rows={};for pid,row in pairs(r.players)do row.id=pid;rows[#rows+1]=row end
 table.sort(rows,function(a,b)if a.damage==b.damage then return a.id<b.id end;return a.damage>b.damage end)
 local position,tied;for n,row in ipairs(rows)do if row.id==own then position=n;tied=(rows[n-1] and rows[n-1].damage==row.damage) or (rows[n+1] and rows[n+1].damage==row.damage)end end
 local duration=now-r.first;local qualified=not r.partial and #rows>=3 and duration>=20 and duration<=1800 and r.total>=1000
 local contributors=0;for _,row in ipairs(rows)do if row.damage>=r.total*.1 and row.hits>=3 then contributors=contributors+1 end end
 qualified=qualified and contributors>=3
 local g=M.ensure(c);g.battles=g.battles+1;local own_damage=position and rows[position].damage or 0;g.damage=g.damage+own_damage
 local points,xp=0,0
 if qualified and position and position<=3 and not tied and own_damage>=r.total*.1 and rows[position].hits>=3 then
  g.podiums=g.podiums+1;if position==1 then g.wins=g.wins+1 end
  if not g.last_credit or now-g.last_credit>=600 then
   points=4-position;g.points=g.points+points;g.last_credit=now
   local key=Clock.day(now);if not g.day or g.day.key<key then g.day={key=key,xp=0}end
   if g.day.key==key then xp=math.min(({25,15,10})[position],math.max(0,150-g.day.xp));g.day.xp=g.day.xp+xp end
   if xp>0 then g.xp=g.xp+xp;R.fixed_award(c,xp,'parse','Observed party podium #'..position,now,false)end
  end
 end
 table.insert(g.recent,1,{at=now,zone=ctx.zone,target=id,duration=duration,total=r.total,rows=rows,position=position,
  partial=r.partial,qualified=qualified,points=points,xp=xp,tied=tied==true})
 while #g.recent>20 do table.remove(g.recent)end
 return true
end
function M.incoming(c,e,ctx,now)
 local own=ready(c,ctx,now);if not own then return false end
 e=require('packet_event').read(e);if not e then return false end
 if e.id==0x028 then
  local a=require('observed_action').parse(e,true);if not a or not fresh(e.data,now)then return false end
  for _,target in ipairs(a.targets)do for _,r in ipairs(target.results)do
   if damage[r.message]then credit_damage(ctx,a.actor,target.id,r.value,now)
   elseif r.message==33 or r.message==536 then credit_damage(ctx,target.id,a.actor,r.value,now)end
   if r.extra and extra[r.extra.message]then credit_damage(ctx,a.actor,target.id,r.extra.value,now)end
   if r.spikes and reaction[r.spikes.message]then credit_damage(ctx,target.id,a.actor,r.spikes.value,now)end
  end end
 elseif e.id==0x029 then
  local s=S.packet(e,0x029,28);if not s or u(s,24,2)~=6 or not fresh(s,now)then return false end
  local actor,target=u(s,4,4),u(s,8,4)
  if monster(target,ctx.zone) and target%4096==u(s,22,2) and (ctx.players[actor] or ctx.pets[actor])then return finish(c,ctx,target,own,now)end
 end
 return false
end
return M
