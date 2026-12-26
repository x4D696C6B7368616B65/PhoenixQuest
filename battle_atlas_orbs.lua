-- Static BCNM / KSNM catalog, plus a projection of the character's own ledger.
-- Phoenix bad97fd68132cbece5083f75a51b892dc6915b28; scripts/battlefields
-- (zone, index, required item), Shami.lua (seal exchange), and Bahamut_2 in
-- data/zones/riverne_site_b01/mobs.yaml (Monarch battlefield enemy loot).
-- Full distinct literal chest reward items; Monarch uses Bahamut enemy loot.
-- Catalog loot never becomes a received item or a clear.
local M={}
M.commit='bad97fd68132cbece5083f75a51b892dc6915b28'
local D=require('bcnm_tracking_data')
local Loot=require('battle_atlas_orb_loot')
local orb={
 [1130]={"Moon Orb",60,"Beastmen’s Seals","bcnm"},
 [1131]={"Star Orb",40,"Beastmen’s Seals","bcnm"},
 [1175]={"Clotho Orb",30,"Kindred’s Seals","ksnm"},
 [1177]={"Comet Orb",50,"Beastmen’s Seals","bcnm"},
 [1178]={"Lachesis Orb",30,"Kindred’s Seals","ksnm"},
 [1180]={"Atropos Orb",30,"Kindred’s Seals","ksnm"},
 [1551]={"Cloudy Orb",20,"Beastmen’s Seals","bcnm"},
 [1552]={"Sky Orb",30,"Beastmen’s Seals","bcnm"},
 [1553]={"Themis Orb",99,"Kindred’s Seals","ksnm"},
 [2108]={"Monarch’s Orb",nil,nil,"ksnm"},
}
local venues={
 [29]={"Riverne - Site #B01","Riverne_Site_B01"},
 [139]={"Horlais Peak","Horlais_Peak"},
 [140]={"Ghelsba Outpost","Ghelsba_Outpost"},
 [144]={"Waughroon Shrine","Waughroon_Shrine"},
 [146]={"Balga's Dais","Balgas_Dais"},
 [163]={"Sacrificial Chamber","Sacrificial_Chamber"},
 [165]={"Throne Room","Throne_Room"},
 [168]={"Chamber of Oracles","Chamber_of_Oracles"},
 [206]={"Qu’Bia Arena","QuBia_Arena"},
}
local fight={
 ["29:1"]={0,18,60,"wyrmking_descends",{"Bahamut's Mask","Bahamut's Staff","Bahamut's Hose","Bahamut's Zaghnal"}},
 ["139:1"]={40,6,30,"tails_of_woe",{"Druids Rope","Scroll of Utsusemi: Ni","Scroll of Erase","Scroll of Phalanx"}},
 ["139:2"]={60,6,30,"dismemberment_brigade",{"Assault Earring","Sarnga","Hamelin Flute","Spectacles"}},
 ["139:4"]={50,6,30,"hostile_herbivores",{"Shinobi Ring","Sorcerers Ring","Scroll of Raise II","Scroll of Freeze"}},
 ["139:8"]={30,3,15,"carapace_combatants",{"Scroll of Utsusemi: Ni","Genin Earring","Wyvern Earring","Scroll of Erase"}},
 ["139:9"]={20,3,15,"shooting_fish",{"Mannequin Head","Mannequin Body","Scroll of Warp"}},
 ["139:10"]={30,6,30,"dropping_like_flies",{"Emperor Hairpin","Scroll of Utsusemi: Ni","Mannequin Head","Mannequin Body"}},
 ["139:11"]={0,18,30,"horns_of_war",{"Beastly Shank","Behemoth Tongue","Libation Abjuration","Damascus Ingot"}},
 ["139:12"]={40,3,15,"under_observation",{"Peacock Charm","Scroll of Utsusemi: Ni","Tilt Belt","Scroll of Erase"}},
 ["139:13"]={50,3,15,"eye_of_the_tiger",{"Sniper's Mantle","Storm Gorget","Scroll of Raise II"}},
 ["139:14"]={60,3,15,"shots_in_the_dark",{"Sapient Cape","Trainer's Wristbands","Holla Ring","Vahzl Ring"}},
 ["139:15"]={0,6,30,"double_dragonian",{"Subduer","Destroyers","Minuet Earring","Damascus Ingot"}},
 ["139:16"]={0,6,30,"todays_horoscope",{"Gondo-Shizunori","Pole Grip","Warwolf Belt","Hierarch Belt"}},
 ["139:17"]={0,6,30,"contaminated_colosseum",{"Cassie Earring","Senjuinrikio","Morbolger Vine","Oscar Scarf"}},
 ["140:2"]={20,3,15,"wings_of_fury",{"Astral Ring","Ganko","Gunromaru","Scroll of Invisible"}},
 ["140:3"]={30,3,15,"petrifying_pair",{"Leaping Boots","Scroll of Utsusemi: Ni","Scroll of Erase"}},
 ["140:4"]={30,6,30,"toadal_recall",{"Mannequin Head","Mannequin Body","Mannequin Hands","Genin Mantle"}},
 ["144:1"]={40,6,30,"worms_turn",{"Spirit Torque","Scroll of Utsusemi: Ni","Scroll of Erase","Scroll of Phalanx"}},
 ["144:2"]={60,6,30,"grimshell_shocktroopers",{"Assault Earring","Chicken Knife","Vassagos Scythe","Astral Shield"}},
 ["144:5"]={50,6,30,"3_2_1",{"Kageboshi","Odenta","Ocean Belt","Scroll of Raise II"}},
 ["144:9"]={30,3,15,"birds_of_a_feather",{"Scroll of Utsusemi: Ni","Scroll of Erase","Genin Earring","Wyvern Earring"}},
 ["144:10"]={20,3,15,"crustacean_conundrum",{"Mannequin Body","Mannequin Hands","Platoon Bow","Platoon Axe"}},
 ["144:11"]={30,6,30,"grove_guardians",{"Scroll of Utsusemi: Ni","Scroll of Erase","Mannequin Body","Wrestlers Mantle"}},
 ["144:12"]={0,18,30,"hills_are_alive",{"Blue Pondweed","Adamantoise Egg","Strider Boots","Libation Abjuration"}},
 ["144:13"]={40,3,15,"royal_jelly",{"Archers Ring","Scroll of Utsusemi: Ni","Scroll of Erase","Scroll of Phalanx"}},
 ["144:14"]={50,3,3,"final_bout",{"Sniper's Mantle","Storm Gorget","Scroll of Raise II"}},
 ["144:15"]={60,3,15,"up_in_arms",{"Kraken Club","Philomath Stole","Altep Ring","Dem Ring"}},
 ["144:16"]={0,6,30,"copycat",{"Fuma Sune-Ate","Destroyers","Pole Grip","Damascus Ingot"}},
 ["144:17"]={0,6,30,"operation_desert_swarm",{"Serket Ring","Venomous Claw","Senjuinrikio","Warwolf Belt"}},
 ["144:18"]={0,6,30,"prehistoric_pigeons",{"Titanis Earring","Damascus Ingot","Coffinmaker","Evokers Boots"}},
 ["146:1"]={40,6,30,"steamed_sprouts",{"Enhancing Earring","Scroll of Utsusemi: Ni","Scroll of Erase"}},
 ["146:2"]={60,6,30,"divine_punishers",{"Ochiudo's Kote","Fuma Kyahan","Spartan Cesti","Enhancing Mantle"}},
 ["146:4"]={50,6,30,"treasure_and_tribulations",{"Astral Ring","Medicine Ring","Shinobi Ring","Scroll of Raise II"}},
 ["146:8"]={30,3,15,"creeping_doom",{"Scroll of Utsusemi: Ni","Scroll of Erase","Genin Earring","Wyvern Earring"}},
 ["146:9"]={20,3,15,"charming_trio",{"Mannequin Head","Mannequin Hands","Scroll of Drain","Platoon Gun"}},
 ["146:10"]={30,6,30,"harem_scarem",{"Scroll of Utsusemi: Ni","Scroll of Erase","Mannequin Head","Mannequin Hands"}},
 ["146:11"]={0,18,30,"early_bird_catches_the_wyrm",{"Honey Wine","Speed Belt","Wyrm Beard","Juggernaut"}},
 ["146:12"]={40,3,15,"royal_succession",{"Kagehide","Jongleurs Dagger","Scroll of Utsusemi: Ni","Scroll of Erase"}},
 ["146:13"]={50,3,15,"rapid_raptors",{"Sniper's Mantle","Storm Gorget","Scroll of Raise II"}},
 ["146:14"]={60,3,15,"wild_wild_whiskers",{"Penitents Rope","Gleemans Belt","Mea Ring","Yhoat Ring"}},
 ["146:15"]={0,6,30,"seasons_greetings",{"Root Sabots","Subduer","Attilas Earring","Pole Grip"}},
 ["146:16"]={0,6,30,"royale_ramble",{"Trump Crown","Destroyers","Coffinmaker","Warwolf Belt"}},
 ["146:17"]={0,6,30,"moa_constrictors",{"Absorbing Shield","Dodo Skin","Evokers Boots","Damascus Ingot"}},
 ["163:1"]={60,6,30,"jungle_boogymen",{"Dark Torque","Enfeebling Torque","Elemental Torque","Evasion Torque"}},
 ["163:2"]={60,6,30,"amphibian_assault",{"Enfeebling Torque","Elemental Torque","Enhancing Torque","Smn. Torque"}},
 ["165:2"]={60,6,30,"kindred_spirits",{"Chicken Knife","Vassagos Scythe","Dominion Mace","Armbrust"}},
 ["168:1"]={60,6,30,"legion_xi_comitatensis",{"Evasion Torque","Ninjutsu Torque","Enhancing Torque","Parrying Torque"}},
 ["168:5"]={0,6,30,"cactuar_suave",{"Cactuar Ribbon","Unji","Ziskas Crossbow","Damascus Ingot"}},
 ["168:6"]={0,6,30,"eye_of_the_storm",{"Woodvilles Axe","Wyvern Perch","Bourdonasse","Damascus Ingot"}},
 ["168:7"]={0,6,30,"the_scarlet_king",{"Honebami","Capricorn Staff","King Maker","Damascus Ingot"}},
 ["206:1"]={0,6,30,"come_into_my_parlor",{"Damascus Ingot","Shinobi Earring","Sorcerers Earring","Beetle Blood"}},
 ["206:2"]={0,6,30,"e_vase_ive_action",{"Damascus Ingot","Medicine Earring","Minstrels Earring","Malboro Fiber"}},
 ["206:3"]={0,6,30,"infernal_swarm",{"Damascus Ingot","Rogues Earring","Tamers Earring","Malboro Fiber"}},
 ["206:8"]={60,6,30,"demolition_squad",{"Marine M Gloves","Wood Gauntlets","Creek M Mitts","Dune Bracers"}},
 ["206:9"]={30,3,15,"die_by_the_sword",{"Scroll of Utsusemi: Ni","Scroll of Erase","Genin Earring","Platinum Ingot"}},
 ["206:10"]={30,6,30,"let_sleeping_dogs_die",{"Scroll of Utsusemi: Ni","Scroll of Erase","Mannequin Head","Wyvern Mantle"}},
 ["206:11"]={60,6,30,"brothers_d_aurphe",{"Cross-Counters","Eurytos Bow","Dune Sandals","River Gaiters"}},
 ["206:12"]={40,3,15,"undying_promise",{"Jennet Shield","Scroll of Utsusemi: Ni","Scroll of Erase","Scroll of Phalanx"}},
 ["206:13"]={40,6,30,"factory_rejects",{"Agile Mantle","Rearguard Mantle","Scroll of Utsusemi: Ni","Scroll of Erase"}},
 ["206:14"]={50,6,30,"idol_thoughts",{"Libation Abjuration","Oblation Abjuration","Mantra Coin","Nazar Bonjuk"}},
 ["206:15"]={50,3,15,"awful_autopsy",{"Sniper's Mantle","Storm Gorget","Scroll of Raise II"}},
 ["206:16"]={60,3,15,"celery",{"Elusive Earring","Knightly Mantle","Nursemaid's Harp","Dem Ring"}},
}
local entry={[29]='Unstable Displacement',[140]='Hut Door', [139]='Burning Circle',[144]='Burning Circle',[146]='Burning Circle',[206]='Burning Circle'}
local function key(s)return type(s)=='string' and s:lower() or ''end
local function config(ctx)
 if type(ctx)~='table' then return nil end
 return ctx.config or ctx.c or ctx.character or ctx
end
local function history(ctx)
 local c=config(ctx)
 local rank=type(c)=='table' and c.mog_rank
 local ledger=type(rank)=='table' and rank.bcnm
 if type(ledger)~='table' then return {},nil end
 local by={}
 for _,r in ipairs(type(ledger.runs)=='table' and ledger.runs or {}) do
  if type(r)=='table' and key(r.name)~='' then
   local k=key(r.name);local records=by[k] or {}
   records[#records+1]=r;by[k]=records
  end
 end
 return by,type(ledger.active)=='table' and ledger.active or nil
end
local function confirmed(run)
 return type(run)=='table' and run.result=='win'
  and (run.result_source=='victory exit' or run.result_source=='verified battlefield crate')
end
M.is_confirmed_win=confirmed
function M.rows(ctx,group)
 local rows,by,active={},history(ctx)
 for _,base in ipairs(D.fights) do
  local suffix=base.zone..':'..base.index
  local t,o,v=fight[suffix],orb[base.orb],venues[base.zone]
  if t and o and v and (not group or o[4]==group) then
   local name=key(base.name);local found=by[name] or {}
   local wins,reported,losses,unknown=0,0,0,0
   local runs={}
   for _,r in ipairs(found) do
    -- Old manual records without a venue remain visible but cannot acquire verified status.
    -- A manual log can record the field zone where the player started tracking.
    runs[#runs+1]=r
    if confirmed(r) and r.zone==base.zone then wins=wins+1
    elseif r.result=='win' then reported=reported+1
    elseif r.result=='loss' then losses=losses+1
    else unknown=unknown+1 end
   end
   local monarch=base.orb==2108
   local level=monarch and 'Server level cap' or t[1]==0 and 'Uncapped' or 'Lv '..t[1]..' cap'
   local door=entry[base.zone] or 'Battlefield entrance'
   local cost_text=monarch and 'No seals; obtain the orb in Ouryu Cometh' or (o[2]..' '..o[3])
   local st=wins>0 and 'Observed clear' or 'No recorded clear'
   if wins==0 and reported>0 then st='No recorded clear (self-reported only)' end
   if type(active)=='table' and key(active.name)==name and active.zone==base.zone then st=st..' / Run in progress' end
   local drops={} for i,item in ipairs(Loot[suffix] or t[5]) do drops[i]=item end
   -- Only feature the curated names when the complete source table confirms
   -- them. Never reintroduce removed/incorrect old preview loot.
   local function itemkey(s)return s:lower():gsub('[^%w]','')end
   local names={} for _,item in ipairs(drops)do names[itemkey(item)]=item end
   local featured={} for _,item in ipairs(t[5])do
    local match=names[itemkey(item)]
    if match then featured[#featured+1]=match end
   end
   rows[#rows+1]={id=o[4]..':'..suffix,name=base.name,group=o[4],status=st,
    orb=o[1],orb_id=base.orb,orb_kind=monarch and 'monarch' or 'seal',cost=o[2],currency=o[3],cost_text=cost_text,
    level=level,cap=t[1]>0 and t[1] or nil,players=t[2],minutes=t[3],zone=base.zone,index=base.index,venue=v[1],entry=door,
    detail=v[1]..' / '..door..' | '..o[1]..' ('..cost_text..') | '..level..' | Up to '..t[2]..' players | '..t[3]..' min',
    availability=monarch and 'Storms of Fate must be complete; obtain the Monarch’s Orb from Ouryu Cometh. Readiness not checked.' or 'Orb from Shami in Port Jeuno. Entry and party readiness not checked.',
    drops=drops,featured_drops=featured,loot_complete=Loot[suffix]~=nil,loot_source=monarch and 'Bahamut enemy loot' or 'Battlefield reward table',source='scripts/battlefields/'..v[2]..'/'..t[4]..'.lua',
    wins=wins>0 and wins or nil,reported_wins=reported,losses=losses,unknown=unknown,runs=runs}
  end
 end
 return rows
end
return M
