local G={}
local function s(id,title,zone,text,warning,route) return {id=id,title=title,zone=zone,text=text,warning=warning,route=route} end
local homes={sandoria="San d'Oria",bastok='Bastok',windurst='Windurst'}
local function add(group,id,steps,checks,no_guard)
    if not no_guard then table.insert(steps,1,s('accept','Accept the mission from a gate guard',homes[group],'Select this mission from your nation mission guard. Rank and rank points must permit the assignment; earlier optional missions are not automatically completed.')) end
    G[group..':'..id]={steps=steps,checks=checks}
end
-- Windurst: first-clear routes; repeat alternatives are called out explicitly.
add('windurst',0,{
s('brief','Speak to Hakkuru-Rinkuru','Port Windurst','Visit the Orastery and receive the experiment assignment.'),
s('gate','Examine the experiment gate','Inner Horutoto Ruins','Enter from East Sarutabaruta and examine the gate in the six-gizmo chamber for the scene.','Tower entrance/grid still needs a field check; the mission gate is at world x419, z-27.'),
s('orb','Find the Cracked Mana Orb','Inner Horutoto Ruins','Examine the six Magical Gizmos until you obtain the Cracked Mana Orb. The faulty gizmo is selected per attempt.'),
s('report','Return the orb to Hakkuru-Rinkuru','Port Windurst','Speak to him to finish; merely possessing the orb does not complete the mission.')})
add('windurst',1,{
s('brief','Get six Dark Mana Orbs from Apururu','Windurst Woods','Speak to Apururu in the Manustery.'),
s('charm','Speak to Pore-Ohre','East Sarutabaruta','Receive the Southeastern Star Charm before entering the experiment ruins.'),
s('place','Place all six orbs in the Magical Gizmos','Outer Horutoto Ruins','Use each of the six gizmos in the mission chamber. Keep track of all six placements.','Exact tower approach needs a field check.'),
s('charge','Activate the central gate','Outer Horutoto Ruins','Examine the gate after placing all six orbs to run the charging experiment.'),
s('collect','Collect all six Glowing Mana Orbs','Outer Horutoto Ruins','Return to each gizmo and retrieve its charged orb.'),
s('exit','Optional: exit to East Sarutabaruta','East Sarutabaruta','Leaving through East Sarutabaruta triggers an ambush scene. Warping out skips it; either route can finish the mission.'),
s('report','Return to Apururu','Windurst Woods','Return to Apururu after collecting all six orbs, with or without the ambush scene.')})
add('windurst',2,{
s('brief','Receive both offerings from Leepe-Hoppe','Windurst Waters (south, J-9)','On the Rhinostery roof, speak to Leepe-Hoppe and finish his briefing. Check your Key Items for both Food Offering and Drink Offering.'),
s('food','Deliver Food Offering to Laa Mozi','Giddeus (H-7)','Speak to Laa Mozi and finish the handoff scene for your own Food Offering. This and the drink handoff can be done in either order.'),
s('drink','Deliver Drink Offering to Ghoo Pakya','Giddeus (G-7)','Speak to Ghoo Pakya and finish the handoff scene for your own Drink Offering. Both NPC handoffs must finish before the rooftop scene.'),
s('scene','Walk up the Rhinostery stairs for the return scene','Windurst Waters (south, J-9)','After both handoffs, walk back up the stairs to the Rhinostery roof and finish the cutscene triggered at the top. Talking directly to Leepe-Hoppe is not a substitute. If the scene does not fire, recheck both Giddeus handoffs and walk up the stairs again. The published Phoenix mission has no midnight wait here.'),
s('report','Finish with a Windurst gate guard','Windurst','After the rooftop scene, speak to Mokyokyo (Waters north, F-4), Rakoh Buuma (Woods, K-10), Zokima-Rokima (Walls, H-7), or Janshura-Rashura (Port, B-5) and finish the scene for rank 2. Leepe-Hoppe’s later dialogue does not complete the mission.')})
add('windurst',3,{
s('brief','Speak to Tosuka-Porika','Windurst Waters (north, G-8)','After taking the mission, finish Tosuka-Porika’s briefing at the Optistery.'),
s('monocle','Get the Lapis Monocle from Nanaa Mihgo','Windurst Woods (J-3)','Agree to hear Nanaa Mihgo out and verify Lapis Monocle in your Key Items. The mission assigns your character a rock when you accept.'),
s('coral','Find your Lapis Coral at a Fossil Rock','Maze of Shakhrami','Start at the H-5 rock room on map 2. Examine Fossil Rocks until your own Key Items show Lapis Coral. Only eight of the zone’s fourteen rocks are eligible in the published mission. Your partner’s assigned rock may differ. The separate F-8 Ichorous Ire rock is not a coral target.'),
s('key','Exchange the coral with Nanaa Mihgo','Windurst Woods (J-3)','Finish her scene to exchange your Lapis Coral and Monocle for the Hideout Key. Verify the new Key Item before leaving.'),
s('hideout','Examine the Mahogany Door','Inner Horutoto Ruins','Use your Hideout Key at the Mahogany Door for the scene; world x-11, z20.','The entrance route to this section still needs a map check.'),
s('hero','Visit the House of the Hero','Windurst Walls (G-3)','Examine the door and finish its scene after the hideout.'),
s('report','Report to Tosuka-Porika','Windurst Waters (north, G-8)','Return to the Optistery and finish his scene to close the mission.')})

add('windurst',4,{
s('doll','Accept the assessment and get the Doll','Windurst Waters (north, L-6)','Inside the Aurastery, accept Moreno-Toeno’s assessment. The clock starts when you accept and receive the Creature Counter Magic Doll, not when the gate guard assigns the mission.'),
s('kills','Get at least 30 credited kills','Tahrongi Canyon / Buburimu Peninsula','First attempt or retry before your first clear: Tahrongi Canyon. Registered targets include Canyon Rarab, Strolling Sapling and Killer Bee. Repeat after a clear: Buburimu Peninsula; registered targets include Mighty Rarab, Sylvestre and Bull Dhalmel. Aim for a few extra eligible kills if unsure of your count.'),
s('assessment','Start the assessment during the final Vana hour','Windurst Waters (north, L-6)','Be back at Moreno-Toeno before the window opens. From Doll acceptance, the estimated real-time assessment window is 55m12s to 57m36s on a first clear or first-clear retry, or 1h52m48s to 1h55m12s on a repeat. Early dialogue gives remaining in-game hours; talk again in the last hour. Starting late fails. If you fail, zone and take the mission again from a guard. On repeats, confirm this run’s passing scene: the old Completed entry and loss of the Doll do not prove a pass.','Published clock estimates, not a live countdown. No timer starts from a manual checkoff.')})

add('windurst',10,{
s('bauble','Speak to Kupipi, then Rhy Epocan',"Heavens Tower",'Get the Starway Stairway Bauble from Kupipi, then speak to Rhy Epocan upstairs.'),
s('brief','Speak to Hakkuru-Rinkuru','Port Windurst (E-7)','Finish Hakkuru-Rinkuru’s briefing before going to Castle Oztroja.'),
s('trap','Trigger the trapdoor scene','Castle Oztroja (I-8)','Stand between the two levers and pull one yourself. If the brass door opens, wait for it to close, then pull the other lever without stepping out. The trap lever can change with the Vana’diel day. Finish your own mission cutscene; seeing a partner fall or zoning into the castle does not count.'),
s('report','Return to Rhy Epocan','Heavens Tower','Return to Rhy Epocan and finish his report scene after your own trapdoor cutscene.')})
add('windurst',11,{
s('brief','Get your assignment from Zubaba','Heavens Tower','If neither Written in the Stars nor A New Journey is Completed, Zubaba gives you the Charm of Light. If either is already Completed, take her Rusty Dagger assignment instead, even if you skipped Written in the Stars earlier.'),
s('gate','Examine the Gate of Light','Inner Horutoto Ruins','On the Charm of Light route, bring WHM, BLM and RDM as three main jobs for the circles at the Sealed Portal, or have someone who already has a Portal Charm open it from outside. Support jobs do not count. Then examine the Gate of Light yourself and finish its scene.','Portal Charm opens the door; Charm of Light is your mission item. If Zubaba assigned daggers, skip this trip.'),
s('report','Return to Zubaba','Heavens Tower','Charm of Light route: speak to Zubaba after your Gate of Light scene. Dagger route: after her briefing, trade exactly three Rusty Daggers together, with no extra items.')})
local canal_entry='From East Sarutabaruta J-7, enter Inner Horutoto Ruins. Take the G-8 Cracked Wall, E-10 Magic Gate and D-10 Cracked Wall to the Sealed Portal at H-9. Use a Portal Charm or bring WHM, BLM and RDM for the three-mage gate. Go through the H-8 false wall and H-6 Canal door.'
add('windurst',16,{
s('charm','Get the Southwestern Star Charm','Port Windurst',
  'With Full Moon Fountain current, finish the briefing with Hakkuru-Rinkuru at the Orastery (E-7). Check for Southwestern Star Charm in Key Items before heading out.'),
s('jacks','Defeat the four Jacks at the Magical Gizmo gate','Outer Horutoto Ruins',
  'Enter the southwestern tower in West Sarutabaruta. At the Gate: Magical Gizmo (J-8; world x-291,z-659), gather the party before the first click. A ready player with the Southwestern Star Charm examines it to spawn all four Jacks immediately if they are absent: Batons, Coins, Cups and Swords. Clear all four. Each runner should use the second gate check to verify their own credit.',
  'Mark after the encounter is credited. Do not rely on the spawn, one enemy dying or another group having cleared it.'),
s('gate','Examine the gate again','Outer Horutoto Ruins',
  'After the fight, each credited runner examines the same Gate: Magical Gizmo again and finishes their own scene. This removes their Southwestern Star Charm and unlocks their Fountain scene. Another player clicking the gate does not count. A follow-up visit to Hakkuru-Rinkuru is optional; continue to Full Moon Fountain.'),
s('fountain','Enter Full Moon Fountain','Full Moon Fountain',
  canal_entry..' In Toraimarai Canal, cross the H-6 bridge, hug the right wall to the Large Stone Door at F-8, and zone into Full Moon Fountain at G-7.\n'
  ..'With a Rhinostery Certificate, the Priming Gate in Windurst Walls H-3 is an alternate Canal entrance. From that entrance follow the I-8 stairs, I-10 turn, H-10 stairs, then F-8 back toward the first map. Use the J-9 stairs and I-8 bridge to reach the same F-8 door and G-7 exit.',
  'Finish your personal Fountain arrival scene for 650 rank points. Mark after journal completion, not on entering Toraimarai Canal.')})
add('windurst',17,{
s('invitation','Visit the Vestal Chamber','Heavens Tower',
  'With Saintly Invitation current, examine the Vestal Chamber door and finish the Star Sibyl briefing. Check for Holy One\'s Invitation before travelling.'),
s('battle','Win Saintly Invitation',"Balga's Dais",
  'Enter Balga\'s Dais from Giddeus and choose Saintly Invitation at the Burning Circle (up to six eligible players, 30 minutes). The opener needs the finished briefing and the active Windurst mission at its ready stage. Defeat all four named Yagudo: Nuu Kofu (WHM), Chaa Paqa (SMN, elemental pet), Buu Xolo (SAM) and Juu Zeni (NIN). Finish your own credited victory exit and confirm that your Invitation became a Balga Champion Certificate.',
  'A prior-clear helper may join, but their help is not a new Certificate for them. Check the current in-game restriction at entry.'),
s('oath','Open the Brass Door and earn the Oath','Castle Oztroja',
  'Have someone with their own Balga Champion Certificate lot the physical Judgment Key from Yagudo Flagellant. Gather everyone at the approach side of the mission Brass Door before that same person trades the key; it is consumed and the door is set to open for only about 2.5 seconds. This is not the earlier torch door. Keep clear of the nearby true-sight Yagudo High Priest. Each runner should have one free Inventory slot before entering, then speak to Kaa Toru the Just with their Certificate.',
  "Confirm your own Holy One's Oath before leaving. The Ashura Necklace must go into your Inventory for the Oath to be granted. If the grant fails, make room and speak to Kaa Toru again while still inside."),
s('report','Return to the Vestal Chamber','Heavens Tower',
  'After getting your own Oath, examine the Vestal Chamber door again and finish the Star Sibyl scene. Verify the mission is complete and you reached rank 7. Base reward: 40,000 gil.')})
add('windurst',18,{
s('ring','Speak to Tosuka-Porika','Windurst Waters',
  'Go to Tosuka-Porika at the Optistery (north map G-8). Finish the mission briefing and check that you have the Optistery Ring.'),
s('oils','Defeat all four Hinge Oils','Toraimarai Canal',
  canal_entry..' From the Canal side, cross H-6 bridge, take H-7 downstairs and turn right. Go up at H-9, cross I-8, then down at J-9 to map 2. Follow F-8 upstairs to G-8.\n'
  ..'If using the Rhinostery Certificate from Windurst Walls H-3 instead, take I-8 downstairs, go east, then up at H-10 to the G-8 room. Get all four Hinge Oils down at the same time, then use the Marble Door up the H-8 stairs immediately and move through together. Keep your casters back from their area attacks.',
  'If an Oil respawns before you cross, clear it again. A door scene can play while the door is still locked, so confirm you got through. This room clear stays manual.'),
s('book','Finish your scene at the correct Tome of Magic','Toraimarai Canal',
  'Enter the Marble Door at world x132,z-19. Inside, use the Tome of Magic at the stack of books on the floor to the left of the entrance, by the chair with a skull. Each runner needs their own scene at this floor Tome, not any of the other four books or the Marble Door scene.'),
s('report','Return to Tosuka-Porika','Windurst Waters',
  'The other Marble Door leads out toward Heavens Tower. Return to Tosuka-Porika at the Optistery (G-8), finish his separate report for 700 rank points and the Blank Book of the Gods. Verify the book and mission completion.')})
add('windurst',19,{
s('brief','Speak to Leepe-Hoppe and Kerutoto','Windurst Waters','Finish Leepe-Hoppe’s first mission scene, then finish Kerutoto’s mission scene for the Kazham lead. If Kerutoto instead offers Waking Dreams or gives Dream Incense, recheck her for the mission; that other quest does not advance this step.'),
s('kazham','Speak to Romaa Mihgo and Vanono','Kazham','Follow the Kazham investigation.'),
s('key','Obtain your own Cursed Key','Temple of Uggalepih','Defeat Bonze Marberry. The published loot table lists two guaranteed Cursed Keys per kill and a 15-minute respawn. Lot them to mission runners and verify each recipient has their own physical key before going to the door.','Bonze is immune to Silence and both light and dark Sleep. A key in the pool or in another player’s bag is not yours.'),
s('door','Receive the Book of the Gods at the Granite Door','Temple of Uggalepih','Before trading, finish your own Romaa Mihgo mission scene in Kazham. Approach the Granite Door from the south side (world z below 332; door x340,z329) and trade exactly one Cursed Key with no extras. Finish your own mission scene and verify the Book of the Gods in Key Items before leaving.','The ordinary door can consume the key and open without replacing your Blank Book. Door opening, key loss, or another player’s scene is not mission credit.'),
s('report','Return to Leepe-Hoppe','Windurst Waters','Return only once you have your Book of the Gods. Finish Leepe-Hoppe’s final scene for rank 8 and 60,000 base gil.')})
add('windurst',20,{
s('seeker','Get the Star Seeker from Moreno-Toeno','Windurst Waters','After accepting Vain, finish Moreno-Toeno’s briefing and confirm your Star Seeker in Key Items before going to Ro’Maeve.'),
s('spring',"Examine Qu'Hau Spring","Ro'Maeve",'Examine Qu’Hau Spring yourself and finish its scene before going to Davoi. The directions cutscene on entering Ro’Maeve does not advance the mission.'),
s('sedal','Speak to Sedal-Godjal','Davoi','Finish Sedal-Godjal’s first mission scene to exchange your Star Seeker for the Magic-drained Star Seeker. Get your personal Curse Wand on the same Davoi trip, before or after this conversation, but do not leave until the trade scene is finished.'),
s('wand','Finish Sedal-Godjal’s Curse Wand trade scene','Davoi',
  'Dirtyhanded Gochakzuk drops the Curse Wand. Phoenix’s published loot table lists two guaranteed wands per kill and a five-minute respawn setting. Lot to mission runners and check your own Inventory. With your Magic-drained Star Seeker, trade exactly one Curse Wand with no extras to Sedal-Godjal, then finish the scene before leaving.',
  'A wand in your bag or holding the Magic-drained Star Seeker does not finish this step. Gochakzuk can see through stealth and links. Live respawn timing is unverified.'),
s('report','Return to Moreno-Toeno','Windurst Waters','After finishing your own wand trade scene, return to Moreno-Toeno with the Magic-drained Star Seeker. Finish his separate final report for 750 rank points.')})
add('windurst',21,{
s('apururu','Speak to Apururu','Windurst Woods','Receive the Manustery Ring and the other ministers assignment.'),
s('rings','Collect the other three available rings',"Windurst / Davoi / Fei'Yin",'Speak to Tosuka-Porika in Waters for Optistery, Sedal-Godjal in Davoi for Aurastery, and examine the Cermet Door at world x-183,z190 in Fei\'Yin for Rhinostery. Collect these three in any order after Apururu gives the Manustery Ring. Sedal’s Aurastery Ring is a new assignment, not another Curse Wand trade; the similarly named Orastery Ring is the later Queens reward.'),
s('kupipi','Return to Apururu, then speak to Kupipi','Windurst Woods / Heavens Tower','These conversations unlock the Orastery Ring battle.'),
s('queens','Defeat both Queens at the G-8 Cracked Wall','Outer Horutoto Ruins',
  'Gather your party and buff before examining the G-8 Cracked Wall (world x-423,z620). If neither Queen is up, the examine immediately spawns Queen of Coins and Queen of Swords. Defeat both and make sure your character gets mission credit.',
  'The I-6 Cracked Wall on the way in is a different object. Do not count the spawn, one Queen falling, or somebody else’s fight as your clear.'),
s('orastery_ring','Examine the G-8 wall again for the Orastery Ring','Outer Horutoto Ruins',
  'After your fight credit, examine the same G-8 Cracked Wall again. Finish your own cutscene to receive the Orastery Ring, then return to Apururu.',
  'Mark once your own ring scene finishes. A party member’s scene does not count.'),
s('glove','Visit Apururu, Shantotto, then Apururu','Windurst','Apururu in Woods sends you to Shantotto in Walls. Receive the Glove of Perpetual Twilight, then return to Apururu.'),
s('darkness','Examine the Gate of Darkness','Inner Horutoto Ruins','Use the gate at world x-228,z99 for the rescue scene.'),
s('report','Return to Apururu','Windurst Woods','Finish for rank 9. Shantotto has an optional follow-up scene.')})
local rank9_fountain_path=canal_entry..' In the Canal, cross the H-6 bridge, keep to the right wall to the Large Stone Door at F-8, and use the G-7 exit to reach Full Moon Fountain.\n'
  ..'If you already have the Rhinostery Certificate, you can instead enter via the Priming Gate (Windurst Walls H-3). Follow I-8 stairs, I-10 turn, H-10 stairs, then F-8 toward map 1; take J-9 stairs and I-8 bridge to the same F-8 door and G-7 exit.'
add('windurst',22,{
s('brief','Speak to Apururu','Windurst Woods',
  'With Doll of the Dead current, speak to Apururu at the Manustery (H-9) and finish the scene that sends you to Heavens Tower.'),
s('tower_entry','Finish the Heavens Tower entrance scene','Heavens Tower',
  'After Apururu sends you, enter Heavens Tower and finish the arrival scene. This is separate from the Vestal Chamber door.'),
s('tower','Examine the Vestal Chamber door','Heavens Tower',
  'After the entrance scene finishes, examine the object named Door:Vestal Chamber and finish that separate scene before returning to Apururu.'),
s('lead','Return to Apururu','Windurst Woods',
  'Return to Apururu at the Manustery (H-9) and finish her investigation scene before approaching a Warden. Yoran-Oran in Windurst Walls (E-5) offers optional advice; you can skip him.'),
s('humus','Trade one Clump of Goobbue Humus','The Boyahda Tree',
  'If you need a Clump of Goobbue Humus, hunt Old Goobbues in The Boyahda Tree. Trade exactly one Clump to a Mandragora Warden at E-4 on the first map and finish the scene to receive your Letter from Zonpa-Zippa.',
  'Mourioche drops the different Jug of Humus. Examining the Warden only gives a hint; check your own Letter receipt after the exchange.'),
s('letter',"Finish Apururu's letter-report scene",'Windurst Woods',
  'Return to Apururu at the Manustery (H-9) after the Warden scene. Finish her letter-report scene before going to Full Moon Fountain. Mark this for the finished scene, not just receiving or holding the letter.'),
s('fountain','Enter Full Moon Fountain','Full Moon Fountain',
  rank9_fountain_path..' Finish the arrival scene to complete Doll of the Dead. The battlefield here is for the next mission, Moon Reading.',
  'Mark after the arrival scene and journal completion, not just entering the Canal.')})
add('windurst',23,{
s('brief','Visit the Vestal Chamber','Heavens Tower',
  'With Moon Reading current, examine the Vestal Chamber door and finish the Star Sibyl briefing. Obtain the three required verses in any order after this briefing. Retain any verse you already have.'),
s('altepa','Obtain the Ancient Verse of Altepa','Chamber of Oracles',
  'Use the western Altepa tunnel to reach the D-12 Quicksand Caves entrance. With Sneak, pass the weight doors at I-9 and H-7, drop through the F-7 hole and follow the lower path to the Chamber of Oracles exit at D-4. Finish the zone-in scene and verify Ancient Verse of Altepa.',
  'Enter from Quicksand Caves for this scene; a direct warp from elsewhere is not the mission route. Each plate needs 3 weight: one Galka or Loadstone holder can open it alone, as can a Tarutaru plus another race. Without Loadstone, Tarutaru count 1 and other non-Galka races count 2. Wait about five seconds for it to open, then cross within its short window.'),
s('romaeve',"Obtain the Ancient Verse of Ro'Maeve","Ro'Maeve",
  'With the briefing finished, examine Qu\'Hau Spring at H-6 for the verse scene. Use Sneak and Invisible consumables around magic-aggro enemies. This is the mission interaction, not the Divine Might item trade. Verify Ancient Verse of Ro\'Maeve.'),
s('uggalepih','Obtain the Ancient Verse of Uggalepih','Temple of Uggalepih',
  'Bring one Uggalepih Key, obtainable from Tonberry Cutters. From the Temple entrance, follow the right route back into Yhoator and re-enter the Temple by following the left wall. Trade the key to the Granite Door at E-8. Use the mission ??? upstairs among the bookcases (world x-239,z-19), finish the scene and verify Ancient Verse of Uggalepih.',
  'Plan for Invisible and move the group through the door together. This is not the later Paintbrush entrance route.'),
s('return','Return all three verses to the Vestal Chamber','Heavens Tower',
  'Check all three verses in Key Items, then examine the Vestal Chamber door again and finish the battle briefing. A verse alone or a visit without the briefing does not unlock the Moon Reading fight.'),
s('battle','Win Moon Reading','Full Moon Fountain',
  rank9_fountain_path..' Choose Moon Reading at the entry Moon Spiral (up to six, 30 minutes). The four Ace Cardians only start phase two. Before killing the last Ace, regroup and assign someone to protect and heal Ajido-Marujido. He can engage as soon as either phase-two enemy is engaged or after about 90 seconds. If he dies, the fight is lost. Defeat both Tatzlwurm and Yali and finish your own credited victory exit. Bring Echo Drops for Silence.',
  'Each first-timer needs their own verse briefing and credited win. A prior-clear helper can join an eligible runner without earning another personal clear. The phase transition is not a win.'),
s('ending','Finish the Vestal Chamber and Walls scenes','Heavens Tower / Windurst Walls',
  'After your credited win, finish the first Vestal Chamber door scene. Free one Inventory slot for the Windurstian Flag before examining the same door a second time. That scene moves you into Windurst Walls. Finish the separate arrival scene there for rank 10 and 100,000 base gil. Verify your journal and the Flag in Inventory.',
  'Neither the Fountain win nor either tower scene closes the mission. A full bag blocks the second door scene: free a slot and try again.')})
add('sandoria',0,{
s('axe','Obtain an Orcish Axe','Ronfaure / Ghelsba','Bring one Orcish Axe. You can use one you already have; personally defeating an Orc during this mission is not required.'),
s('report','Trade the Orcish Axe to your mission guard',"San d'Oria",'Trade one axe after accepting the mission.')})
add('sandoria',1,{
s('tomb','Examine the upper Tombstone',"King Ranperre's Tomb",'View the mission scene at the upper tombstone.'),
s('scales','Obtain Orcish Mail Scales (first clear)',"King Ranperre's Tomb",'First clear: bring one Orcish Mail Scales. Repeat Bat Hunt requires one Bat Fang instead. Bat Wings do not count; you can use an item you already have.'),
s('report','Trade the scales to your mission guard',"San d'Oria",'After the tomb scene, trade one Orcish Mail Scales to your mission guard on the first clear, or one Bat Fang on a repeat.')})
add('sandoria',2,{
s('arnau','Speak to Arnau at the cathedral',"Northern San d'Oria",'First clear: speak to Arnau at the cathedral for the rescue briefing before entering the battlefield. This briefing is optional on repeats.'),
s('battle','Win Save the Children','Ghelsba Outpost','Go to the large Orc hut in Ghelsba Outpost at G-10, near the F-10 edge. Examine the Hut Door and select Save the Children. Win to receive the Orcish Hut Key.'),
s('rescue','Examine the Hut Door again','Ghelsba Outpost','After the battle, examine the same Hut Door on the large Orc hut (G-10, near F-10) to use the key and finish the rescue scene. Do this before leaving the outpost.'),
s('report','Return to your mission guard',"San d'Oria",'Report for rank 2. Arnau has an optional follow-up scene.')})
add('sandoria',3,{
s('brief','Speak to Galaihaurat','La Theine Plateau','Join the rescue drill near the Ordelle\'s Caves ravine. Equesobillot, Deaufrain, Vicorpasse, Laurisse and Narvecaint provide the drill dialogue.'),
s('ruillont','Find Ruillont',"Ordelle's Caves",'Speak to Ruillont near the ravine entrance. He chooses one of the soldiers holding his sword.'),
s('sword','Find the soldier holding the Bronze Sword','La Theine Plateau','Check Galaihaurat, Equesobillot and Deaufrain. One gives the Bronze Sword; keep a free Inventory slot.'),
s('deliver','Trade the Bronze Sword to Ruillont',"Ordelle's Caves",'Trade the sword after receiving it from the selected soldier.'),
s('certificate','Receive the certificate from Vicorpasse','La Theine Plateau','Speak to Vicorpasse after helping Ruillont.'),
s('report','Return to your mission guard',"San d'Oria",'Report with the Rescue Training Certificate.')})
add('sandoria',4,{
s('scout',"Optional: hear Zantaviat's initial briefing",'Davoi','Collecting the Lost Document at the mission ! first lets you skip this initial briefing. You must still return to Zantaviat with it.'),
s('document','Recover the Lost Document','Davoi','Examine the mission ! target and return the document to Zantaviat for the Temple Knights\' Davoi Report.','The correct ! target location still needs a map check.'),
s('report','Deliver the Davoi Report',"San d'Oria","First clear: examine the Papal Chambers in Northern San d'Oria with the report. Repeat runs finish with your mission guard.")})
add('sandoria',10,{
s('prince',"Visit the Prince Royal's room","Chateau d'Oraguille",'First clear: examine the Prince Royal\'s door for the briefing.'),
s('scout','Complete the Davoi scouting scenes','Davoi','First clear: enter Davoi for the mission scene, then speak to Quemaricond.'),
s('report',"Return to the Prince Royal's room","Chateau d'Oraguille",'First clear: return to the Prince Royal\'s door for the report scene. Repeat route: instead speak to Zantaviat, collect the East, South and North Block Codes at the ! targets, return to Zantaviat, then report to a mission guard.')}, {'First-clear checklist is shown; repeat route uses the three block codes, not the prince/Quemaricond sequence.'})
add('sandoria',11,{
s('bass','Obtain and trade a Crystal Bass',"San d'Oria",'Bring one Crystal Bass to your mission guard.','Fish acquisition location, time and bait still need an era check.'),
s('chateau','Enter the chateau from Northern San d\'Oria',"Chateau d'Oraguille",'On the first clear, view the entry scene after handing in the fish. Repeat runs finish at the fish trade.'),
s('report','Speak to Chalvatot',"Chateau d'Oraguille",'First clear: speak to the gardener to finish. Skip this step on a repeat already completed at the guard.')})
add('sandoria',16,{
s('hall','Halver → Great Hall',"Chateau d'Oraguille",'Speak to Halver → examine the Great Hall door for the briefing.'),
s('rose','Defeat Sabotender Enamorado','Western Altepa Desert','Examine the Dreamrose target to spawn the NM. Defeat it, then examine the Dreamrose again for the key item.'),
s('report','Halver → Great Hall approach',"Chateau d'Oraguille",'Return with the Dreamrose → speak to Halver → approach the Great Hall for the final scene.')})
local sandy_guards="Endracion (Southern F-10), Ambrotien (Southern K-10) or Grilau (Northern C-8)"
add('sandoria',17,{
s('brief',"Visit the Prince Royal's room","Chateau d'Oraguille",
  "With Ranperre's Final Rest current, examine the Prince Royal's Room door and finish Trion's assignment scene."),
s('battle','Defeat the Corrupted guardians',"King Ranperre's Tomb",
  "Enter King Ranperre's Tomb from East Ronfaure. On map 1 at H-8, examine the Heavy Stone Door (world x-39,z20) to spawn Corrupted Yorgos, Soffeil and Ulbrig. Bring help and clear the encounter before rechecking the door.",
  'Credit is awarded on a defeat when the other guardians are already down or gone; a later despawn alone is not a new credit event. Safest is to defeat all three.'),
s('book','Open the door and examine the lower Tombstone',"King Ranperre's Tomb",
  "After the credited fight, recheck the Heavy Stone Door and choose to go inside. Examine the lower Tombstone, finish its scene and verify the Ancient San d'Orian Book in Key Items. The upper Tombstone is not the handoff item."),
s('handoff','Finish the ancient book handoff',"San d'Oria",
  "With the book, talk to "..sandy_guards..". Finish the guard's book handoff scene before leaving the zone."),
s('wait','Zone and get the deciphered report',"San d'Oria",
  "After handing in the book, leave and re-enter the city zone, then speak to a mission guard again. Finish the deciphered-report scene that sends you back to Trion. The reviewed Phoenix path has a zone gate, not a Japanese-midnight wait."),
s('prince',"Return to the Prince Royal's room","Chateau d'Oraguille",
  "Once the guard has deciphered the book, examine the Prince Royal's Room door again and finish the follow-up scene. The earlier assignment is not this scene."),
s('tomb','Revisit the Heavy Stone Door',"King Ranperre's Tomb",
  "Return to the same Heavy Stone Door at H-8 in King Ranperre's Tomb and finish the concluding scene. You do not need to refight the guardians for this visit."),
s('report','Report to your mission guard',"San d'Oria",
  "After the second tomb scene, report to "..sandy_guards.." and finish the scene. Verify rank 7 and journal completion.")})
add('sandoria',18,{
s('papal','Visit the Papal Chambers',"Northern San d'Oria",
  "With Prestige of the Papsque current, examine the Papal Chambers door on the cathedral's third floor and finish the assignment scene."),
s('nm','Clear Marauder Dvogzog and claim the tablet','West Ronfaure',
  "Enter Bostaunieux Oubliette from Chateau d'Oraguille. Find Couchatorage at the sewer hatch (E-7/E-8 area); apply Sneak before dropping. Follow the right wall to the West Ronfaure exit at E-10, which puts you on the raised ledge. Stay up there and examine the ??? at West Ronfaure E-8 (world x-695,z21).\n"
  .."Defeat Marauder Dvogzog with everyone who needs credit present. Each eligible player should recheck the same ??? after the fight and verify their own Ancient San d'Orian Tablet before leaving.",
  'If you fall off or zone before claiming the tablet, return by the Oubliette and be prepared to repeat the fight.'),
s('report','Return to the Papal Chambers',"Northern San d'Oria",
  "Take the tablet back to the same Papal Chambers door. Finish its cutscene and verify journal completion before starting The Secret Weapon.")})
add('sandoria',19,{
s('brief','Receive the guard briefing, then enter the chateau',"Chateau d'Oraguille",
  "At rank 7 with Prestige of the Papsque complete and enough rank points, speak to "..sandy_guards..". When the guard sends you to the garden, go to Chateau d'Oraguille F-8 and finish the garden approach scene. This happens before accepting The Secret Weapon."),
s('accept','Accept the mission from a gate guard',"San d'Oria",
  "Return to a mission guard after the garden scene and select The Secret Weapon. Confirm it is current before heading to Horlais Peak."),
s('battle','Win The Secret Weapon',"Horlais Peak",
  "Go through Ghelsba Outpost and Yughott Grotto to Horlais Peak. Choose The Secret Weapon at the battlefield entrance. Up to six can enter; have a player at the required mission stage register. Defeat Darokbok, Derakbak, Jagidbod and both Clan Warmachines, then finish the victory scene. Check for the Crystal Dowser.",
  'Plan for crowd control on the linked group. A win in another Horlais Peak battlefield is not this checkpoint.'),
s('report','Report to your mission guard',"San d'Oria",
  "After the victory, talk to "..sandy_guards..". Finish the Crystal Dowser report and confirm rank 8 in your mission journal.")},nil,true)
add('sandoria',20,{
s('brief','Enter the chateau, then speak to Halver',"Chateau d'Oraguille",
  "With Coming of Age current, finish the Chateau d'Oraguille arrival scene, then speak to Halver (I-9) and finish his Fountain of Kings briefing."),
s('fountain','Clear the Fountain of Kings encounter','Quicksand Caves',
  "Enter Quicksand Caves from Eastern Altepa Desert H-10. Head west to the end, turn south and drop through the hole, then hug the left wall to the Fountain of Kings (world x567,z-939). Use Sneak for the route. Examine the fountain to spawn Honor and Valor. Bring help and clear the encounter, then re-examine the fountain once neither is up. Check that you have Drops of Amnio before leaving.",
  'Mark after your character has fight credit and the Drops are available, not on the pop or on another group clearing the room.'),
s('handoff','Deliver the Drops of Amnio to Halver',"Chateau d'Oraguille",
  "Return to Halver at I-9 with Drops of Amnio and finish the handoff. The journal can mark the mission complete here before the required city follow-up."),
s('followup',"Wait a minute and enter Northern San d'Oria","Northern San d'Oria",
  "After Halver's handoff, allow a little over one real-world minute, then zone into Northern San d'Oria from outside the Mog House and finish the arrival scene. The reviewed Phoenix timer is one minute, not Japanese midnight. Lightbringer can stay blocked until this scene finishes even though Coming of Age is complete in the journal.",
  'Check this manually after the actual scene. If you zoned too soon, leave and re-enter after the minute has elapsed.')})
add('sandoria',21,{
s('brief','Visit the Great Hall, then Rahal',"Chateau d'Oraguille",'Finish the Great Hall conversation, then speak to Rahal. Have the Crystal Dowser before leaving; an already-owned one is valid.'),
s('keys','Collect all three broken key pieces','Temple of Uggalepih','Examine the three mission ??? targets around world z-153, at x-13, -32 and -68.','The route through temple doors needs a map check.'),
s('battle','Defeat Nio-A and Nio-Hum','Temple of Uggalepih','With all three pieces, use the Granite Door at world x-50,z-154. Defeat the guardians, then use the door again for the scene.'),
s('report','Return to the Great Hall',"Chateau d'Oraguille",'View the return scene to receive rank 9. Prince-room scenes are optional afterwards.')})
add('sandoria',22,{
s('brief','Visit the Great Hall',"Chateau d'Oraguille",'Receive the figurine investigation.'),
s('titan','Collect the Figure of Titan','Valley of Sorrows','Examine the mission ??? at world x91,z-16 for the scene, and have the Figure of Titan afterward. An already-owned figure is valid.'),
s('garuda','Collect the Figure of Garuda','Xarcabard','After the Valley of Sorrows scene, examine the mission ??? at world x178,z82 for its scene, and have the Figure of Garuda afterward. An already-owned figure is valid.'),
s('leviathan','Defeat Suparna and Suparna Fledgling','Batallia Downs','Reach the southern island via Eldieme Necropolis. Examine ??? at world x210,z-615, win, then re-examine it for the Figure of Leviathan.','Necropolis door routing needs a field check.'),
s('report','Return all three figures to the Great Hall',"Chateau d'Oraguille",'Examine the Great Hall door with all three key items.')})
add('sandoria',23,{
s('city','Enter Northern San d\'Oria, then the chateau',"San d'Oria",'View both entry scenes after accepting the mission.'),
s('feiyin',"Enter Fei'Yin","Fei'Yin",'View the mission entry scene before going to Qubia Arena.'),
s('battle','Win The Heir to the Light','Qubia Arena','Enter the named mission battlefield and complete it.','Battle stages, NPC protection and party requirements need an era check.'),
s('hall','Return through Northern San d\'Oria to the Great Hall',"Chateau d'Oraguille",'View the Northern San d\'Oria return scene, then the Great Hall scene.'),
s('tomb','Examine the Heavy Stone Door',"King Ranperre's Tomb",'View the concluding tomb scene.'),
s('report','Speak to Halver',"Chateau d'Oraguille",'Finish for rank 10 and the San d\'Orian Flag. If Inventory is full, free a slot and speak to Halver again for the flag.')})
-- Bastok.
add('bastok',0,{
s('report','Get the Zeruhn Report from Makarim','Zeruhn Mines','Speak to Makarim inside the mine.'),
s('naji','Deliver the report to Naji','Metalworks','Speak to Naji with the report key item.')})
add('bastok',1,{
s('cid','Get the Blue Acidity Tester from Cid','Metalworks','Speak to Cid after accepting the survey.'),
s('geyser','Test a geyser','Dangruf Wadi','Approach the geyser area (reviewed trigger near world x-133,z133) until the Blue Acidity Tester changes to Red.'),
s('report','Return to Cid','Metalworks','Deliver the Red Acidity Tester.')})
add('bastok',2,{
s('parts','Collect the four Quadav Fetich parts','Palborough Mines',
  'Hunt Quadav in Palborough Mines or obtain the items from other players. Check your bags for one Quadav Fetich Head, Torso, Arms and Legs. These are four distinct items; a duplicate cannot substitute.'),
s('report','Finish the Fetichism turn-in','Bastok',
  'While Fetichism is current, trade all four together to any Bastok mission guard: Rashid (Mines H-10), Cleades (Markets D-11), Argus (Port L-7) or Malduc (Metalworks J-8). Finish the scene and confirm completion in the game journal.',
  'The first clear raises you to rank 2. An old completion record does not confirm a later repeat.')})
add('bastok',3,{
s('brief','Speak to Cid','Metalworks',
  'With The Crystal Line current, talk to Cid at H-8 and finish the briefing. He supplies one normal elemental crystal if you have room in inventory. Do the briefing before returning with a Faded Crystal.'),
s('crystal','Trade an elemental crystal to a crag Telepoint','La Theine / Konschtat / Tahrongi',
  'At a crag Telepoint, trade exactly one regular elemental crystal, not a cluster. From Bastok, the Crag of Dem in Konschtat Highlands I-7 is the direct option. Keep a free inventory slot and check for the Faded Crystal before leaving.'),
s('cid','Trade the Faded Crystal to Cid','Metalworks',
  'Trade one Faded Crystal by itself to Cid (H-8) and finish the scene. Verify C. L. Report in Key Items before moving on. This handoff remains a manual check.'),
s('report','Deliver the report to Ayame','Metalworks',
  'With C. L. Report, talk to Ayame inside the Cannonry at K-7 and finish the scene. Naji at J-8 has optional dialogue; he is not the turn-in.',
  'Check after the journal records The Crystal Line complete.')})
add('bastok',4,{
s('egg','Obtain a Lizard Egg','Dangruf Wadi / market',
  'Bring exactly one Lizard Egg. Steam Lizards in Dangruf Wadi are one option, or get the egg from another player. A Bird Egg is not the requested item.'),
s('report','Finish the Wading Beasts turn-in','Metalworks',
  'With Wading Beasts current, trade one Lizard Egg by itself to Alois (Metalworks J-8), not to the mission guard. Finish the scene and verify journal completion.',
  'Do not use an old journal completion or a trade offered but not finished as proof of a later repeat.')})
add('bastok',10,{
s('brief','Speak to Iron Eater','Metalworks','Receive the Beadeaux assignment.'),
s('quadavs','Enter Beadeaux and defeat 20 Copper Quadavs','Beadeaux','View the entry scene, then defeat the required Copper Quadavs.','Verify the kill count against the live briefing; party-credit range is not tracked here.'),
s('exit','Exit into Pashhow Marshlands','Pashhow Marshlands','View the exit scene after the kills to finish; no extra guard turn-in is required.')})
add('bastok',11,{
s('lead','Speak to Davyad','Bastok Mines',
  'Optional: Davyad at K-6 gives the Glocolite lead. The hint is not a requirement for the pop or turn-in.'),
s('moby','Obtain a Glocolite for the guard','Gusgen Mines',
  'Bring one slice of Hare Meat for each pop. Enter Gusgen from Konschtat with Sneak. From the entrance, turn right at the first junction, left at the next, take the right fork and then turn right to the J-7 pool. Find the mission ??? at world x206,z-101 and clear nearby aggro before trading exactly one Hare Meat.\n'
  ..'Defeat Blind Moby and make sure each person needing the mission obtains their own Glocolite. If you already have a Glocolite stored, retrieve it instead; the ??? will not spawn another for you while you still own it.',
  'Check only when you have Glocolite for the turn-in, not on a pop or another player\'s drop.'),
s('report','Finish the Glocolite turn-in','Bastok',
  'With To the Forsaken Mines current, trade one Glocolite to Rashid (Mines H-10), Cleades (Markets D-11), Argus (Port L-7) or Malduc (Metalworks J-8). Finish the scene and verify completion in your game journal.',
  'This mission can be skipped if your guard offers Jeuno (3-3). Skipping 3-2 does not complete it.')})
add('bastok',16,{
s('brief','Speak to Medicine Eagle, then Drake Fang','Bastok Mines / Zeruhn Mines','Receive the Talekeeper investigation in that order.'),
s('sphinxes','Defeat Eastern and Western Sphinx','Western Altepa Desert','Examine the mission ??? at world x-325,z-111. Defeat both sphinxes, then re-examine the target.'),
s('report','Speak to Tall Mountain','Bastok Mines','Return to Tall Mountain for the concluding scene.')})
add('bastok',17,{
s('naji','Speak to Naji','Metalworks','Receive the Norg assignment.'),
s('gilgamesh','Speak to Gilgamesh','Norg','Receive the Frag Rock request before going to Ifrit\'s Cauldron.'),
s('battle','Trade Adaman Ore to the mission ???',"Ifrit's Cauldron",'Bring one chunk of Adaman Ore. Trade it to ??? at world x171,z-25, defeat the spawned enemies and obtain Frag Rock.','Lava-route hazards and the precise drop allocation need a field check.'),
s('rock','Trade Frag Rock to Gilgamesh','Norg','Deliver one Frag Rock.'),
s('report','Return to Naji','Metalworks','Report for rank 7.')})
add('bastok',18,{
s('brief','Speak to Cid','Metalworks','Receive the investigation.'),
s('golems',"Defeat the Mokkurkalfi pair","Ro'Maeve",'Examine the moving mission ??? to spawn the two golems. Defeat them and re-find/examine the ??? for the mission item.','The target can relocate; do not rely on a single fixed grid.'),
s('report','Return to Cid','Metalworks','Speak to Cid after collecting the mission item.')})
add('bastok',19,{
s('karst','Speak to Karst','Metalworks','Receive the mission briefing.'),
s('hilda','Speak to Hilda','Port Bastok','Visit Hilda before entering the battlefield.'),
s('battle','Win On My Way','Waughroon Shrine','Enter the named battlefield and receive the Letter from Werei.','Battle tactics and group requirements need an era check.'),
s('karst_return','Return to Karst','Metalworks','Report for rank 8.'),
s('letter','Deliver the Letter from Werei to Gumbah','Bastok Mines','View the follow-up scene; this may remain after journal completion.')})
add('bastok',20,{
s('brief','Speak to Iron Eater','Metalworks',
  'With The Chains That Bind Us current, talk to Iron Eater in the Metalworks (J-8) and finish his Quicksand Caves assignment.'),
s('antica','Clear the Antica encounter and finish the first statue scene','Quicksand Caves',
  'Use the Western Altepa Desert G-5 entrance first. In Quicksand Caves, take the weight door at H-8, continue south to the next map and take the H-10 weight door. The first statue ??? is at G-11 (world x-469,z620). Clear nearby aggro before examining it.\n'
  ..'The encounter spawns Triarius IV-XIV, Princeps IV-XLV and Centurio IV-VII. Bring help; killing the caster first is a useful option. After your party gets credit, each player who needs the mission should recheck the same ??? and finish its scene.',
  'For each weight door, Galka or Loadstone counts 3, Tarutaru 1, other players 2; each needs 3. Mark the credited encounter plus the statue scene, not a spawn or personal kill count.'),
s('second','Finish the second statue scene','Quicksand Caves',
  'After the first statue scene, leave and use a different entrance: Western Altepa Desert D-12, in the southwest. Take the K-8 weight door, head east to the next map, pass the G-8 weight door and use the second statue ??? at H-8 (world x-533,z-415). Finish its scene.',
  'You are looking for a separate scene, not a second Antica fight.'),
s('report','Return to Iron Eater','Metalworks',
  'After both cave scenes, talk to Iron Eater (J-8) and finish the report. Verify the journal marks the mission complete.')})
add('bastok',21,{
s('brief','Speak to Drake Fang','Zeruhn Mines',
  'With Enter the Talekeeper current, speak to Drake Fang at H-6 and finish his Kuftal Tunnel briefing.'),
s('first','Examine the ledge ??? and let the wood fall','Kuftal Tunnel',
  'Enter from Western Altepa Desert. The first ??? is on the high ledge near H-8 (world x-29,y-22,z-184). Examine it and finish the scene where the wood falls. Every player needing credit should do this before the fight.'),
s('ghosts','Clear the ghost encounter and recheck the lower ???','Kuftal Tunnel',
  "Go down to the H-7 room below the ledge and find the second ??? (world x-28,y-10,z-186). With the first scene finished, examine it to spawn Dervo's, Gizerl's and Gordov's ghosts. Bring Sneak for the approach, clear the encounter, then recheck this lower ??? and finish the scene. Verify Old Piece of Wood before leaving.",
  'Mark after the credited encounter and the recheck scene, not at the pop or merely when the room looks clear.'),
s('drake','Return to Drake Fang','Zeruhn Mines',
  'Return to Drake Fang (H-6) after the lower-??? scene and finish his report. The scene normally sends you directly into Bastok Mines.'),
s('ending','Finish the Bastok Mines arrival scene','Bastok Mines',
  'Finish the Bastok Mines arrival scene after Drake Fang’s report and verify rank 9. If you are still in Zeruhn after the finished report, use the normal Bastok Mines exit. Other entry routes do not meet the mission scene condition.')})
add('bastok',22,{
s('alois','Speak to Alois','Metalworks',
  'With The Salt of the Earth current, find Alois by the Conference Room near the President’s Office (J-8) and finish the assignment.'),
s('wolf','Speak to Dancing Wolf','Rabao',
  'Speak to Dancing Wolf at G-7 and finish the Gustav Tunnel briefing before attempting the slime pop.'),
s('slimes','Clear the full splitting-slime encounter','Gustav Tunnel',
  'Take Sneak for Gustav Tunnel and go to the water-side ??? at G-6 on map 2 (world x-130,z253). Clear nearby aggro and set up a pull toward the H-7 passage if clear. Examine the ??? to spawn Gigaplasm. It splits into two Macroplasms, then four Microplasms, then eight Nanoplasms. Control extra targets and focus them down one at a time.',
  'Mark the credited full encounter, not the first slime dying. This does not check Miraclesalt pickup.'),
s('salt','Optional: collect Miraclesalt at the same ???','Gustav Tunnel',
  'When the slime clear is credited, recheck the same ??? if you want to collect Miraclesalt. Check your own Key Items. The reviewed Dancing Wolf return can advance from fight credit without the pickup.',
  'This stays manual; the fight clear and the journal do not prove the pickup.'),
s('wolf_return','Finish the Dancing Wolf return scene','Rabao',
  'Return to Dancing Wolf at G-7 after your credited slime encounter and finish his return scene. This is separate from the first briefing and from collecting Miraclesalt.'),
s('report','Return to Alois','Metalworks',
  'After Dancing Wolf’s return scene, speak to Alois at J-8 and finish his report. Verify journal completion. Franziska’s later scenes are optional.')})
for _,row in ipairs(G['bastok:22'].steps)do if row.id=='salt' then row.optional=true end end
add('bastok',23,{
s('brief','Speak to Iron Eater','Metalworks',
  'With Where Two Paths Converge current, talk to Iron Eater at J-8 and finish the assignment before travelling.'),
s('battle','Win Where Two Paths Converge','Throne Room',
  'Reach the Throne Room and choose Where Two Paths Converge at the battlefield entrance. Up to six can enter; have an eligible player on the mission register. The limit is 30 minutes.\n'
  ..'Fight Zeid through the first phase, then finish the interlude. Phase two starts with Zeid’s remaining HP and Volker joins to help. Deal with Shadow of Rage adds as needed and defeat the second Zeid. Finish the victory scene to get mission credit.',
  'The first-phase cutscene and wins in other Throne Room battlefields do not count.'),
s('report','Finish Iron Eater’s rank report','Metalworks',
  'After the credited win, return to Iron Eater at J-8 and finish his final report. Verify the journal marks the mission complete and rank 10. An inventory problem can delay the flag without delaying mission completion.'),
s('flag','Optional: verify the Bastokan Flag','Metalworks',
  'Check Inventory for the Bastokan Flag. If it did not arrive because your bag was full, free a slot and speak to Iron Eater again. Mark after you verify the item.',
  'A journal completion or rank 10 alone does not prove flag delivery.')})
for _,row in ipairs(G['bastok:23'].steps)do if row.id=='flag' then row.optional=true end end
local nation_info={
 sandoria={brief='Halver, then the Great Hall door',place="Chateau d'Oraguille",embassy='Nelcabrit',door='San d\'Oria embassy',seal='Halver',shadow="the Prince Royal's room, then the Great Hall follow-up",finish23='Halver',start23='Halver',dest={{'bastok','Bastok'},{'windurst','Windurst'}}},
 bastok={brief='Lucius',place='Metalworks',embassy='Goggehn',door='Bastok embassy',seal='Naji',shadow="the President's Office door",finish23='Naji',start23='Naji',dest={{'sandoria',"San d'Oria"},{'windurst','Windurst'}}},
 windurst={brief='the Vestal Chamber door',place='Heavens Tower',embassy='Pakh Jatalfih',door='Windurst embassy',seal='the Vestal Chamber door',shadow='the Vestal Chamber door',finish23='Kupipi',start23='Kupipi',dest={{'sandoria',"San d'Oria"},{'bastok','Bastok'}}},
}
for group,n in pairs(nation_info) do
 add(group,12,{
 s('letter','Get the Letter to the Ambassador',n.place,'Visit '..n.brief..' after accepting the mission.'),
 s('embassy','Report to '..n.embassy,"Ru'Lude Gardens",'Visit your nation\'s embassy and receive the missing-ambassador assignment.'),
 s('key',group=='sandoria' and "Prepare Delkfutt's Key access" or "Obtain Delkfutt's Key","Delkfutt's Tower",group=='sandoria' and "An existing Delkfutt's Key key item works at the basement door. Otherwise bring a physical Delkfutt's Key; the Porphyrion climb is a manual route option, not required if you already have access." or 'Climb to Porphyrion and obtain Delkfutt\'s Key for the descent and basement doors.','Tower/elevator route and item-to-key-item conversion need a live era check; keep the physical key until access is confirmed.'),
 s('rescue','Open your ambassador\'s basement door',"Lower Delkfutt's Tower",'Use or trade Delkfutt\'s Key at your nation\'s Cermet Door for the rescue scene.','Verify the nation-specific basement door on the map.'),
 s('report','Return to your embassy door',"Ru'Lude Gardens",group=='windurst' and 'After the basement rescue, speak to Pakh Jatalfih again at the Windurst embassy. Then examine the embassy door to finish for rank 4.' or 'Examine the '..n.door..' door after the rescue to complete rank 4.')})
 add(group,13,{
 s('embassy','Accept Magicite at your embassy door',"Ru'Lude Gardens",'At rank 4, examine the '..n.door..' door and accept the assignment for the Archducal Audience Permit. The attendant does not start this mission.'),
 s('palace','Visit the Audience Chamber',"Ru'Lude Gardens",'Examine the palace Audience Chamber door for the Letter to Aldo.'),
 s('aldo','Deliver the letter to Aldo','Lower Jeuno','Speak to Aldo in the Tenshodo for the Silver Bell.'),
 s('davoi_access','Obtain the Crest of Davoi','Upper Jeuno','Speak to Baudin after obtaining the Silver Bell, then trade one slice of Coeurl Meat for the Crest of Davoi.'),
 s('torch','Get the Yagudo Torch','Upper / Lower Jeuno','Speak to Paya-Sabya in Upper Jeuno for the garden scene, then Muckvix in Lower Jeuno for the Yagudo Torch.'),
 s('beadeaux_access','Obtain both Beadeaux access key items','Lower Jeuno / Beadeaux','Speak to Sattal-Mansal after the Silver Bell. Trade one Quadav Charm for the Coruscant Rosary, then one Quadav Augury Shell for the Black Matinee Necklace.','Enemy drop locations still need a map check. Do these trades before the final Qulun Dome trip.'),
 s('optistone','Collect Magicite: Optistone','Monastic Cavern','Pass Davoi\'s Wall of Dark Arts using the crest and examine the Magicite in Monastic Cavern.','Stronghold route and safe level are not verified; bring appropriate stealth or help.'),
 s('orastone','Collect Magicite: Orastone','Altar Room','Use Castle Oztroja\'s torch-access route and examine the Magicite in the Altar Room.','Torch door / trap routing needs a field-verified map.'),
 s('aurastone','Collect Magicite: Aurastone','Qulun Dome','Use your rosary and necklace to reach the Magicite through Beadeaux. The final stone includes the concluding scene.'),
 s('airship','Return to the Audience Chamber',"Ru'Lude Gardens",group=='bastok' and 'Turn in all three Magicite stones at the palace door. If you already own an Airship Pass, receive gil instead of another pass.' or 'Deliver all three stones at the palace door and receive the Airship Pass.'),
 s('report','Report to '..n.embassy,"Ru'Lude Gardens",'Speak to your embassy attendant to complete the mission and receive the message for your nation.')},nil,true)
 add(group,14,{
 s('seal','Get the New Fei\'Yin Seal',n.place,'Visit '..n.seal..' for the mission briefing and seal. Continue the mission dialogue until the key item is received.'),
 s('feiyin',"Enter Fei'Yin","Fei'Yin",'View the entry scene before proceeding to Qubia Arena.'),
 s('battle','Win the rank 5 mission battlefield','Qubia Arena','Enter the mission fight against Archlich Taber\'quoan and his skeletons. Era level cap: 50. Win for the Burnt Seal.','Party preparation and battlefield time limit need an era check.'),
 s('report','Return the Burnt Seal',n.place,'Report to '..n.seal..' after the victory.')})
 local briefing=group=='bastok' and 'Speak to Karst.' or group=='sandoria' and "Speak to Halver, then visit the Prince Royal's room for the briefing." or 'Visit the Vestal Chamber with the Star-crested Summons.'
 add(group,15,{
 s('brief','Receive the Shadow Lord assignment',n.place,briefing),
 s('castle','Reach the Throne Room','Castle Zvahl / Throne Room','Travel through Baileys and Keep to the Throne Room.','Castle door route and a suitable group/level still need verification.'),
 s('battle','Defeat the Shadow Lord','Throne Room','Enter the Shadow Lord battlefield and complete both phases. Continue the post-battle scene at the door/zone so you receive the Shadow Fragment.'),
 s('report','Return with the Shadow Fragment',n.place,group=='sandoria' and 'Return to Halver with the Shadow Fragment to finish the mission and receive rank 6. The Great Hall scene afterward is optional.' or 'Visit '..n.shadow..' to finish the nation story chapter and receive rank 6.')})
 local steps={s('brief','Get the Letter to the Consuls',n.place,'Speak to '..n.start23..' after accepting the mission.')}
 local routes={}
 for order=1,2 do
  local first,second=n.dest[order],n.dest[3-order];local rid=first[1]..'_first'
  routes[#routes+1]={id=rid,label=first[2]..' then '..second[2]}
  local function rs(id,title,zone,body,warn) steps[#steps+1]=s(rid..'_'..id,title,zone,body,warn,rid) end
  local function consul(dest)
   if dest=='bastok' then return group=='windurst' and 'Patt-Pott' or 'Savae E Paleade','Metalworks' end
   if dest=='sandoria' then return group=='windurst' and 'Heruze-Moruze, then Kasaroro' or 'Helaku',"Northern San d'Oria" end
   return group=='sandoria' and 'Mourices' or 'Melek',group=='sandoria' and 'Windurst Woods' or 'Port Windurst'
  end
  local con,z=consul(first[1]);if group=='bastok' and first[1]=='sandoria' then con='Baraka, then Helaku' end
  rs('consul1','First city: speak to '..con,z,'Visit your nation\'s consulate and accept the first destination assignment. Speak again if the briefing has not advanced.')
  if first[1]=='sandoria' then
   rs('halver','Speak to Halver',"Chateau d'Oraguille",'Receive the Warchief assignment.')
   if group=='windurst' then
    rs('warchief','Defeat Warchief Vatgit','Ghelsba Outpost (H-7)','Defeat Warchief Vatgit at the top of the outpost.')
    rs('kasaroro_report','Report to Kasaroro',"Northern San d'Oria (H-9)",'Return to the Windurst consulate back room and finish Kasaroro’s report scene before leaving for Bastok. Then speak to Patt-Pott in Metalworks.')
    steps[#steps].no_rank_xp=true -- Split out a direction; keep the route's existing XP budget.
   else
    rs('warchief','Defeat Warchief Vatgit','Ghelsba Outpost','Defeat the named Orc at the top of the outpost, then report to '..(group=='windurst' and 'Kasaroro' or 'Helaku')..' in Northern San d\'Oria.')
   end
  elseif first[1]=='bastok' then
   rs('mining_brief','Speak to Pius, then Grohm','Metalworks','Receive the mining assignment and pickaxes; keep Inventory space for the tools and gravel.')
   rs('sand','Refine Mine Gravel into Mythril Sand','Palborough Mines','Trade a Pickaxe to the Mythril Seam for Mine Gravel. Trade gravel to the Refiner Lid, operate the upper lever, then use the lower lever to collect Mythril Sand. Trade one Mythril Sand to '..con..' back in Metalworks.','Refinery floor/grid navigation still needs a field check.')
  elseif group=='sandoria' then
   rs('offering','Get the Shield Offering from Kupipi','Heavens Tower','View the entry scene and speak to Kupipi.')
   rs('shields','Deliver the offering and obtain two Parana Shields','Giddeus','Speak to Uu Zhoumo to deliver the Shield Offering, then obtain two Parana Shields and trade both together to Mourices in Windurst Woods.','Parana Shield drop source still needs verification.')
  else
   rs('offering','Get the Sword Offering from Kupipi','Heavens Tower','View the entry scene and speak to Kupipi.')
   rs('swap','Swap the offering with Gold Skull','Port Windurst','Speak to Gold Skull at the consulate to exchange the Sword Offering for the Dull Sword.')
   rs('knife','Trade an Aspir Knife to Uu Zhoumo','Giddeus','Speak to Uu Zhoumo for the rejection scene, then trade one Aspir Knife. Report to Melek in Port Windurst.','Aspir Knife drop source still needs verification.')
  end
  con,z=consul(second[1]);if group=='windurst' and second[1]=='sandoria' then con='Kasaroro' end
  rs('consul2','Second city: speak to '..con,z,'Accept the second destination assignment at your nation\'s consulate.')
  local target=second[1]=='sandoria' and 'Halver' or second[1]=='bastok' and 'Pius, then Grohm' or 'Kupipi'
  rs('battle_brief','Get the battle briefing from '..target,second[1]=='sandoria' and "Chateau d'Oraguille" or second[1]=='bastok' and 'Metalworks' or 'Heavens Tower','Finish the mission briefing before heading to the battlefield. In Windurst, receive the Dark Key from Kupipi.')
   if group=='windurst' then
    local bastok=second[1]=='bastok'
    local place=bastok and 'Waughroon Shrine' or 'Horlais Peak'
    local enemy=bastok and 'Seeker and Dark Dragon' or 'Spotter and Dread Dragon'
    local briefing=bastok and 'Pius and Grohm' or 'Halver'
    rs('battle','Win the dragon-and-eye battlefield',place,
      'Have a player on this exact second-city branch who has finished the '..briefing..' briefing open the fight. A helper can join if eligible on the same branch or if they already cleared their current nation’s Rank 2 mission, but a prior clear alone cannot open it. Six players max, 15 minutes. Defeat '..enemy..' and verify your own Kindred Crest before reporting.',
      'Check the active cap at the battlefield. The Phoenix Wiki lists 25, but the published battlefield uses the configured server maximum; the live cap is unverified. Do not buy special gear based on this guide alone.')
   else
   rs('battle','Win the dragon-and-eye battlefield',second[1]=='sandoria' and 'Horlais Peak' or second[1]=='bastok' and 'Waughroon Shrine' or "Balga's Dais",'Enter the rank 2 mission fight for this destination. Era level cap: 25. Defeat both enemies and receive the Kindred Crest.','Battlefield time limit and recommended party setup need an era check.')
   end
  if second[1]=='windurst' then
   rs('kupipi_return','Return to Kupipi','Heavens Tower','View the post-battle mission scene before reporting to your consul.')
   if group=='sandoria' or group=='bastok' then steps[#steps].optional=true end
  end
  rs('report2','Receive the Kindred Report from your consul',z,'Return to '..con..' at your nation\'s consulate after the battle.')
 end
 steps[#steps+1]=s('home','Return the Kindred Report to '..n.finish23,n.place,'Report at home to finish mission 2-3 and receive rank 3.')
 add(group,5,steps);G[group..':5'].routes=routes
end

-- San d Oria Magicite: historical possession, not a new acquisition route.
local magicite_copy={
    ["embassy"]={text="At rank 4, examine the San d'Oria embassy door in Ru'Lude Gardens and accept Magicite. The attendant does not start this mission."},
    ["palace"]={text="Examine the Audience Chamber door for the mission briefing before visiting Aldo."},
    ["aldo"]={title="Speak to Aldo about Magicite",text="Speak to Aldo in the Tenshodo after the palace briefing, even if you already have the Silver Bell."},
    ["davoi_access"]={text="If you need the Crest of Davoi, speak to Baudin after obtaining the Silver Bell, then trade one slice of Coeurl Meat. Do not repeat access preparations you already completed."},
    ["torch"]={text="If you lack the Yagudo Torch, speak to Paya-Sabya in Upper Jeuno for the garden scene, then Muckvix in Lower Jeuno. Skip these conversations if you already have the torch."},
    ["beadeaux_access"]={text="If needed, speak to Sattal-Mansal after the Silver Bell. Trade one Quadav Charm for the Coruscant Rosary and one Quadav Augury Shell for the Black Matinee Necklace, in either order. Do not repeat completed preparations."},
    ["optistone"]={title="Have Magicite: Optistone",text="If missing, examine the Magicite in Monastic Cavern. An already-held stone counts; access preparations are separate. The three stones can be collected in any order."},
    ["orastone"]={title="Have Magicite: Orastone",text="If missing, examine the Magicite in the Altar Room. An already-held stone counts; access preparations are separate. The three stones can be collected in any order."},
    ["aurastone"]={title="Have Magicite: Aurastone",text="If missing, examine the Magicite in Qulun Dome. An already-held stone counts. Whichever stone you collect last includes the concluding scene; Aurastone need not be last."},
    ["airship"]={text="Return all three stones at the Audience Chamber door for the report scene. If you already have the Airship Pass, the reward is gil instead. Mission progress alone does not confirm a new pass was delivered."},
    ["report"]={text="Speak to Nelcabrit at your embassy to complete Magicite and reach rank 5."},
}
for _,step in ipairs(G['sandoria:13'].steps)do
    local copy=magicite_copy[step.id]
    if copy then for field,value in pairs(copy)do step[field]=value end end
end
-- San d'Oria 5-1: the final report is distinct from a fresh battle or seal grant.
for _,step in ipairs(G['sandoria:14'].steps)do
 if step.id=='report' then
  step.title='Report to Halver'
  step.text="Speak to Halver in Chateau d'Oraguille with the Burnt Seal to finish the mission."
 end
end
-- All three geyser routes are valid; approaching alone is not the finished test.
for _,step in ipairs(G['bastok:1'].steps)do
 if step.id=='geyser' then
  step.text="Use any of Dangruf Wadi's three geysers and let the scene finish so the Blue Acidity Tester changes to Red. The reviewed I-8 trigger is near world x-133,z133."
 end
end
-- These two acceptance checks record reaching an active mission, not a guard visit.
for _,key in ipairs({'bastok:0','bastok:1'})do
 for _,step in ipairs(G[key].steps)do
  if step.id=='accept' then
   step.title='Start the mission'
   step.text='If the mission is already active, no new guard visit is needed. Otherwise, accept it from a Bastok mission guard when rank and rank points permit. This check records reaching the active mission state, not that it remains active after completion. Earlier optional missions are not automatically completed.'
  end
 end
end
-- Darkness Rising may start directly at Naji; a declined offer uses a guard.
for _,step in ipairs(G['bastok:14'].steps)do
 if step.id=='accept' then
  step.title='Start Darkness Rising'
  step.text="Start the assignment by accepting Naji's offer in the Metalworks. If you previously declined it, accept it from a Bastok mission guard instead, then return to Naji. An already-active mission counts; this step does not require a new guard visit."
 end
end
-- Source-optional detours stay visible without blocking required progress.
for _,target in ipairs({{'windurst:1','exit'},{'sandoria:4','scout'}})do
 for _,step in ipairs(G[target[1]].steps)do
  if step.id==target[2] then step.optional=true end
 end
end
-- The Final Seal starts directly at the Vestal Chamber, without a guard selection.
for _,step in ipairs(G['windurst:14'].steps)do
 if step.id=='accept' then
  step.title='Start The Final Seal'
  step.zone='Heavens Tower'
  step.text='Visit the Vestal Chamber door and accept the assignment when rank 5 and eligible. A mission-guard conversation is not required.'
 end
end
-- Romaa advances the required investigation; Vanono's follow-up is optional.
for _,step in ipairs(G['windurst:19'].steps)do
 if step.id=='kazham' then
  step.title='Speak to Romaa Mihgo'
  step.text="Finish Romaa Mihgo’s personal mission scene before going to the Temple. Jakoh Wahcondalo is optional dialogue and Vanono is an optional follow-up. Neither substitutes for Romaa. Without Romaa’s finished scene the ordinary Granite Door can take a Cursed Key and give no book."
 end
end
-- A preowned Airship Pass changes the Magicite turn-in reward to gil.
for _,step in ipairs(G['windurst:13'].steps)do
 if step.id=='airship' then
  step.text='Turn in all three Magicite stones at the Audience Chamber. Receive an Airship Pass if you do not already have one; otherwise receive gil.'
 end
end
-- Existing key-item or physical-key access avoids a mandatory new tower climb.
for _,key in ipairs({'bastok:12','windurst:12'})do
 for _,step in ipairs(G[key].steps)do
  if step.id=='key' then
   step.title="Prepare Delkfutt's Key access"
   step.text="Use an existing Delkfutt's Key key item at the basement door, or bring a physical Delkfutt's Key. If you lack both, the Porphyrion climb remains a manual route option; a new climb is not required when you already have access."
  end
 end
end
-- Windurst 3-3: use existing access or obtain one key; never require both forms.
for _,step in ipairs(G['windurst:12'].steps)do
 if step.id=='embassy' then
  step.text='After the Star Sibyl briefing, finish your first conversation with Pakh Jatalfih at the Windurst embassy before going to the tower.'
 elseif step.id=='key' then
  step.text="Check your own Key Items for Delkfutt's Key first. If you lack it but have the physical key in Inventory, you do not need to farm another. If going through the tenth-floor Elevator, finish the event and check for the key item. If you have neither form, obtain a physical Delkfutt's Key from Porphyrion and confirm it reached your own Inventory. The Delkfutt Chest Key is a different item."
  step.warning='One key is enough. Check the key item after the Elevator scene; do not assume what happened to the bag item.'
 elseif step.id=='rescue' then
  step.text="After the first Pakh briefing, interact with your nation's Cermet Door if you already have the Delkfutt's Key key item. If you only have the bag item, trade exactly one physical Delkfutt's Key. Finish your own rescue scene."
 end
end
-- The first rank-five assignment can require a pre-acceptance chateau meeting.
for _,step in ipairs(G['sandoria:14'].steps)do
 if step.id=='accept' then
  step.text="At rank 5, if your guard sends you to the chateau, enter from Northern San d'Oria for the meeting. Then return to your mission guard and select this mission; an already-finished meeting does not need repeating."
 end
end
-- Shared torch access remains usable when it was obtained earlier.
for _,key in ipairs({'bastok:13','windurst:13'})do
 for _,step in ipairs(G[key].steps)do
  if step.id=='torch' then step.text='If you lack the Yagudo Torch, speak to Paya-Sabya in Upper Jeuno for the garden scene, then Muckvix in Lower Jeuno. An already-owned torch does not require repeating these conversations.' end
 end
end
-- These shared quest rewards need preparation only when the access item is missing.
for _,key in ipairs({'bastok:13','windurst:13'})do
 for _,step in ipairs(G[key].steps)do
  if step.id=='davoi_access' then
   step.text='If you lack the Crest of Davoi, speak to Baudin after obtaining the Silver Bell and trade one slice of Coeurl Meat. An already-owned crest does not require repeating this preparation.'
  elseif step.id=='beadeaux_access' then
   step.text='If either key item is missing, speak to Sattal-Mansal after obtaining the Silver Bell. Obtain only the missing items: trade one Quadav Charm for the Coruscant Rosary or one Quadav Augury Shell for the Black Matinee Necklace. Either order works.'
  end
 end
end
-- Retained Magicite is accepted; keep the complete collection routes for missing stones.
local retained_magicite={optistone='Magicite: Optistone',orastone='Magicite: Orastone',aurastone='Magicite: Aurastone'}
for _,key in ipairs({'bastok:13','windurst:13'})do
 for _,step in ipairs(G[key].steps)do
  local stone=retained_magicite[step.id]
  if stone then step.text='Keep an already-owned '..stone..' for the palace turn-in. If you still need it: '..step.text end
 end
end
-- Final embassy reporting grants a missing nation message, or retains one already held.
for _,key in ipairs({'bastok:13','windurst:13'})do
 for _,step in ipairs(G[key].steps)do
  if step.id=='report' then step.text='Speak to your embassy attendant to complete Magicite and reach rank 5. The message for your nation is granted if missing; an already-owned one is retained.' end
 end
end
-- Windurst Magicite: travel reward and the national mission close are distinct.
for _,step in ipairs(G['windurst:13'].steps)do
 if step.id=='beadeaux_access' then
  step.text='If you still need either key item, finish Sattal-Mansal’s briefing after obtaining the Silver Bell. It starts both quests. Make separate trades: one Quadav Charm for Coruscant Rosary and one Quadav Augury Shell for Black Matinee Necklace, in either order. Trade only for what you still need. Finish each scene for its own quest journal completion.'
 elseif step.id=='airship' then
  step.text='Examine the Audience Chamber door with all three Magicite key items and finish the scene that takes them. It grants the regular Airship Pass, or 20,000 base gil if you already hold that pass. The Kazham pass is separate. This scene does not award rank 5.'
 elseif step.id=='report' then
  step.text='After the Audience Chamber scene, speak to Pakh Jatalfih at the Windurst embassy and finish her report scene for rank 5 and the mission reward. The message for your nation is granted if missing; an already-owned one is retained.'
 end
end
-- The mission briefing remains required even when its seal is already held.
for _,row in ipairs({
 {"sandoria:14","Finish the mission briefing with Halver and have the New Fei'Yin Seal before leaving for Fei'Yin. An already-owned seal is retained; it does not replace this mission's briefing."},
 {"bastok:14","Finish the mission briefing with Naji and have the New Fei'Yin Seal before leaving for Fei'Yin. An already-owned seal is retained; it does not replace this mission's briefing."},
 {"windurst:14","Finish the mission briefing with the Vestal Chamber door and have the New Fei'Yin Seal before leaving for Fei'Yin. An already-owned seal is retained; it does not replace this mission's briefing."},
})do
 for _,step in ipairs(G[row[1]].steps)do if step.id=='seal' then step.text=row[2] end end
end
-- Shared rank-five battlefield settings are not a separate level-50 gear requirement.
for _,group in ipairs({'sandoria','bastok','windurst'})do
 for _,step in ipairs(G[group..':14'].steps)do
  if step.id=='battle' then
   step.text="At Qu'Bia Arena's Burning Circle, select the rank 5 mission. Up to six players, 15 minutes. Focus Archlich Taber'quoan; remaining adds are removed on his defeat. Finish your own credited victory exit and check for the Burnt Seal."
   step.warning="Phoenix's published setup uses the server level cap. Check the in-game restriction before entering rather than assuming a level-50 gear requirement."
  end
 end
end
for _,step in ipairs(G['windurst:14'].steps)do
 if step.id=='accept' then
  step.text='At Windurst rank 5 with no active mission, finish your own Vestal Chamber door scene in Heavens Tower to start The Final Seal. The scene can differ if you still hold the Message to Jeuno. You do not need to accept it from a gate guard.'
 elseif step.id=='seal' then
  step.text="The same Vestal Chamber briefing gives or retains your New Fei'Yin Seal. Check your own Key Items before leaving. Holding the seal alone does not start the assignment."
 elseif step.id=='feiyin' then
  step.text="Finish your personal Fei'Yin arrival cutscene before going to Qu'Bia Arena. To open the fight, be on this ready stage with your own New Fei'Yin Seal. A prior-clear helper can join an eligible player's fight but cannot open it on their old clear."
 elseif step.id=='report' then
  step.text='After the credited Qu’Bia exit swaps your New Seal for the Burnt Seal, return to the same Vestal Chamber door. Finish that cutscene to turn in the Burnt Seal and receive 600 rank points.'
 end
end
for _,step in ipairs(G['windurst:15'].steps)do
 if step.id=='accept' then
  step.text='Once eligible after The Final Seal, accept The Shadow Awaits from a Windurst mission guard and check for your Star-Crested Summons.'
 elseif step.id=='brief' then
  step.text='Use your Star-Crested Summons at the Vestal Chamber door in Heavens Tower. Finish that briefing before heading to the Throne Room.'
 elseif step.id=='battle' then
  step.text='Finish the Throne Room entrance-door mission scene before opening the fight. Up to six players, 30 minutes. Phase one only starts the transition; defeat phase two, finish your own victory exit and stay for the ensuing Throne Room cutscene. Check your own Key Items for the Shadow Fragment before leaving.'
  step.warning='Players from other nations can join when eligible; another player’s win or fragment is not your mission credit. Check the current restriction at entry.'
 elseif step.id=='report' then
  step.text='With your Shadow Fragment, return to Heavens Tower. Finish the arrival scene, then examine the Vestal Chamber door and finish its separate turn-in for Windurst rank 6 and 20,000 base gil.'
 end
end
-- Davyad offers advice; neither the target nor the guard turn-in requires it.
for _,step in ipairs(G['bastok:11'].steps)do if step.id=='lead' then step.optional=true end end
return G
