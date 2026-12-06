-- Location birds are earned only by travel_xp's confirmed rental/mount chain.
-- Read-only display functions never migrate old totals or award additional XP.
local M={by_id={}}
local int=require('mastery').integer
local empty={unique={},revision=0}
local places={
 [48]='Al Zahbi',[51]='Wajaom Woodlands',[102]='La Theine Plateau',
 [108]='Konschtat Highlands',[114]='Eastern Altepa Desert',[117]='Tahrongi Canyon',
 [124]='Yhoator Jungle',[230]="Southern San d'Oria",[234]='Bastok Mines',
 [241]='Windurst Woods',[244]='Upper Jeuno',[245]='Lower Jeuno',[246]='Port Jeuno',
 [247]='Rabao',[250]='Kazham',[252]='Norg',
}
local sizes={}
for _,r in ipairs(require('rental_data'))do M.by_id[r.npc]=r;sizes[r.zone]=(sizes[r.zone] or 0)+1 end
function M.key(zone,id)return 'rental:'..zone..':'..id end
function M.label(r)
 local place=places[r.zone]
 if not place then return nil end
 return place..' Chocobo'..(sizes[r.zone]>1 and (' | '..r.name) or '')
end
function M.source(c)
 local rank=type(c)=='table' and c.mog_rank
 local taxi=type(rank)=='table' and rank.taxi
 local birds=type(taxi)=='table' and taxi.rental_birds
 if type(rank)=='table' and type(rank.owner)=='string' and rank.owner~='' and type(birds)=='table'
  and birds.owner==rank.owner and type(birds.unique)=='table'then return birds end
 return empty
end
function M.valid(key,record)
 if type(record)~='table' or not int(record.id,1,4294967295) or not int(record.zone,1,511)
  or not int(record.at,0,4102444800) or record.kind~='rental' or record.proof~='matched_mount_v1' then return false end
 local r=M.by_id[record.id]
 return r~=nil and r.zone==record.zone and r.name==record.name and r.event==record.event
  and r.destination==record.destination and key==M.key(r.zone,r.npc)
end
function M.record(c,r,now)
 if type(r)~='table' or not int(now,0,4102444800) then return false end
 local expected=M.by_id[r.npc]
 if not expected or r.zone~=expected.zone or r.index~=expected.index or r.event~=expected.event
  or r.destination~=expected.destination or r.name~=expected.name then return false end
 local rank=require('mog_rank').ensure(c)
 if type(rank.owner)~='string' or rank.owner=='' then return false end
 local taxi=require('tele_taxi').ensure(c)
 if type(taxi.rental_birds)~='table' or taxi.rental_birds.owner~=rank.owner then
  taxi.rental_birds={owner=rank.owner,unique={},revision=0}
 end
 local birds=taxi.rental_birds
 if type(birds.unique)~='table'then birds.unique={}end
 local key=M.key(r.zone,r.npc)
 if M.valid(key,birds.unique[key]) then return false end
 birds.unique[key]={kind='rental',proof='matched_mount_v1',id=r.npc,zone=r.zone,
  name=r.name,event=r.event,destination=r.destination,at=now}
 birds.revision=(int(birds.revision,0,2147483646) and birds.revision or 0)+1
 return true
end
function M.unique_count(c)
 local count=0
 for key,r in pairs(M.source(c).unique)do if M.valid(key,r) then count=count+1 end end
 return count
end
return M
