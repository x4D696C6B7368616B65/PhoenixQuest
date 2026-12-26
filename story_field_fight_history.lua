-- Exact outdoor mission targets. Combat receipt only; never updates journal steps.
-- Phoenix 197a6cf3092fa21bb08c41b8a24c1358b875bed0:
-- scripts/missions/cop/{2_3_Distant_Beliefs,7_4_Calm_Before_the_Storm,8_2_A_Fate_Decided}.lua
-- data/zones/{phomiuna_aqueducts,bibiki_bay,grand_palace_of_huxzoi}/mobs.yaml
local M={}
local P=require('packet_event')
local Party=require('battle_atlas_party')
local entries={
 [16887889]={228,27,'Minotaur'},
 [16793928]={738,4,'Dalham'},
 [16785710]={738,2,'Cryptonberry Executor'},
 [16785711]={738,2,'Cryptonberry Assassin (1)'},
 [16785712]={738,2,'Cryptonberry Assassin (2)'},
 [16785713]={738,2,'Cryptonberry Assassin (3)'},
 [16879897]={738,25,'Boggelmann'},
 [16916813]={818,34,'Ixghrah'},
 -- Garden of Antiquity: nine exact Ruaern spawns, three per crystal.
 [16912829]={800,33,'Ruaern (WAR)'},
 [16912830]={800,33,'Ruaern (WHM)'},
 [16912831]={800,33,'Ruaern (SAM)'},
 [16912832]={800,33,'Ruaern (DRK)'},
 [16912833]={800,33,'Ruaern (RDM)'},
 [16912834]={800,33,'Ruaern (RNG)'},
 [16912835]={800,33,'Ruaern (PLD)'},
 [16912836]={800,33,'Ruaern (BLM)'},
 [16912837]={800,33,'Ruaern (MNK)'},
 -- Fresh active quest section required; each receipt is one target, not all NMs.
 -- A_Bitter_Past.lua, eastern_altepa_desert/npcs/qm2 + mobs/Tsuchigumo,
 -- outlands Forge_Your_Destiny, SAM_AF1_The_Sacred_Katana, SAM_AF2_Yomi_Okuri,
 -- Bugi_Soden, The_Potential_Within; each exact YAML spawn checked.
 [16875775]={66,24,'Blackbone Frazdiz',112},
 [16875776]={66,24,'Rainbringer Yjatvot',112},
 [17244524]={143,114,'Tsuchigumo (1)',120},
 [17244525]={143,114,'Tsuchigumo (2)',120},
 [17272838]={129,121,'Guardian Treant',120},
 [17273285]={140,121,'Isonade',120},
 [17649860]={141,213,'Ubume',120},
 [17199567]={141,103,'Doman',120},
 [17199568]={141,103,'Onryo',120},
 [17490235]={146,174,'Kettenkaefer',120},
 [17649861]={147,213,'Megapod Megalops',120},
}
local active={}
local function key_for(ref)return (ref[4] and tostring(ref[4]) or 'cop')..':'..ref[1] end
for _,ref in pairs(entries)do active[key_for(ref)]=true end
local function u(s,o,n)
 local v=0
 for j=n,1,-1 do v=v*256+s:byte(o+j) end
 return v
end
local function receipt(e)
 local p=P.read(e);if not p or p.id~=0x029 or p.size~=28 then return end
 local s=p.data
 if u(s,24,2)~=6 then return end -- killing blow, not target-self death
 local id=u(s,8,4);local ref=entries[id]
 local actor=u(s,4,4)
 if not ref or u(s,22,2)~=id%4096 or actor<=0 or actor>=16777216 then return end
 return ref,id,actor
end
function M.wants(e)return (receipt(e))~=nil end
local function store(c,owner,create)
 local r=c and c.mog_rank
 if not r or type(owner)~='string' or r.owner~=owner then return end
 local h=r.story_field_fight_history
 if type(h)=='table' and h.owner==owner and type(h.runs)=='table' then return h end
 if create then h={owner=owner,runs={},serial=0};r.story_field_fight_history=h;return h end
end
function M.incoming(c,state,e,ctx,now)
 local ref,id,actor=receipt(e)
 if not ref or not ctx or ctx.zone~=ref[2] or type(ctx.owner)~='string' or not c.mog_rank or c.mog_rank.owner~=ctx.owner then return false end
 local own=tonumber(ctx.owner:match('^(%d+):'))
 if not own then return false end
 if ref[4] then
  local section=ref[4]; local bits=state and state.active and state.active[section]
  if type(bits)~='string' or #bits~=32 or not state.seen or type(state.seen[section])~='number' or state.seen[section]<1
    or math.floor(bits:byte(math.floor(ref[1]/8)+1)/2^(ref[1]%8))%2~=1 then return false end
 else
 local m=state and state.missions
 if not m or not m.current or m.current.cop~=ref[1] or not m.seen or type(m.seen[65535])~='number' or m.seen[65535]<1
   or not m.saved or m.saved.cop or not m.postponed or m.postponed.cop then return false end
 end
 local key=key_for(ref)
 now=now or os.time()
 local h=store(c,ctx.owner,false)
 for _,r in ipairs(h and h.runs or {})do
  if r.foe_id==id and now>=r.finished and now-r.finished<=15 then return false end
 end
 -- Lazy read only after exact target and this character's live mission matched.
 local run={key=key,fight_id=key,name=ref[3],foe_id=id,credited_actor=actor,owner=ctx.owner,zone=ctx.zone,
  finished=now,win_observed_at=now,result='win',source='field-defeat',result_source='credited party defeat observed',
  evidence='Exact killing-blow packet; not mission or encounter completion. Party snapshot only, not a participant list.'}
 local roster=Party.capture(run,ctx,'victory',now)
 if actor~=own then
  local allied=false
  for _,v in ipairs(roster and run.roster_victory.members or {})do if v.id==actor and v.zone==ctx.zone then allied=true;break end end
  if not allied then return false end
 end
 if run.roster_victory then run.roster_victory.receipt=false end
 h=store(c,ctx.owner,true);if not h then return false end
 h.serial=(tonumber(h.serial) or 0)+1;run.id=h.serial
 table.insert(h.runs,1,run);while #h.runs>80 do table.remove(h.runs)end
 return true
end
function M.rows(ctx,key)
 if not active[key] or not ctx then return {} end
 local c=ctx.config
 local h=store(c,ctx.owner or (c and c.mog_rank and c.mog_rank.owner),false)
 local out={}
 for _,r in ipairs(h and h.runs or {})do if r.key==key then out[#out+1]=r end end
 return out
end
return M
