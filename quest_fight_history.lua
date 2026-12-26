-- Character-bound, forward-only quest battlefield history. No journal inference.
local M={}
local P=require('packet_event')
local u=require('mastery').u
local Party=require('battle_atlas_party')
local D=require('quest_fight_history_data')
local by,msgs,keys={},{},{}
local witnessed=setmetatable({},{__mode='k'})
for z,v in pairs(D.venues)do
 by[z]={}
 for _,n in pairs(v)do msgs[n]=true end
end
for _,r in ipairs(D.fights)do
 assert(not by[r.zone][r.index],'duplicate quest battlefield index')
 by[r.zone][r.index]=r;keys[r.key]=true
end
keys['120:163']=true;keys['120:164']=true -- Divine Might and the repeat share the battlefield identity.
function M.supported(key)return keys[key]==true end
function M.zone_supported(zone)return D.venues[zone]~=nil end
local function history(c,create)
 local p=c and c.mog_rank
 if not p or type(p.owner)~='string' or not p.owner:match('^%d+:') then return end
 local h=p.quest_fight_history
 if h and h.owner==p.owner and type(h.runs)=='table'then return h end
 if create then h={owner=p.owner,runs={},serial=0};p.quest_fight_history=h;return h end
end
function M.rows(ctx,key)
 if key=='120:163' or key=='120:164' then
  -- One shared encounter ledger, owned by the mission observer.
  return require('mission_fight_history').rows(ctx,key)
 end
 local rows={}
 local h=history(ctx and ctx.config)
 if not h or ctx.owner and h.owner~=ctx.owner then return rows end
 for n=#h.runs,1,-1 do
  local r=h.runs[n]
  if r.owner==h.owner and r.key==key then rows[#rows+1]=r end
 end
 return rows
end
function M.wants(e)
 if not e or type(e.data)~='string'then return false end
 if e.id==0x02A and e.size==64 then return msgs[u(e.data,26,2)-32768]==true end
 if e.id==0x034 and e.size==52 then return u(e.data,44,2)==32001 and by[u(e.data,24,4)]~=nil and by[u(e.data,24,4)][u(e.data,28,4)]~=nil end
 if e.id==0x032 and e.size==20 then return u(e.data,12,2)==32002 end
 return false
end
local function finish(h,now,result,source)
 local a=h.active
 a.finished=now;a.result=result;a.result_source=source
 a.elapsed=a.entry_observed_at and now-a.started or nil
 h.runs[#h.runs+1]=a;h.active=nil;witnessed[h]=nil
end
local function start(h,r,ctx,now,entry)
 if #h.runs>=2000 then return end
 h.serial=(h.serial or 0)+1
 local a={id=h.serial,key=r.key,fight_id='quest:'..r.zone..':'..r.index,name=r.name,group='quest',owner=ctx.owner,zone=ctx.zone,index=r.index,started=now,result='unknown',source=entry and 'observed entry' or 'observed victory only',drops={}}
 if entry then a.entry_observed_at=now;Party.capture(a,ctx,'entry',now)end
 h.active=a;witnessed[h]=a
 return a
end
function M.tick(c,now)
 local h=history(c);local a=h and h.active
 if a and (witnessed[h]~=a or now<a.started or now-a.started>3900 or a.exit_observed_at and now-a.exit_observed_at>15) then
  finish(h,now,'unknown','No terminal victory/loss receipt');return true
 end
 return false
end
function M.zone_changed(c,now)
 local h=history(c)
 if h and h.active then finish(h,now or os.time(),'unknown','Zone changed without terminal receipt');return true end
 return false
end
local function personal(ctx,s)
 return ctx.self_id and ctx.self_index and tonumber(ctx.owner:match('^(%d+):'))==ctx.self_id and u(s,4,4)==ctx.self_id and u(s,24,2)==ctx.self_index and s:sub(29)==string.rep('\0',36)
end
function M.incoming(c,state,event,ctx,now)
 local venue=ctx and D.venues[ctx.zone]
 if not venue or not c or not c.mog_rank or ctx.owner~=c.mog_rank.owner then return false end
 local e=P.read(event)
 if not e or not M.wants(e)then return false end
 now=now or os.time()
 local s=e.data;local h=history(c);local a=h and h.active
 if a and witnessed[h]~=a then
  -- Saved active records never borrow an old entry after addon reload. Tick archives them.
  M.tick(c,now);a=nil
 end
 if a and (a.zone~=ctx.zone or now<a.started or now-a.started>3900)then return false end
 if e.id==0x02A then
  if not personal(ctx,s)then return false end
  local msg,p0,p1,p2,p3=u(s,26,2)-32768,u(s,8,4),u(s,12,4),u(s,16,4),u(s,20,4)
  if p0~=0 or p2~=0 or p3~=0 then return false end
  if msg==venue.entry then
   local r=by[ctx.zone][p1]
   if a and r and a.index==r.index and now-a.started<=2 then return false end
   local changed=false
   if a then finish(h,now,'unknown','Superseded by another entry');changed=true end
   if not r then return changed end
   h=history(c,true);return start(h,r,ctx,now,true)~=nil or changed
  end
  if a and p1==0 and (msg==venue.timeout or msg==venue.wipe)then
   finish(h,now,'loss',msg==venue.timeout and 'Time limit expired' or 'Party wipe cleanup');return true
  end
  return false
 end
 local numbered=e.id==0x034
 local o=numbered and 40 or 8
 local actor,ix=u(s,4,4),u(s,o,2)
 local own=tonumber(ctx.owner:match('^(%d+):'))
 if ix<1 or ix>4095 or (actor==own and ctx.self_index and ix~=ctx.self_index) or (actor~=own and (math.floor(actor/4096)%4096~=ctx.zone or actor%4096~=ix or actor<16777216)) then return false end
 if u(s,o+2,2)~=ctx.zone or u(s,o+8,2)~=ctx.zone or u(s,o+10,2)~=0 then return false end
 if not numbered then
  if a and not a.exit_observed_at and u(s,o+6,2)==0 then a.exit_observed_at=now;return true end
  return false
 end
 local r=by[ctx.zone][u(s,28,4)];local area=u(s,8,4)
 if not r or u(s,o+6,2)~=8 or u(s,24,4)~=ctx.zone or area<1 or area>3 or a and a.index~=r.index then return false end
 local skip,speech=u(s,32,4),u(s,36,4)
 if r.skip and skip>1 or not r.skip and skip~=0 then return false end
 if r.speech==true then
  if skip~=0 or speech~=0 and speech~=4 and speech~=5 then return false end
 elseif type(r.speech)=='number' then
  if speech~=r.speech then return false end
 elseif speech~=0 then return false end
 h=history(c,true)
 local last=h.runs[#h.runs]
 if not a and last and last.zone==ctx.zone and last.index==r.index and last.result=='win' and now>=last.finished and now-last.finished<=8 then return false end
 if not a then a=start(h,r,ctx,now,false);if not a then return false end end
 -- Record number and time from getRecord are best-record metrics, not this party's size.
 a.area=area;a.win_observed_at=now;a.exit_observed_at=now;a.observed=true
 Party.capture(a,ctx,'victory',now)
 finish(h,now,'win','victory exit')
 return true
end
return M
