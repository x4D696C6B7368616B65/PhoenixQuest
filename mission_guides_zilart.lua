local G={}
local function s(id,title,zone,text,warning) return {id=id,title=title,zone=zone,text=text,warning=warning} end
local function add(id,steps,checks) G['zilart:'..id]={steps=steps,checks=checks} end
add(0,{
s('rank','Finish your nation Shadow Lord mission','Home nation','Reach rank 6 by finishing your nation 5-2 turn-in. Defeating the boss without reporting is not enough.'),
s('norg','Enter Norg and accept the opening scene','Norg','Enter Norg at Rank 6 or above and choose to watch the opening now. If you chose Maybe later, examine Tales\' Beginning at H-9 and confirm that you want to watch. Do not keep zoning in to retry the first prompt. Finish the full scene for the Map of Norg and confirm Welcome t\'Norg is current. An arrival or postponed notice is not completion.')})
add(4,{s('door','Examine the Oaken Door','Norg','In Norg, examine the Oaken Door at L-8 and finish the mission scene. Confirm Kazham\'s Chieftainess is current. The door scene is the required handoff, not a separate conversation with Gilgamesh.')})
add(6,{s('key','Speak to Jakoh Wahcondalo','Kazham','Visit Jakoh Wahcondalo at J-9 and finish her mission scene. Check your own Key Items for Sacrificial Chamber Key and confirm The Temple of Uggalepih is current. If you already have the key, you still need this conversation. It is not one of the keys that unlocks the Kazham airship, the physical Uggalepih Key, or the Cursed Key.')})
add(8,{
s('access','Prepare temple and Den of Rancor access','Temple of Uggalepih / Den of Rancor',
  'Every player who needs mission credit should finish Jakoh Wahcondalo\'s handoff (Kazham J-9) for their own Sacrificial Chamber Key. One player needs a Paintbrush of Souls. If missing, trade an Uggalepih Key at the map 1 Granite Door (F-7), read all three Worn Books for the Old Rusty Key, then examine the Old Casket. Bring four Unlit Lanterns across the group for a single pass; with fewer, refill and reuse the lanterns while the earlier gate lights stay lit. Tonberry Maledictors in the temple or Imprecators in the Den can drop them.\n'
  ..'Temple: leave map 1 at F-5 to Yhoator Jungle, re-enter the temple at H-11, then defeat the Temple Guardian at I-10 to open its door. At I-7, have the brush holder stand close, face the empty east-wall Stone Picture Frame and examine it. Wait at least 30 seconds in the painting prompt before confirming, then take the opened door to the Den.\n'
  ..'Den: use Sneak and Invisible. With a free bag slot at the E-5 altar, trade one Unlit Lantern at a time to the regular Altar of Rancor for a Rancor Flame. The colored flames are for a different gate. Drop through the northeast F-7 hole. On the lower map, trade one flame to each of the four distinct lanterns at E-5. Lighting one returns your Unlit Lantern. Once all four are lit together, go through the gate within 30 seconds. Someone already inside can use the Switch to open it for stragglers. This is group travel; each runner does not need to light a lantern.',
  'Check when your group reaches Sacrificial Chamber. After farming lanterns, the tank should reset hate at the Tonberry Priest (Temple F-11) if unlocked.'),
s('battle','Win The Temple of Uggalepih','Sacrificial Chamber',
  'Use the Mahogany Door for The Temple of Uggalepih (up to six, 30 minutes). Defeat all three: Grav\'iton (THF), Molyb\'iton (BLM) and Tungs\'iton (SMN). Start with Grav\'iton, watch for Everyone\'s Rancor, and control the other two if you can. After the credited victory exit, stay in the Sacrificial Chamber and finish both follow-up scenes. The first continues the story; the second takes your Sacrificial Chamber Key, grants the Dark Fragment if missing and advances you to Headstone Pilgrimage.',
  'Check after both post-win scenes and the journal moves to Headstone Pilgrimage, not on the Tonberry kills, victory title, or first scene alone.')})
add(10,{
s('dark','Confirm you have the Dark Fragment','Key items','Confirm Dark Fragment in your Key Items after finishing ZM4; there is no separate Dark headstone. Do the seven other headstones in any order. Check each row only after you personally receive its fragment. Your seventh headstone fragment advances you to Through the Quicksand Caves. The final pickup can show the all-fragments message instead of the usual key item line. If a headstone has already been cleared and is still on cooldown, take your personal claim prompt; you do not need to force another fight.'),
s('water','Collect the Water Fragment','La Theine Plateau','Examine the Cermet Headstone at world x-170,z-504. Stand right next to the headstone and accept its prompt each time you activate it.'),
s('ice','Collect the Ice Fragment','Cloister of Frost','In Fei\'Yin, go downstairs at G-9 and enter the Cloister of Frost at I-5. The Cermet Headstone is beyond the crystal (world x566,z606). Stand next to it, accept the prompt and confirm Ice Fragment in Key Items. There is no fight.'),
s('earth','Collect the Earth Fragment','Western Altepa Desert','Enter Quicksand Caves from Western Altepa Desert J-9. Drop through the K-6 sand pit, exit back into Western Altepa and follow the tunnels toward H-8/H-9. At the Cermet Headstone (world x-108,z-216), stand close, accept and confirm Earth Fragment in Key Items. There is no fight.'),
s('fire','Collect the Fire Fragment','Yuhtunga Jungle','Enter Ifrit\'s Cauldron from Yhoator Jungle G-6. Follow H-8, D-12, J-8, E-7, G-7, then C-7 to exit into Yuhtunga. Wait for Flame Spouts to open or trade one Ice Cluster to the spout you need to pass. In Yuhtunga, take the tunnel under the K-7 waterfall toward the headstone at the L-6/L-7 edge (world x491,z301). Stand close and accept to fight Carthi and Tipha. After the fight, examine it again, accept and confirm the Fire Fragment in Key Items.',
  'Bring Sneak and Invisible and avoid casting near bombs in Ifrit\'s Cauldron. Optional: pack one Garnet and leave a bag slot. After taking your Fire Fragment, trade the Garnet to this same headstone for Wrath of the Opo-Opos. The trade is not needed for ZM5.'),
s('wind','Collect the Wind Fragment','Cape Teriggan','In Cape Teriggan, go through the F-7 tunnel, then take the G-5 tunnel to H-5 (world x-107,z450). Stand next to the Cermet Headstone and accept to fight Axesarion the Wanderer. Examine it again, accept and confirm Wind Fragment in Key Items.', "Optional: get one Rain Lily from Dabih Jajalioh in Ru'Lude Gardens (96 base gil, Jeuno fame affects price) and leave a bag slot. After taking your Wind Fragment, trade the flower to this same headstone for Wandering Souls. The trade is not needed for ZM5."),
s('lightning','Collect the Lightning Fragment',"Behemoth's Dominion",'Examine the Cermet Headstone at world x-74,z-87. Stand right next to it and accept to spawn Ancient Weapon and Legendary Weapon if the encounter is ready. Defeat both, then stand close and accept the claim prompt at the same headstone for your own Lightning Fragment. The kills alone do not give it.'),
s('light','Collect the Light Fragment',"The Sanctuary of Zi'Tah",'In the Sanctuary of Zi\'Tah, take the path north from J-9 toward I-7 (world x235,z280). Stand next to the Cermet Headstone and accept to fight Doomed Pilgrims. Examine it again, accept and confirm Light Fragment in Key Items. It does not have to be the last fragment.', 'Optional: taking the Light Fragment starts Soul Searching. Return to this headstone with a free bag slot after ZM7 awards the Prismatic Fragment. The Light Fragment alone is not enough for the sidequest reward.')})
add(12,{
s('caves','Reach the Chamber of Oracles','Quicksand Caves',
  'Finish Headstone Pilgrimage and bring its eight fragments. In Western Altepa Desert, take the C-11 tunnel, then enter Quicksand Caves at D-12. With Sneak, use the weight plates at I-9 and H-7, drop through the F-7 floor hole and zone into Chamber of Oracles at D-4.',
  'Each plate needs weight 3: a Galka or Loadstone holder can open it alone; other players count 2, Tarutaru 1. Check when you reach the Shimmering Circle. If you also have the Moon Reading verse assignment ready, finish the personal Altepa verse scene on this Quicksand Caves entry. That verse is separate from ZM6 and its eight fragments.'),
s('battle','Defeat the three Antica','Chamber of Oracles',
  'Use the entry Shimmering Circle and select Through the Quicksand Caves (up to six, 30 minutes). Fight Centurio V-III (PLD), Triarius V-VIII (BLM) and Princeps V-XI (RNG). Bring Echo Drops for casters. Focus the PLD first if controlling the other two, and watch the RNG\'s Eagle Eye Shot. Defeat all three, finish your personal credited victory exit and verify The Chamber of Oracles is current. Stay here for ZM7 and go straight to the eight pedestals.',
  'A prior-clear helper can join a ready runner, but this does not award another personal clear. Phoenix lists five Mog Wardrobe 3 slots for your first ZM6 completion, separate from ZM7.')})
local pedestals={}
for _,element in ipairs({'Darkness','Earth','Fire','Ice','Light','Lightning','Water','Wind'}) do
 pedestals[#pedestals+1]=s(element:lower(),'Use the Pedestal of '..element,'Chamber of Oracles',
   'After the ZM6 victory, use the device in the room where you arrive. Examine the named Pedestal of '..element..'; no trade is needed. Check this row when your fragment is placed or the pedestal says it is already set. Use all eight distinct pedestals in any order; rechecking does not count twice. Your fragments stay until the last scene finishes. If interrupted after setting all eight, recheck any pedestal for the scene rather than farming again. Finish for Prismatic Fragment, Lightweaver and the start of Return to Delkfutt’s Tower. If Soul Searching is active, the Prismatic Fragment also lets you return to the headstone to claim the earring.')
end
add(14,pedestals)
add(16,{
s('tower','Reach Stellar Fulcrum',"Delkfutt's Tower",
  'With Return to Delkfutt\'s Tower current, take the shortcut if you have the Delkfutt Key. In Lower Delkfutt\'s Tower E-8, use the Cermet Door if you already have the key item. If you have the physical key instead, trade it there to turn it into the key item. At H-8, examine the next Cermet Door and accept the trip to Upper Delkfutt\'s Tower. Without the key, take the normal stairs.\n'
  ..'In Upper Delkfutt\'s Tower, go through F-8 and up to floor 11. Use J-6 to reach floor 12, then take the F-10 portal to Stellar Fulcrum. Finish the arrival scene before using the battlefield door.',
  'Mark this after reaching Stellar Fulcrum and finishing the pre-battle scene. Aldo at the Tenshodo in Lower Jeuno (J-8) and the Lower Tower scene are optional.'),
s('battle',"Defeat Kam'lanaut",'Stellar Fulcrum',
  'At the Qe\'Iov Gate, choose Return to Delkfutt\'s Tower (up to six players, 30 minutes). Bring Echo Drops for Silencega and be ready for Slowga and Dispelga. Kam\'lanaut is immune to Silence and Sleep. Change elements when he uses an Elemental Blade; attacks of the matching element heal him. Watch for Great Wheel\'s hate reset and the heavy single-target Light Blade, which one shadow can absorb.\n'
  ..'Finish your own credited victory exit, then stay in Stellar Fulcrum and finish its separate post-win arrival scene before leaving. Confirm Ro\'Maeve is current; the next required turn is the Oaken Door in Norg, not an Aldo detour.',
  'Mark only after the post-battle scene and journal advance, not the boss death alone. Phoenix lists five Mog Wardrobe 3 slots for your first ZM8 completion at this point, not for the ZM7 pedestal scene.')})
add(18,{s('gilgamesh','Return to the Oaken Door','Norg',
  'While Ro\'Maeve is current, examine the Oaken Door at L-8 in Norg and finish Gilgamesh\'s scene. Do not travel to the ruins for this step. Aldo at the Tenshodo in Lower Jeuno (J-8) has optional dialogue.',
  'Finish the scene and check The Temple of Desolation before departing for Ro’Maeve.')})
add(20,{s('hall','Examine the sealed gate and finish its scene','Hall of the Gods',
  'Reach Ro\'Maeve via the Sanctuary of Zi\'Tah and enter the Hall of the Gods at Ro\'Maeve H-5. Use Silent Oils and Prism Powders to avoid casting near magic-aggro enemies. At the far end of the hall, examine the Cermet Grate (the sealed gate) and finish its mission scene.',
  'Mark when The Hall of the Gods becomes current. Reaching the hall or inspecting the entrance does not count. Your next stop is the Oaken Door in Norg.')})
add(22,{s('gilgamesh','Return to the Oaken Door','Norg',
  'Leave the hall and return to the Oaken Door in Norg (L-8). Finish the scene for Gilgamesh\'s Rabao lead; you do not have to do anything else at the sealed gate for this mission.',
  'Mark when The Mithra and the Crystal becomes current. Next: Maryoh Comyujah in Rabao (G-7).')})
local crystal_gate=s('gate','Approach through the Cermet Grate','Hall of the Gods',
  'With Cerulean Crystal, follow the usual approach through the sealed Cermet Grate and on toward the lower Shimmering Circle. The grate scene is part of the route; it does not complete the mission. This optional route check is separate from finishing the Circle scene.')
crystal_gate.optional=true
add(23,{
s('maryoh','Accept Maryoh Comyujah\'s request','Rabao',
  'Speak to Maryoh Comyujah at the windmill in Rabao (G-7). Agree to help in her mission scene; if you declined, speak to her again and accept before leaving for Quicksand Caves.',
  'Mark after you agree, not just after opening her dialogue.'),
s('vessel','Defeat Ancient Vessel','Quicksand Caves',
  'In Western Altepa Desert, take the C-11 tunnel and enter Quicksand Caves at D-12. Go through the weight plate door at K-8, then the G-8 plate on the next map. Drop through the pit to the pillar and find the mission ??? (world x-504,z-419).\n'
  ..'Gather the party before starting. Stand right next to the ??? and choose Yes to spawn Ancient Vessel. Be ready for Sleep and area nukes. After the kill, each credited runner should promptly stand right next to the same ??? and choose Yes again, then check their own Key Items for Scrap of Papyrus before leaving.',
  'Both plates need weight 3: a Galka or Loadstone holder counts 3, Tarutaru 1, other players 2. Get everyone through. Mark when you have the Scrap of Papyrus, not on the kill alone.'),
s('crystal','Return the papyrus to Maryoh','Rabao',
  'After confirming Scrap of Papyrus in your Key Items, return to Maryoh Comyujah (G-7) in Rabao and finish the conversation. She takes the Scrap and gives you the Cerulean Crystal; no inventory trade is needed.',
  'Mark after receiving your own Cerulean Crystal. Do not stop here: return to the Hall of the Gods for the ZM12 Circle scene and continue into Sky on the same visit.'),
crystal_gate,
s('circle','Finish the Shimmering Circle scene','Hall of the Gods',
  'Bring the Cerulean Crystal back to the Hall of the Gods via Ro\'Maeve H-5. Follow the Cermet Grate approach and examine the lower Shimmering Circle beyond the grate (world z149, not the far circle at z251). Finish the mission scene; just viewing the Cermet Grate scene will not advance the journal.',
  'When The Gate of the Gods becomes current, stay here and use this same lower Circle again to travel. The Ru’Aun Gardens arrival scene completes the next mission, not this one.')})
add(24,{s('sky',"Enter Ru'Aun Gardens and finish its arrival scene","Ru'Aun Gardens",
  'With The Gate of the Gods current and the Cerulean Crystal from ZM12, go back through Ro\'Maeve H-5 to the Hall of the Gods if you left. Follow the Cermet Grate approach to the lower Shimmering Circle (world z149). Use the same lower Circle again after finishing its ZM12 scene. Travel to Ru\'Aun Gardens and finish your personal arrival scene there.',
  'Mark when Ark Angels becomes current after your arrival scene. The grate, either Circle interaction and merely zoning in do not finish this checkpoint.')})
add(26,{
s('shrine',"Examine the unmarked target in Ru'Avitau","The Shrine of Ru'Avitau",
  'From the main H-8 entrance in Ru\'Aun Gardens, enter the Shrine and use the unmarked target near world x-40,z-151 to finish the Ark Angels briefing. For the alliance alternative, inspect the same target again and verify Divine Might is accepted in the quest log before the fight.',
  'Mark after the mission briefing. The optional Divine Might quest offer is separate and can take another interaction.'),
s('angels','Defeat all five Ark Angels',"La'Loff Amphitheater",
  'Individual-arena route: use blue portals and their Pincer Stones to move between islands, red portals to enter La\'Loff. Check the arena name: north HM/Hume (Apathy), southwest TT/Tarutaru (Cowardice), northwest MR/Mithra (Envy), northeast EV/Elvaan (Arrogance), southeast GK/Galka (Rage). Use the arena Shimmering Circle for the corresponding fight, up to six players. Finish each victory scene.\n'
  ..'Alliance alternative: up to 18 eligible players join the same Divine Might battlefield from one arena entrance. A single registrant with a fresh Ark Pentasphere starts it. For sphere crafting, see Divine Might in Quests: Parchment and Illuminink at Qu\'Hau Spring (Ro\'Maeve H-6), Full Moon, using the deployed time/weather window. The eligible victory can award all five mission shards at once.',
  'Choose individual fights or Divine Might, not both. Base spring window is 18:00–05:59 with no weather check; the conditional era module uses 00:00–02:59 and clear weather.'),
s('shards','Confirm all five shards are obtained','Key items',
  'Confirm your Apathy, Arrogance, Cowardice, Envy and Rage shards. The qualifying final victory scene advances to The Sealed Shrine. If you accepted Divine Might, return to its unmarked Shrine target to choose the separate earring after the raid; that reward is not required to advance Zilart.',
  'Mark after all five personal shards are credited, not on an individual victory or another player\'s reward.')})
local sealed_aldo=s('aldo','Speak to Aldo','Lower Jeuno',
  'Optional: speak to Aldo in the Tenshodo at Lower Jeuno J-8 for related dialogue. This is not needed for the Shrine arrival scene.')
sealed_aldo.optional=true
add(27,{
s('norg','Visit the Oaken Door','Norg',
  'With The Sealed Shrine current, examine the Oaken Door in Norg L-8 and finish its personal briefing. A conversation with Gilgamesh himself is not this trigger. If you did Divine Might, you do not need to collect its earring first.'),
sealed_aldo,
s('shrine',"Finish Lion's Shrine arrival scene","The Shrine of Ru'Avitau",
  'After the Norg briefing, return to Ru\'Aun Gardens and use the main H-8 Shrine entrance. Finish Lion\'s arrival scene; entering the zone alone is not the checkpoint.',
  'Mark after the scene and The Celestial Nexus becomes current.')})
add(28,{
s('nexus','Reach the Celestial Nexus',"The Shrine of Ru'Avitau",
  'Enter the Shrine from Ru\'Aun Gardens I-6. Use Silent Oil and Prism Powder around magic-aggro enemies. Head south past the first yellow door near J-7, then west past the next to the H-7 Monolith room; coordinate a switch operator if the yellow doors are closed.\n'
  ..'Continue south, use either corridor to the H-10 Dark Elemental room, then go north and down the stairs to the Nexus at H-9. Regroup at the battlefield entrance.',
  'Mark when your group reaches the Celestial Nexus. The approach and switches remain a manual route check.'),
s('battle','Defeat Eald\'narche','The Celestial Nexus',
  'Select The Celestial Nexus at the battlefield door (up to six, 30 minutes). Eald\'narche starts shielded. Keep healers away during the Exoplates’ three scripted Phase Shifts, around 66%, 33% and 1% HP. Wait for the Exoplates to fall and despawn before focusing the first form. Control the Orbitals as needed; they are not victory targets. Recover before finishing the first form: its defeat is only the transition. Defeat the second form to win.',
  'Finish your own credited victory exit to advance to Awakening and return to the Hall of the Gods. A return alone can also follow a loss. Phoenix lists five Mog Wardrobe 3 slots on first completion; only the announcement is delayed until after zoning.')})
add(30,{
s('norg','Enter Norg for the ending','Norg',
  'With Awakening current, zone into Norg and finish the arrival scene. You do not need the separate Gilgamesh conversation. Either the Norg arrival or the Neptune\'s Spire door scene can be done first.'),
s('jeuno','Examine the Neptune\'s Spire door','Lower Jeuno',
  'In Lower Jeuno J-8, use the specific Door: Neptune\'s Spire at roughly world x38,z-17 and finish its scene. The other doors with the same name are not this trigger. Awakening stays Current after both opening scenes.'),
s('ending','Finish the combined ending with Gilgamesh','Norg',
  'After both Awakening scenes, complete Storms of Fate if needed. Once the next Vana’diel day after that quest has begun, go to the palace in Ru’Lude Gardens for Shadows of the Departed. Do not wait for Awakening to show Completed. Follow Shadows of the Departed and Apocalypse Nigh in Quests. After Apocalypse Nigh\'s Aldo follow-up and Norg waiting gate, speak to Gilgamesh, choose an offered reward and finish the scene. Bring a free bag slot.',
  'Mark when The Last Verse is current. During an intentional epilogue replay, use the separate quest route; the reset can retain the two opening-scene flags. The Zilart journal can advance even if a full bag blocks the earring and leaves Apocalypse Nigh active. Verify the reward separately.')})
add(31,{s('epilogue','Review the combined Zilart / CoP epilogue','Jeuno','This is the ending journal entry. The related Shadows of the Departed and Apocalypse Nigh quests have separate prerequisites and waits; this checklist does not mark those quests complete.','The combined epilogue quest routes and live Phoenix availability remain to be audited.')})
G['zilart:31'].terminal=true
return G
