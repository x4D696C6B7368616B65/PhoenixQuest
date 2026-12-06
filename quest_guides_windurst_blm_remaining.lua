-- Original routes grounded in current pinned legacy NPC handlers, not retail prose.
local rev='ed41f351f63b24e015059c5a58f1c29eb3f198ac'
local base='https://github.com/phoenixffxi/Phoenix/blob/'..rev..'/'
local function source(note,extra)
 local urls={base..'scripts/zones/Heavens_Tower/npcs/Chumimi.lua'}
 for _,p in ipairs(extra)do urls[#urls+1]=base..p end
 return {url=urls[1],revision=rev,checked='2026-10-31',confidence='Current public live-branch NPC and actor data reviewed; live server behavior not tested.',note=note,additional_urls=urls}
end
local function step(id,title,zone,zid,where,text,finish)return {id=id,title=title,zone=zone,zone_id=zid,where=where,text=text,complete_when=finish}end
return {
 ['96:66']={name='The Three Magi',category='Windurst',repeatable=false,
  prerequisites={'Black Mage main job at the AF1 requirement (default level 40).','Arrange access to Xarcabard, suitable battle help and Inventory room. One normal elemental crystal can be exchanged for the required Faded Crystal.'},
  requirements={{id=613,name='Faded Crystal',count=1,required_until='spawn'}},reward_summary='Casting Wand; 20 Windurst fame (base); supporter title matching your opening choice.',
  warnings={'For this route the spawn trade is a Faded Crystal. A Meteorite mentioned in the conversation is not the required trade to the Xarcabard ???.','The successful spawn consumes its trade; claim Glowstone into your own Inventory after the fight.','Fresh first-clear journal acceptance and quest completion can be detected. Item exchange, spawning, battle/drop and reward verification stay manual.'},
  source=source('Chumimi260 begins and stores supporter choice;269 rewards only after successful Casting Wand grant, then consumes Glowstone and completes. Xarcabard Telepoint exchanges exactly one normal crystal only after successful Faded Crystal grant. qm1 requires active quest,no held Glowstone and successful spawn before consuming. Mob table lists Glowstone drop; no Meteorite prerequisite appears in these handlers.',{'scripts/zones/Xarcabard/npcs/Telepoint.lua','scripts/zones/Xarcabard/npcs/qm1.lua','scripts/zones/Xarcabard/mobs/Chaos_Elemental.lua','data/zones/xarcabard/mobs.yaml','data/zones/xarcabard/npcs.yaml','data/zones/heavens_tower/npcs.yaml'}),
  steps={
   step('accept','Accept Chumimi’s request',"Heaven's Tower",242,'Chumimi; x 0 / y 30.749 / z 20',
    'Speak to Chumimi as Black Mage at the AF1 level requirement. Choose which scholar to support and finish the opening conversation. Your choice changes the supporter title, not this item route.', 'The Three Magi is active.'),
   step('faded','Prepare a Faded Crystal','Xarcabard',112,'Telepoint; x 150.258 / y -21.047 / z -37.256',
    'If you do not already have a Faded Crystal, leave Inventory room and trade exactly one normal elemental crystal to the Telepoint. Confirm the Faded Crystal was received. Failed delivery does not consume the normal crystal.', 'One Faded Crystal is in Inventory.'),
   step('spawn','Trade the Faded Crystal','Xarcabard',112,'Quest ???; x -335.245 / y -26.403 / z -49.190',
    'With the quest active and no Glowstone already held, prepare your party and trade only one Faded Crystal to this ??? to spawn Chaos Elemental. A successful spawn consumes the crystal. Wait if the NM is already present.', 'Chaos Elemental has spawned from your trade.'),
   step('glowstone','Defeat Chaos Elemental and claim Glowstone','Xarcabard',112,'Near the quest ???',
    'Defeat Chaos Elemental and claim its Glowstone drop. Confirm the item reaches your own Inventory before returning to Windurst.', 'Glowstone is in your Inventory.'),
   step('reward','Trade Glowstone for the wand',"Heaven's Tower",242,'Chumimi',
    'Make Inventory room, trade exactly one Glowstone to Chumimi and finish the reward scene. Verify Casting Wand. If the item grant fails, Glowstone is not consumed; free room and retry the hand-in.', 'Casting Wand has been received.'),
   step('complete','Confirm completion',"Heaven's Tower",242,'Quest journal',
    'Check that The Three Magi is completed. Zone before trying to open the next Black Mage artifact quest; its own level requirement still applies.', 'The Three Magi is completed.'),
  },
 },
 ['96:68']={name='The Root of the Problem',category='Windurst',repeatable=false,minimum_level=50,
  prerequisites={'Recollections completed; Black Mage main job at level 50 or higher, with any pending zone requirement cleared.','One square of Silk Cloth, access to Toraimarai Canal and Manafont available for the second survey point.','Arrange suitable battle help and Inventory room for the reward.'},
  requirements={{id=829,name='Silk Cloth',count=1,required_until='silk'}},reward_summary='Wizard’s Petasos; 20 Windurst fame (base); Paragon of Black Mage Excellence.',
  warnings={'Trade the Silk Cloth to Koru-Moru for the progressing handover, then return to Chumimi for the survey device.','The second survey needs Manafont active when examined. Merely visiting both ??? targets does not finish the survey.','A credited Magic Sludge defeat enables Chumimi’s reward; do not confuse this with a required key-item pickup from the battle target.','Fresh first-clear journal acceptance and quest completion can be detected. Inventory, Manafont, surveys, fight, reward and device removal still require separate manual checks.'},
  source=source('Chumimi276 begins/rootProblem1;Koru-Moru single Silk Cloth/no gil trade while accepted consumes and sets2;Chumimi279 grants surveyor. Canal qm9event42 setsQ1=2;qm10requires Manafont→47→Q2=2;qm11requires both2 and NM absent→48optionnonzero spawns. Magic Sludge death setsrootProblem3;Chumimi281 gives Petasos then completes/removes surveyor only if item grant succeeds. No numericKI lookup used.',{'scripts/zones/Windurst_Walls/npcs/Koru-Moru.lua','scripts/zones/Toraimarai_Canal/npcs/qm9.lua','scripts/zones/Toraimarai_Canal/npcs/qm10.lua','scripts/zones/Toraimarai_Canal/npcs/qm11.lua','scripts/zones/Toraimarai_Canal/mobs/Magic_Sludge.lua','data/zones/toraimarai_canal/npcs.yaml','data/zones/windurst_walls/npcs.yaml'}),
  steps={
   step('accept','Accept the canal investigation',"Heaven's Tower",242,'Chumimi; x 0 / y 30.749 / z 20',
    'After Recollections, clear any pending zone requirement and speak to Chumimi as Black Mage at level 50 or higher. Finish the opening conversation.', 'The Root of the Problem is active.'),
   step('silk','Give the cloth to Koru-Moru','Windurst Walls',239,'Koru-Moru; x -121.688 / y -5.500 / z 122.428',
    'Trade exactly one square of Silk Cloth, with no gil, to Koru-Moru. Finish the conversation and confirm the cloth was taken.', 'Koru-Moru has taken the Silk Cloth for this quest.'),
   step('surveyor','Receive the survey device',"Heaven's Tower",242,'Chumimi',
    'Return to Chumimi after the cloth handover and finish the conversation. Verify Sluice Surveyor Mk. I in Key Items before entering the canal.', 'Sluice Surveyor Mk. I is in Key Items.'),
   step('first','Survey the first ???','Toraimarai Canal',169,'First ???; x -137.289 / y 16 / z 150.691',
    'Reach the canal by your available access route. Examine this first ??? and finish the survey scene.', 'The first survey scene has finished.'),
   step('second','Use Manafont at the second ???','Toraimarai Canal',169,'Second ???; x -94.925 / y 15.999 / z -31.360',
    'With Manafont available, activate it and examine this second ??? while the effect is active. Finish the successful survey scene. The response without Manafont does not count.', 'The Manafont-assisted second survey has finished.'),
   step('battle','Defeat Magic Sludge','Toraimarai Canal',169,'Third ???; x 19.758 / y 16.999 / z 59.362',
    'After both surveys, prepare your group and examine this third ???. Choose to begin the encounter, then defeat Magic Sludge with your quest credit. If the NM is already present, wait rather than assuming you spawned it.', 'Magic Sludge defeat credit is recorded for this quest.'),
   step('reward','Receive the petasos',"Heaven's Tower",242,'Chumimi',
    'Return after the credited defeat, make Inventory room and finish Chumimi’s final conversation. Verify Wizard’s Petasos. A failed grant leaves the quest and survey device intact; free room and retry.', 'Wizard’s Petasos has been received.'),
   step('complete','Confirm quest completion',"Heaven's Tower",242,'Quest journal and Key Items',
    'Confirm The Root of the Problem is listed in your completed quests. Separately check that Sluice Surveyor Mk. I was removed; the journal does not verify cleanup or current armor ownership.', 'The Root of the Problem is completed.'),
  },
 },
}
