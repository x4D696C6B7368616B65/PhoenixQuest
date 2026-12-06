-- Earned-only descriptions of canonical evidence. These are current totals, not
-- historical snapshots of the moment an unlock happened. Never call for locks.
local M={}
local units={
 cycle='tracked monster defeats',nm='unboosted bounty points',helm='successful HELM actions',
 mining='successful mining actions',logging='successful logging actions',harvesting='successful harvesting actions',excavation='successful excavation actions',
 fishing='successful fishing actions',digging='successful chocobo digs',chocobo='chocobo activity points',buyer='confirmed paid rentals',
 petting_zoo='distinct chocobos met',craft='verified whole craft-skill levels',collector='collection points',joblevels='verified job levels (sum of highest per job)',
 zoning='confirmed arrivals',zonevisitor='unique zones visited',regionvisitor='unique known regions observed',
 trail_checks='observed Trail Markings interactions',trail_unique='distinct Trail Markings observed',dynamis_entries='confirmed Dynamis entries',dynamis_zones='distinct confirmed Dynamis destinations',
 moneybags='gil received',npc_sell='NPC item units sold',merchant='successful sale/listing actions',stockbuyer='successful AH purchases',supplier='ingredient-purchase actions',bidder='denied-bid rank credits',afterhours='successful deals',
 parse='qualified podium points',charm='successful charms',ryan='successful charms',tame='successful Tame results',jug='confirmed jug companions',petfood='successful Reward uses',release='confirmed pet releases',charmed_death='confirmed charmed-pet melee defeats',
 say='server-confirmed Say messages',partychat='server-confirmed Party messages',shellchat='outgoing Linkshell messages',shout='server-confirmed Shout messages',yell='server-confirmed Yells',
 airships='observed airship boardings',teleport_helper='eligible passenger rank credits',warp_helper='eligible passenger rank credits',teleport_receiver='successful Teleports received',warp_receiver='successful Warp II results received',teleport_self='successful self Teleports',warp_self='successful self Warps',
}
local function number(n)return string.format('%.0f',n)end
local function amount(n,unit)
 if n==1 then
  unit=unit:gsub('credits','credit'):gsub('actions','action'):gsub('points','point'):gsub('levels','level'):gsub('syntheses','synthesis'):gsub('failures','failure'):gsub('messages','message'):gsub('results','result'):gsub('units','unit'):gsub('purchases','purchase'):gsub('defeats','defeat'):gsub('arrivals','arrival'):gsub('zones','zone'):gsub('regions','region'):gsub('interactions','interaction'):gsub('entries','entry'):gsub('destinations','destination'):gsub('rentals','rental'):gsub('boardings','boarding'):gsub('companions','companion'):gsub('releases','release'):gsub('charms','charm'):gsub('uses','use'):gsub('deals','deal'):gsub('digs','dig'):gsub('chocobos','chocobo'):gsub('Teleports','Teleport'):gsub('Warps','Warp')
 end
 return number(n)..' '..unit
end
function M.activity(key,index,current)
 local A=require('activity_ranks');local threshold=require('reward_eligibility').threshold(A.data[key].thresholds[index],index)
 if key=='linkshell'then
  local time=require('life_data').time
  return 'Observed equipped time for this shell: '..time(threshold),'Observed equipped time for this shell: '..time(current)
 end
 local unit=units[key] or A.data[key].goal_unit
 if require('life_data').tracks[key]then unit='rank credits' end
 if key=='synth_kitchen'then unit='observed Cooking failures'
 elseif type(key)=='string' and key:match('^synth_')then unit='successful observed syntheses' end
 -- Future tracks must name their metric here before gaining a description.
 if not unit then return nil,nil end
 return amount(threshold,unit),amount(current,unit)
end
function M.rank(index,current)
 local threshold=require('mog_rank').tiers[index].level
 return index==1 and 'First PhoenixQuest activity' or 'PhoenixQuest rank level '..number(threshold),
  'PhoenixQuest rank level '..number(current)
end
function M.taxi(index,current)
 local threshold=require('tele_taxi').tiers[index].count
 return index==1 and 'First TeleTaxi ride' or amount(threshold,'TeleTaxi rank credits'),amount(current,'TeleTaxi rank credits')
end
function M.attach(row,kind,key,index,current)
 if not row.earned then return row end
 if kind=='rank'then row.milestone,row.current=M.rank(index,current)
 elseif kind=='taxi'then row.milestone,row.current=M.taxi(index,current)
 else row.milestone,row.current=M.activity(key,index,current)end
 return row
end
function M.draw(i,row)
 if not row.earned then return end
 if row.milestone then i.TextWrapped('Earned at: '..row.milestone)end
 if row.current then i.TextWrapped('Current: '..row.current)end
end
return M
