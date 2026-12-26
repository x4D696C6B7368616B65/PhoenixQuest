-- Exact forward ENM receipts, from Phoenix Battlefield:onBattlefieldEnter/Win/Loss,
-- venue IDs.lua and registered encounter indices. No inference from KI/XP.
local M={}
local P=require('packet_event')
local u=require('mastery').u
local Party=require('battle_atlas_party')
local by={}
local venues={[6]=7610,[8]=7610,[10]=7610,[13]=7610,[17]=7629,[19]=7629,[21]=7629,[23]=7629,[31]=7651}
for _,r in ipairs(require('battle_atlas_enm_data'))do
 by[r.zone]=by[r.zone] or {}
 assert(r.index and not by[r.zone][r.index])
 by[r.zone][r.index]=r
end
local function store(c,create)
 local p=c.mog_rank
 if not p or type(p.owner)~='string' or p.owner=='' then return end
 local h=p.battle_atlas_enm_observed
 if h and h.owner==p.owner and type(h.runs)=='table' then return h end
 if create then h={owner=p.owner,runs={},serial=0};p.battle_atlas_enm_observed=h;return h end
end
function M.read(c,id)
 local h=store(c);local a={}
 for _,r in ipairs(h and h.runs or {})do if r.fight_id==id then a[#a+1]=r end end
 return a
end
function M.zone_supported(z)return venues[z]~=nil end
function M.wants(e)
 if e.id==0x02A and e.size==64 then
  local msg=u(e.data,26,2)-32768
  return msg==7610 or msg==7629 or msg==7651 or msg==7078 or msg==7119 or msg==7423 or msg==7464
 end
 if e.id==0x034 and e.size==52 then return u(e.data,44,2)==32001 end
 if e.id==0x032 and e.size==20 then return u(e.data,12,2)==32002 end
 return false
end
local function finish(h,now,result,source)
 local r=h.active
 r.finished=now;r.elapsed=r.entry_observed_at and now-r.started or nil
 r.result=result;r.result_source=source
 h.runs[#h.runs+1]=r;h.active=nil
end
local function new(h,r,ctx,now,entry)
 if #h.runs>=1000 then return end
 h.serial=(h.serial or 0)+1
 local a={id=h.serial,fight_id=r.id,name=r.name,group='enm',owner=ctx.owner,zone=ctx.zone,started=now,result='unknown',source=entry and 'observed entry' or 'observed victory only',drops={}}
 if entry then a.entry_observed_at=now;Party.capture(a,ctx,'entry',now)end
 h.active=a;return a
end
function M.tick(c,now)
 local h=store(c);local a=h and h.active
 if a and now>=a.started and (now-a.started>3900 or a.exit_observed_at and now-a.exit_observed_at>15) then finish(h,now,'unknown',a.exit_observed_at and 'unclassified exit' or 'no terminal receipt');return true end
 return false
end
function M.zone_changed(c,now)
 local h=store(c)
 if h and h.active then finish(h,now or os.time(),'unknown','zone changed without terminal receipt');return true end
 return false
end
function M.incoming(c,event,ctx,now)
 if not ctx or not venues[ctx.zone] or not c.mog_rank or ctx.owner~=c.mog_rank.owner then return false end
 local e=P.read(event);if not e or not M.wants(e) then return false end
 now=now or os.time();local s=e.data
 local h=store(c,false);local a=h and h.active
 if a and (a.zone~=ctx.zone or now<a.started or now-a.started>3900)then return false end
 if e.id==0x02A then
  if not ctx.self_id or not ctx.self_index or u(s,4,4)~=ctx.self_id or u(s,24,2)~=ctx.self_index or s:sub(29)~=string.rep('\0',36) then return false end
  local msg,p0,p1,p2,p3=u(s,26,2)-32768,u(s,8,4),u(s,12,4),u(s,16,4),u(s,20,4)
  if p0~=0 or p2~=0 or p3~=0 then return false end
  if msg==venues[ctx.zone] then
   local r=by[ctx.zone][p1]
   if a and r and a.fight_id==r.id and now-a.started<=2 then return false end
   local changed=false
   if a then finish(h,now,'unknown','superseded by another entry');changed=true end
   if not r then return changed end
   h=store(c,true);return new(h,r,ctx,now,true)~=nil or changed
  end
  if p1==0 and a and (msg==(ctx.zone==31 and 7119 or 7078) or msg==(ctx.zone==31 and 7464 or 7423))then
   finish(h,now,'loss',msg==(ctx.zone==31 and 7119 or 7078) and 'time limit expired' or 'party wipe cleanup');return true
  end
  return false
 end
 local numbered=e.id==0x034
 local o=numbered and 40 or 8
 if u(s,4,4)==0 or u(s,o+2,2)~=ctx.zone or u(s,o+8,2)~=ctx.zone or u(s,o+10,2)~=0 then return false end
 if not numbered then
  if a and not a.exit_observed_at and u(s,o+6,2)==0 then a.exit_observed_at=now;return true end
  return false
 end
 if u(s,o+6,2)~=8 or u(s,24,4)~=ctx.zone or u(s,32,4)~=0 or u(s,36,4)~=0 then return false end
 local r=by[ctx.zone][u(s,28,4)]
 local area=u(s,8,4)
 if not r or area<1 or area>3 or (a and a.fight_id~=r.id) then return false end
 h=store(c,true)
 local last=h.runs[#h.runs]
 if not a and last and last.fight_id==r.id and last.result=='win' and last.finished and now>=last.finished and now-last.finished<=8 then return false end
 if not a then a=new(h,r,ctx,now,false);if not a then return false end end
 a.area=area;a.win_observed_at=now;a.exit_observed_at=now
 Party.capture(a,ctx,'victory',now)
 finish(h,now,'win','victory exit')
 return true
end
return M
