-- Curated starter locations. Reference data, not PhoenixXI eligibility guarantees.
local D=require('detector')
local Availability=require('phoenix_availability')
local Catalog=require('catalog')
local M={}
M.starts={
 ['104:7']={zone=245,area='Lower Jeuno',npc='Panta-Putta',grid='H-10',repeatable=false,prerequisites='Reference: Jeuno fame 4. Speak to Panta-Putta and agree to help.'},
 ['104:9']={zone=245,area='Lower Jeuno',npc='Kurou-Morou',grid='I-7',repeatable=false,prerequisites='Reference: Jeuno fame 2. Speak to Kurou-Morou and agree to help.'},
 ['104:10']={zone=245,area='Lower Jeuno',npc='Chululu',grid='I-8',repeatable=false,prerequisites='Reference: Jeuno fame 3; room for the initial cards. Speak to Chululu and agree to help.'},
 -- Explicit acceptance NPCs from shipped, source-reviewed Jeuno guides; not inferred from first steps.
 ['104:3']={zone=245,area='Lower Jeuno',npc='Derrick',grid='H-7',repeatable=false,prerequisites='Reference: Complete A Clock Most Delicate; Jeuno fame 5. Speak to Derrick and agree to help with a free Inventory slot.'},
 ['104:6']={zone=244,area='Upper Jeuno',npc='Ilumida',grid='G-8',repeatable=false,prerequisites='Reference: Jeuno fame 4. Speak to Ilumida and agree to help.'},
 ['104:24']={zone=243,area="Ru'Lude Gardens",npc='Radeivepart',grid='H-9',repeatable=false,prerequisites='Reference: Jeuno fame 4. Speak to Radeivepart and agree to help.'},
 ['104:25']={zone=246,area='Port Jeuno',npc='Imasuke',grid='E-6',repeatable=false,prerequisites='Reference: Jeuno fame 2. Speak to Imasuke and agree to help.'},
 ['96:25']={zone=241,area='Windurst Woods',npc='Nanaa Mihgo',grid='J-3',prerequisites='Repeatable necklace trade. Confirm initial dialogue and quest conflicts with the NPC; completed status does not prohibit repeat trades.'},
 ['112:18']={zone=248,area='Selbina',npc='Melyon',grid='I-9',prerequisites='Reference: no prior quest listed. Speak to Melyon; repeatable.'},
 ['104:43']={zone=246,area='Port Jeuno',npc='Zona Shodhun',grid='E-8',prerequisites='Reference: no prior quest listed. Speak to Zona Shodhun, then trade a Yellow Rock.'},
 ['96:34']={zone=239,area='Windurst Walls',npc='Yoran-Oran',grid='E-5',prerequisites='Reference: no prior quest listed. NPC dialogue and mission conflicts are not detected.'},
 ['112:29']={zone=249,area='Mhaura',npc='Fyi Chalmwoh',prerequisites='Check fame and prerequisite dialogue with the NPC. Collecting the parts alone does not verify eligibility.'},
 ['80:69']={zone=230,area="Southern San d'Oria",npc='Parvipon',grid='E-8',repeatable=true,prerequisites='Speak to Parvipon to start. Trade three Rabbit Hides after accepting. Repeat trades are supported; confirm the current NPC dialogue.'},
 ['80:5']={zone=230,area="Southern San d'Oria",npc='Hanaa Punaa',grid='D-8',repeatable=true,prerequisites='Speak to Hanaa Punaa to start. Trade three Sheepskins after accepting. Repeat trades are supported; leave space for the reward.'},
 ['80:77']={zone=230,area="Southern San d'Oria",npc='Legata',grid='K-6',repeatable=true,prerequisites='Speak to Legata to start. Trade four Flint Stones after accepting. Repeat trades are supported; confirm the current NPC dialogue.'},
 ['80:2']={zone=230,area="Southern San d'Oria",npc='Rosel',grid='K-8',repeatable=false,prerequisites='Speak to Rosel to start. Remember which prince he names; the recipient varies. No prior quest is listed in the reviewed start condition.'},
 ['80:10']={zone=230,area="Southern San d'Oria",npc='Balasiel',grid='F-7',repeatable=false,prerequisites="Start A Squire's Test with Balasiel, then obtain a Revival Tree Root. This is an early quest in the Paladin chain; it does not unlock Paladin by itself."},
 ['80:19']={zone=230,area="Southern San d'Oria",npc='Balasiel',grid='F-7',repeatable=false,prerequisites="Requires A Squire's Test completed and main-job level 10. Travel into Ordelle's Caves; the starting level is not a safe-solo recommendation."},
 ['80:29']={zone=230,area="Southern San d'Oria",npc='Balasiel',grid='F-7',repeatable=false,prerequisites="Requires A Squire's Test II completed and main-job level 30 (reference). The Davoi route has danger beyond the starting requirement; confirm your route and help."},
 ['80:78']={zone=231,area="Northern San d'Oria",npc='Secodiand',grid='F-6',repeatable=true,prerequisites='Speak to Secodiand to start Fear of the Dark, then trade two Bat Wings. Repeat trades are supported. This is separate from the Bat Hunt mission.'},
 ['80:4']={zone=231,area="Northern San d'Oria",npc='Ailbeche',grid='J-8',repeatable=false,prerequisites='Start Father and Son with Ailbeche in Northern San d\'Oria. Exoroche in Southern San d\'Oria is a later step, not the starter.'},
 ['80:81']={zone=232,area="Port San d'Oria",npc='Nogelle',repeatable=false,prerequisites='Speak to Nogelle to start. Trade three chunks of Lufet Salt after accepting. The reviewed quest is not repeatable.'},
}
for key,start in pairs(require('nearby_bastok')) do assert(M.starts[key]==nil,'duplicate nearby starter '..key);M.starts[key]=start end
local cities={
 [230]='sandoria',[231]='sandoria',[232]='sandoria',
 [234]='bastok',[235]='bastok',[236]='bastok',[237]='bastok',
 [238]='windurst',[239]='windurst',[240]='windurst',[241]='windurst',
 [243]='jeuno',[244]='jeuno',[245]='jeuno',[246]='jeuno',
}
-- Reviewed land connections only. Do not infer boat, airship or access-gated travel.
local links={}
for _,pair in ipairs({{230,100},{230,101},{231,100},{248,103},{249,118},{241,116},{246,126}}) do
 links[pair[1]]=links[pair[1]] or {};links[pair[2]]=links[pair[2]] or {}
 links[pair[1]][pair[2]]=true;links[pair[2]][pair[1]]=true
end
local function in_scope(start,zone,include_city)
 return start.zone==zone or (include_city and ((cities[zone]~=nil and cities[start.zone]==cities[zone]) or (links[zone] and links[zone][start.zone])))
end
function M.region(zone)
 local logs={sandoria=80,bastok=88,windurst=96,jeuno=104}
 if cities[zone] then return logs[cities[zone]] end
 if zone==100 or zone==101 then return 80 end
 if zone==116 then return 96 end
 if zone==126 then return 104 end
 if zone==248 or zone==249 or zone==103 or zone==118 then return 112 end
end
function M.coverage(zone,include_city)
 local here,total=0,0
 for _,start in pairs(M.starts) do
  if start.zone==zone then here=here+1 end
  if in_scope(start,zone,include_city) then total=total+1 end
 end
 return here,total
end
function M.zone(core)
 local ok,zone=pcall(function()
  local memory=core:GetMemoryManager()
  local player=memory:GetPlayer()
  if player:GetIsZoning()~=0 or player:GetMainJobLevel()<=0 then return nil end
  return memory:GetParty():GetMemberZone(0)
 end)
 if ok and type(zone)=='number' and zone>0 then return zone end
 return nil
end
local function bastok_followup(config,state,start)
 if not start.after then return true end
 if not config or not config.fame or not state.owner or config.fame.owner~=state.owner then return false end
 if D.flag(state,'completed',88,start.after)~=true then return false end
 local reading=require('fame').get(config,'bastok')
 return reading and reading.level>=start.fame
end
function M.rows(state,zone,definitions,query,hidden,include_city,config)
 local rows={};query=(query or ''):lower()
 if not zone then return rows end
 for key,start in pairs(M.starts) do
  local def=definitions[key]
  if not def and Catalog[key] then
   local port,id=key:match('^(%d+):(%d+)$')
   def={port=tonumber(port),id=tonumber(id),name=Catalog[key]}
  end
  local repeatable=start.repeatable
  if repeatable==nil and def then repeatable=def.repeatable end
  if not Availability.later_gobbiebag(key) and in_scope(start,zone,include_city) and def and not (hidden and hidden(key)) then
   local active,done=D.flag(state,'active',def.port,def.id),D.flag(state,'completed',def.port,def.id)
   if (not start.after or (active==false and done==false)) and bastok_followup(config,state,start) and (done~=true or repeatable) and (active~=true or done==true) and
      (def.name..' '..start.npc..' '..start.area):lower():find(query,1,true) then
    rows[#rows+1]={key=key,port=def.port,id=def.id,name=def.name,start=start,
      location_label=start.zone==zone and 'HERE' or ((cities[zone] and cities[zone]==cities[start.zone]) and 'CITY' or 'NEXT ZONE'),
      label=(done==true and repeatable) and 'REPEAT?' or ((active==nil or done==nil) and 'LOG?' or 'CHECK')}
   end
  end
 end
 table.sort(rows,function(a,b)
  if (a.start.zone==zone)~=(b.start.zone==zone) then return a.start.zone==zone end
  return a.name<b.name
 end)
 return rows
end
return M
