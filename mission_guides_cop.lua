local G={}
local function s(id,title,zone,text,warning) return {id=id,title=title,zone=zone,text=text,warning=warning} end
local function add(id,steps,checks) G['cop:'..id]={steps=steps,checks=checks} end
add(110,{
s('tower',"Enter Lower Delkfutt's Tower from Qufim","Lower Delkfutt's Tower",'View the opening scenes. If you previously postponed the story, use Tales\' Beginning in the tower to resume.'),
s('jeuno','Enter Upper Jeuno','Upper Jeuno','View the arrival scene after the tower opening.'),
s('doctor','Speak to Monberaux','Upper Jeuno','Visit the infirmary and receive the Mysterious Amulet.')})
add(118,{
s('brief','Speak to Pherimociel',"Ru'Lude Gardens (G-6), palace Guard Post",'Visit Pherimociel at the palace Guard Post (G-6), Ru\'Lude Gardens, and receive the crag investigation.'),
s('crag','Enter your first Promyvion','La Theine / Konschtat / Tahrongi','Use a Shattered Telepoint and continue through the Hall of Transference. Holla is at La Theine, Dem at Konschtat and Mea at Tahrongi.'),
s('spire','Ascend to the spire','Promyvion-Holla / Dem / Mea','Defeat Memory Receptacles and use the resulting Memory Streams to climb toward the spire.','Correct streams, floor routes and preparation still need a field check.'),
s('battle','Win your first Ancient Flames Beckon battle','Spire of Holla / Dem / Mea','Enter the battlefield at the spire and obtain that crag\'s Light. Any of the three can be first.')})
add(128,{
s('holla','Obtain the Light of Holla','Spire of Holla','Clear Holla through the La Theine Shattered Telepoint. Ascend the Promyvion and win Ancient Flames Beckon, level cap 30. If Holla was your first clear, check this immediately.'),
s('dem','Obtain the Light of Dem','Spire of Dem','Clear Dem through the Konschtat Shattered Telepoint. Ascend the Promyvion and win Ancient Flames Beckon, level cap 30. If Dem was your first clear, check this immediately.'),
s('mea','Obtain the Light of Mea','Spire of Mea','Clear Mea through the Tahrongi Shattered Telepoint. Ascend the Promyvion and win Ancient Flames Beckon, level cap 30. If Mea was your first clear, check this immediately.'),
s('arrival','Finish the third-clear arrival scene','Lufaise Meadows','Only your own third new Light sends you to Lufaise. Finish your arrival scene before heading to the Safehold. Helpers who already finished The Mothercrystals can take the Valkurm cave vortex (I-9) to Lufaise and meet you at the Safehold.')})
add(138,{s('lufaise','View the Lufaise arrival scene','Lufaise Meadows','Finish the scene after obtaining all three crag lights.'),s('safehold','Enter Tavnazian Safehold','Tavnazian Safehold','After the Lufaise scene, head west to the Safehold entrance at F-10 and finish the entry scene. Optional once An Invitation West is current: start Unforgiven at Elysia (G-10) for the Map of Tavnazia without leaving the safehold.')})
-- All three fights use the same entry rules; show them at first entry and on repeat objectives.
do
    local entry='Have someone who still needs that crag’s Light open the battlefield. Eligible helpers join that entry. Turn off party Level Sync; the battlefield has its own level 30 cap.'
    for _,step in ipairs(G['cop:118'].steps) do
        if step.id=='battle' then step.warning=entry end
    end
    for _,step in ipairs(G['cop:128'].steps) do
        if step.id~='arrival' then step.warning=entry end
    end
end
add(218,{s('elder','Speak to Despachiaire','Tavnazian Safehold','Go to the top floor through the Walnut Door (K-9) and finish Despachiaire’s scene at K-10. Justinius and Liphatte are optional for 2-2.'),s('sewer','Examine the Sewer Entrance','Tavnazian Safehold','After Despachiaire, examine the Sewer Entrance (I-7) on the lowest floor and finish the scene. This completes 2-2 and starts Distant Beliefs. You may decline the subsequent sewer-entry prompt; entering the Aqueducts is part of 2-3, not required to finish 2-2.')})
add(228,{
s('brief','Speak to Justinius and enter the aqueducts','Tavnazian Safehold / Phomiuna Aqueducts','Use the Sewer Entrance to travel into the aqueducts.'),
s('minotaur','Defeat the Minotaur','Phomiuna Aqueducts','Reach and defeat the Minotaur near world x60,z304.','Doom preparation and the safe approach need an era check.'),
s('ladder','Reach the mission Wooden Ladder','Phomiuna Aqueducts','After the Minotaur, pass the Iron Gate and use the mission Wooden Ladder for the next scene.','Bronze Key / lockpicking access and the correct ladder route need a field check.'),
s('ornate','Solve the lamp passage and examine the Ornate Gate','Phomiuna Aqueducts','Continue to the Ornate Gate near world x-95,z60 on the upper level and view the scene.','Oil-lamp puzzle combinations and solo/group operation need verification; do not guess the switches.'),
s('report','Return to Justinius','Tavnazian Safehold','Report after the Ornate Gate scene.')})
add(238,{
s('walnut','Examine the Walnut Door at K-7','Tavnazian Safehold','Use Prishe’s Walnut Door at K-7 on the upper floor to recover the Mysterious Amulet. This is not the K-9 door used on the way to Despachiaire in 2-2.'),
s('gate','Examine the Dilapidated Gate at I-11','Misareaux Coast','Use the southeastern gate at I-11 and finish the scene. The F-7 Riverne gate is for the next mission.'),
s('bridge','Walk toward the Safehold bridge','Tavnazian Safehold','Return to Tavnazian Safehold and walk up the ramp from the home point toward the bridge. Zoning in alone does not trigger the cutscene. Finish the scene to start Ancient Vows; no extra NPC conversation is required.')})
add(248,{
s('gate','Use the Riverne Dilapidated Gate','Misareaux Coast','Examine the gate near world x-259,z276 and enter Riverne Site #A01.'),
s('riverne','Reach Monarch Linn','Riverne Site #A01','Travel through the spatial distortions to Monarch Linn.','Bring Giant Scales for unstable distortions; scale count, portal route and area cap need a field check.'),
s('battle','Win Ancient Vows','Monarch Linn','Defeat the three Mammets and finish the aftermath. Era battlefield cap: 40.','Form-change tactics and preparation still need an era check.')})
add(258,{s('gustaberg','Enter South Gustaberg','South Gustaberg','View the story scene after Ancient Vows.'),s('port','Walk to the departures area at F-7','Port Bastok','After the South Gustaberg scene, walk into the departures area at F-7 and finish the cutscene. Zoning into Port Bastok alone does not count.'),s('cid','Speak to Cid at H-8','Metalworks','After the departures scene, speak to Cid at H-8 in Metalworks and finish his scene.')})
add(318,{
s('spire','Examine the inner Tenshodo HQ door','Lower Jeuno','Go inside Neptune’s Spire, then examine the inner door that leads to Tenshodo HQ and finish the scene. The inn’s street entrance is not the trigger.'),
s('palace','Walk toward the Audience Chamber stairs',"Ru'Lude Gardens",'After the Tenshodo scene, walk into the Grand Duke Palace toward the Audience Chamber stairs and finish the cutscene. Entering Ru’Lude Gardens alone does not count.')})
add(325,{
s('sandy_brief','San d\'Oria path: Arnau, then Chasalvige',"Northern San d'Oria",'Enter Northern San d\'Oria and speak to Arnau and Chasalvige at the cathedral.'),
s('guilloud','San d\'Oria path: help Guilloud',"Carpenters' Landing",'Speak to Guilloud, defeat the spawned Overgrown Ivy, then speak to him again.','Correct landing section / entrance needs a map check.'),
s('hinaree','San d\'Oria path: complete Hinaree\'s mission scene','Southern San d\'Oria','Speak to Hinaree for the mission scene that completes the San d\'Oria path. A subsequent conversation is optional follow-up dialogue.'),
s('windy_brief','Windurst path: follow the city investigation','Windurst','Speak to Ohbiru-Dohbiru in Waters, Yoran-Oran in Walls, then Kyume-Romeh and Honoi-Gomoi in Waters. Receive the Cracked Mimeo Mirror and return to Yoran-Oran.'),
s('sand','Windurst path: obtain the Mimeo Jewel','Attohwa Chasm','Examine Loose Sand, defeat Lioumere, then examine the sand again for the Mimeo Jewel.'),
s('climb','Windurst path: reach the Cradle of Rebirth','Attohwa Chasm','Carry the Mimeo Jewel to the Cradle of Rebirth and begin its scene while you still hold it. Finishing the scene awards all three Mimeo Feathers. The jewel normally expires after 30 minutes and is lost when leaving Attohwa Chasm; return to Loose Sand if it is lost.','Mountain route needs a map check. The manual checklist does not start or measure the jewel timer.'),
s('windy_finish','Windurst path: return through the city contacts','Windurst','Visit Yoran-Oran in Walls, Yujuju in Port, Tosuka-Porika in Waters, then Yoran-Oran again.'),
s('cid','Report both completed paths to Cid','Metalworks','Both city paths are required, in either order. Report to Cid after both are complete.')})
add(350,{s('jeuno','Enter Lower Jeuno','Lower Jeuno','View any pending mission entry scene.'),s('door','Examine the Neptune\'s Spire door','Lower Jeuno','View the follow-up scene that starts Darkness Named.')})
add(358,{
s('doctor','Speak to Monberaux','Upper Jeuno','Receive the next lead.'),
s('ghebi','Speak to Ghebi Damomohe','Lower Jeuno','Accept her chip request at the Neptune\'s Spire.'),
s('pass','Trade one accepted chip to Ghebi Damomohe','Lower Jeuno','Trade ONE Carmine Chip, Cyan Chip or Gray Chip to receive the Pso\'Xja Pass.','Chip farming locations still need verification.'),
s('maw',"Reach the Shrouded Maw through Pso'Xja","Pso'Xja",'Use the pass route to reach the battlefield.','Tower entrance, colored-portal order and area cap need a field check.'),
s('battle','Win Darkness Named','The Shrouded Maw','Defeat Diabolos. Era battlefield cap: 40.','Floor-panel drops and Nightmare countermeasures need an era check.'),
s('report','Return to Monberaux','Upper Jeuno','Speak after the victory to complete the mission.')})
add(368,{
s('safehold','Finish the Safehold arrival and speak to Despachiaire at K-10','Tavnazian Safehold','Finish the Safehold arrival scene first. Then go upstairs through the Walnut Door at K-9 and finish Despachiaire’s scene in his room at K-10. Justinius is optional.'),
s('gate','Examine the Dilapidated Gate at I-11','Misareaux Coast','Finish the scene at the southeast gate at I-11. Do not use the Riverne gate at F-7; that is for the next mission, The Savage.')})
add(418,{
s('riverne','Enter Riverne Site #B01','Misareaux Coast / Riverne','Use the Riverne Dilapidated Gate near world x-259,z276 and select the mission route.'),
s('linn','Reach Monarch Linn','Riverne Site #B01','Travel through the spatial distortions.','Giant Scale needs, portal sequence and area cap need a field check.'),
s('battle','Defeat Ouryu','Monarch Linn','Enter The Savage and win. Era battlefield cap: 50.','Mistmelt preparation and airborne-phase tactics need an era check.'),
s('report','Return to Justinius','Tavnazian Safehold','Report the victory.')})
add(428,{
s('walnut','Examine the Walnut Door','Tavnazian Safehold','View the investigation scene.'),
s('gate','Use the Iron Gate to Sacrarium','Misareaux Coast','Examine the gate near world x53,z740 and enter Sacrarium.'),
s('reliquiarium','Reach and examine the Wooden Gate','Sacrarium','Reach the mission gate near world x46,z10 and view its initial scene.','Coral Crest / Sealion Crest key requirements, door cooperation and maze routing need verification.'),
s('professor','Defeat Old Professor Mariselle','Sacrarium','Search the classroom ??? targets for the Professor encounter. Defeat him, then re-examine the target for the Reliquiarium Key.'),
s('ending','Return to the Wooden Gate','Sacrarium','Examine the gate with the Reliquiarium Key to finish.')})
add(438,{
s('elder','Walk into Despachiaire’s room at K-10','Tavnazian Safehold','Go upstairs through the Walnut Door and walk toward Despachiaire until the scene plays. Here the room itself triggers the scene; talking to him is not the checkpoint.'),
s('iron','Examine the Iron Gate at H-6',"Sealion's Den",'Take the lower-floor Safehold exit at H-9 into Sealion’s Den. Finish the Iron Gate scene at H-6 to start The Enduring Tumult of War.')})
add(448,{
s('bastok','Enter Port Bastok, then speak to Cid','Port Bastok / Metalworks','View the arrival scene and receive Cid\'s instructions.'),
s('tower','Enter the mission tower and defeat Nunyunuwi',"Pso'Xja",'Use the Beaucedine tower route leading to Promyvion-Vahzl. Examine the mission door and defeat Nunyunuwi.','The correct Beaucedine entrance and Pso\'Xja door route need a field check.'),
s('vahzl','Use the Iron Grate and enter Promyvion-Vahzl',"Pso'Xja / Promyvion-Vahzl",'After the guardian, examine the Iron Grate for the scene and continue into Promyvion-Vahzl.')})
add(518,{
s('propagator','Clear the first Memory Flux','Promyvion-Vahzl','Examine the first flux near world x180,z-60, defeat Propagator, then examine the flux again for the rescue scene.'),
s('solicitor','Clear the second Memory Flux','Promyvion-Vahzl','Examine the flux near world x420,z140, defeat Solicitor, then examine the flux again.'),
s('ponderer','Clear the third Memory Flux','Promyvion-Vahzl','Examine the flux near world x-340,z140, defeat Ponderer, then examine the flux again.'),
s('battle','Win Desires of Emptiness','Spire of Vahzl','Reach the spire after all three rescue scenes and defeat the three battlefield bosses. Era cap: 50.','Memory Stream route and boss activation tactics need an era check.'),
s('glacier','Finish the Beaucedine aftermath scene','Beaucedine Glacier','The mission victory sends you outside. View the arrival scene before leaving.'),
s('cid','Report to Cid','Metalworks','Speak to Cid to begin Three Paths.')})
add(530,{
s('paths','Complete all three paths in any order','Three Paths','Louverance, Tenzen and Ulmia are all required. Expand the walkthrough to check off the path you are currently doing; the order shown is a suggestion.'),
s('l_start','Louverance: Despachiaire, then Perih Vashai','Tavnazian Safehold / Windurst Woods','Speak to Despachiaire, then Perih Vashai.'),
s('l_warmachine','Louverance: examine the Warmachine','Bibiki Bay - Purgonorgo Isle','Travel to Purgonorgo Isle and examine the Warmachine near world x-345,z-977.'),
s('l_oldton','Louverance: enter Oldton Movalpolos','Windurst Walls / Oldton Movalpolos','Enter Oldton Movalpolos for the mission scene. Yoran-Oran in Windurst Walls offers optional dialogue beforehand.'),
s('l_battle','Louverance: win A Century of Hardship','Mine Shaft #2716','Reach the mine shaft and win the Moblin battlefield. Era cap: 60.','Movalpolos gates, transport trades and battle tactics need an era check.'),
s('l_cid','Louverance: report to Cid','Metalworks','Receive the follow-up investigation after the battle.'),
s('l_key','Louverance: return with a Gold Key','Oldton Movalpolos / Mine Shaft #2716','Obtain a Gold Key and trade it to the Shaft Entrance in Mine Shaft #2716 for the mission scene. Tarnotik offers optional dialogue beforehand.','Gold Key drop source and transport requirements need a field check.'),
s('l_done','Louverance: report to Cid again','Metalworks','This final report completes Louverance\'s path.'),
s('t_start','Tenzen: examine the La Theine ???','La Theine Plateau','Use the mission ??? near world x-180,z254.'),
s('t_grate','Tenzen: reach the first Pso\'Xja grate',"Pso'Xja",'Reach the mission grate near world x241,z-20 and view the scene.','Beaucedine entrance, door-guardian sequence and area cap need a field check.'),
s('t_jeuno','Tenzen: speak to Monberaux and Pherimociel',"Upper Jeuno / Ru'Lude Gardens (G-6), palace Guard Post",'Speak to Monberaux in Upper Jeuno for his envelope, then Pherimociel at the palace Guard Post (G-6) in Ru\'Lude Gardens. Returning to Monberaux afterwards provides optional dialogue.'),
s('t_device','Tenzen: examine the Batallia ??? twice','Batallia Downs','Use the target near world x426,z-163 for both scenes and the Delkfutt Recognition Device.'),
s('t_idol','Tenzen: defeat Disaster Idol',"Lower Delkfutt's Tower",'Defeat Disaster Idol with your party, then examine the mission Cermet Door near world x460,z126 for the follow-up scene before leaving.'),
s('t_second','Tenzen: finish the second Pso\'Xja scenes',"Pso'Xja",'View the entry scene on the route that enters near world x220, then reach the grate near world x60,z-359.','The correct Beaucedine tower and one-way room route need a field-verified map.'),
s('t_done','Tenzen: report to Cid','Metalworks','This report completes Tenzen\'s path.'),
s('u_start','Ulmia: visit Hinaree, then Port San d\'Oria',"San d'Oria",'Speak to Hinaree in Southern San d\'Oria, then enter Port San d\'Oria for the scene.'),
s('u_contacts','Ulmia: Chasalvige, Kerutoto, Yoran-Oran',"Northern San d'Oria / Windurst",'Speak to Chasalvige at the cathedral, Kerutoto in Windurst Waters, then Yoran-Oran in Walls.'),
s('u_headwind','Ulmia: win Head Wind','Boneyard Gully','Defeat the Shikaree battlefield. Era cap: 50.','Attohwa route and battle preparation need an era check.'),
s('u_flames','Ulmia: win Flames for the Dead','Bearclaw Pinnacle','Win the Snoll Tzar battlefield at Bearclaw Pinnacle. Era cap: 60.','Mountain drop route, battle timer and salt preparation need an era check.'),
s('u_done','Ulmia: report to Cid','Metalworks','Complete Ulmia\'s path. The final completed path advances the overall mission; all three path reports are required.')})
add(578,{s('pherimociel','Speak to Pherimociel',"Ru'Lude Gardens (G-6), palace Guard Post",'Visit the palace Guard Post (G-6) and receive the next lead.'),s('marble','Examine the Marble Bridge door','Upper Jeuno','View the mission scene at the eatery.'),s('return','Re-enter Ru\'Lude Gardens',"Ru'Lude Gardens",'View the follow-up entry scene.')})
add(618,{s('palace','Approach the ducal palace',"Ru'Lude Gardens",'Walk into the palace entrance trigger near world x0,z45.'),s('warders','Defeat the three Warders','Misareaux Coast','Use the Dilapidated Gate at world x260,z-435 to spawn Warder Aglaia, Euphrosyne and Thalia. Defeat all three, then examine the gate again.')})
add(628,{s('palace','Speak to Pherimociel, then use the Audience Chamber',"Ru'Lude Gardens (G-6), palace Guard Post / Audience Chamber",'Visit Pherimociel at the palace Guard Post (G-6), then use the Audience Chamber. View both scenes in that order.'),s('mathilde','Speak to Mathilde','Selbina','Visit Mathilde for the next chapter.')})
add(638,{
s('cid','Speak to Cid','Metalworks','Receive the airship battle briefing.'),
s('gate','Examine the Iron Gate',"Sealion's Den",'View the mission scene before entering One to be Feared.'),
s('battle','Win all three airship encounters',"Sealion's Den",'Defeat the Mammets, Omega and Ultima in sequence. Use the Airship Door between stages and finish the aftermath. Era cap: 60.','Shared time limit, recovery opportunities and CCB Polymer use need an era check; the guide does not supply a battle timer.')})
add(648,{
s('ring','Receive the Ducal Guard\'s Ring','Lufaise Meadows','View the arrival scene. Keep a free Inventory slot. If your inventory was full, collect the pending ring before continuing. Advancing the mission does not confirm you received it.'),
s('safehold','Enter Tavnazian Safehold','Tavnazian Safehold','View the arrival scene.'),
s('walnut','Examine the Walnut Door','Tavnazian Safehold','View the Prishe scene.'),
s('sewer','Examine the Sewer Entrance','Tavnazian Safehold','View the separate sewer scene.'),
s('den','Enter Sealion\'s Den',"Sealion's Den",'View the entry scene. The Walnut Door, Sewer Entrance and Sealion\'s Den entry scenes are all required and can be completed in any order.')})
add(718,{s('riverne','Examine the Riverne Dilapidated Gate','Misareaux Coast','Use the gate at world x-259,z276.'),s('sueleen','Speak to Sueleen',"Sealion's Den",'View the next scene.'),s('palace','Approach the ducal palace',"Ru'Lude Gardens",'Walk toward the palace entrance trigger.'),s('marble','Examine the Marble Bridge door','Upper Jeuno','View the next mission scene.')})
add(728,{s('shaft','Examine the Shaft Entrance','Mine Shaft #2716','View the investigation scene; this step is not another Century of Hardship battle.'),s('cid','Report to Cid','Metalworks','Speak to Cid to start the follow-up wait.'),s('wait','Return to Cid after the next Vana midnight','Metalworks','Wait until the next 00:00 Vana\'diel time, then speak to Cid. One full Vana day is 57m36s; the remaining wait depends on the clock when you reported.')})
add(738,{
s('boggelmann','Defeat Boggelmann and recheck the target','Misareaux Coast','Examine the mission target near world x-313,z187, win, then re-examine it for the Vessel of Light.','The visible target name and map grid still need an in-game check.'),
s('cryptonberries','Defeat the Cryptonberries',"Carpenters' Landing",'Use the mission ??? near world x121,z-390, defeat the encounter and re-examine the target.'),
s('dalham','Defeat Dalham','Bibiki Bay','Use the mission ??? near world x100,z941, win, then re-examine it.'),
s('cid','Report all three encounters to Cid','Metalworks','Complete all three encounters and their follow-up scenes, then receive the Letters from Ulmia and Prishe.'),
s('sueleen','Speak to Sueleen',"Sealion's Den",'Deliver the news to unlock The Warrior\'s Path.')})
add(748,{s('gate','Examine the Iron Gate',"Sealion's Den",'View the briefing before entering The Warrior\'s Path.'),s('tenzen','Defeat Tenzen',"Sealion's Den",'Win The Warrior\'s Path. Era cap: 75. Finish the aftermath and arrival in Al\'Taieu.','Time pressure, consumables and party tactics need an era check.')})
add(800,{
s('gate','Examine the Grand Palace gate',"Al'Taieu",'Use the main palace gate near world x0,z-464 for the opening scene.'),
s('south','Clear the southern Rubious Crystal',"Al'Taieu",'Use the crystal near world x0,z-737, defeat its three Aerns, then examine the crystal again.'),
s('west','Clear the western Rubious Crystal',"Al'Taieu",'Use the crystal near world x-684,z-222, defeat its three Aerns, then examine it again.'),
s('east','Clear the eastern Rubious Crystal',"Al'Taieu",'Use the crystal near world x684,z-222, defeat its three Aerns, then examine it again.'),
s('palace','Enter the palace and view both door scenes',"Grand Palace of Hu'Xzoi",'Return to the main gate, enter Hu\'Xzoi, examine the main mission door near world x-20,z-283, then the next mission door.','The second door label/grid needs a field check.')})
add(818,{
s('escort','Navigate the Quasilumin escort route',"Grand Palace of Hu'Xzoi",'Escort Quasilumin through the palace to open the route toward the final mission door.','Escort sequence, timers and room/door route are unverified. Destination coordinates are not a maze route.'),
s('ixghrah','Defeat Ix\'ghrah at the mission door',"Grand Palace of Hu'Xzoi",'Examine the Cermet Portal near world x420,z401 to trigger the fight. Defeat Ix\'ghrah, then examine the portal again for the scene.')})
add(828,{
s('entry','Enter the Garden of Ru\'Hmet',"The Garden of Ru'Hmet",'View the opening scene and receive Prishe\'s Mysterious Amulet.'),
s('race','Visit your race\'s Ebon Panel',"The Garden of Ru'Hmet",'View the first panel scene, then examine the correct panel from close range and accept its light: Hume/Vahzl, Elvaan/Mea, Tarutaru/Holla, Mithra/Dem, Galka/Al\'Taieu.','Tower routes and elevator navigation need a field check.'),
s('brands','Obtain the Brands of Dawn and Twilight',"The Garden of Ru'Hmet",'Examine the two brand portals and accept each key item for passage through their barriers.','Exact portal positions and the route around the central guards need verification.'),
s('battle','Win When Angels Fall',"The Garden of Ru'Hmet",'Use the battlefield portal near world x420,z400, view the scene, then defeat the four pots. Era cap: 75.','Pull order and recovery tactics need an era check.'),
s('after','Examine the post-battle portal',"The Garden of Ru'Hmet",'View the separate post-victory mission scene before leaving.','Confirm the visible name of the post-battle portal.'),
s('return','Return to Al\'Taieu',"Al'Taieu",'View the arrival scene and return the amulet to Prishe; this advances to Dawn.')})
add(840,{
s('paradox','Reach the Empyreal Paradox','Empyreal Paradox','Take the route from Ru\'Hmet and examine the Transcendental Radiance for the briefing.'),
s('promathia','Win Dawn','Empyreal Paradox','Defeat Promathia through both phases. Era cap: 75. Finish both aftermath scenes and receive the Tear of Altana.','NPC protection, boss mechanics and preparation need an era check.'),
s('midnight','Wait until the next Japanese midnight','Vana\'diel','After receiving the Tear of Altana, wait until the next 00:00 Japan time (15:00 UTC) before the five epilogue paths.'),
s('louverance','Epilogue: Hinaree, Uleguerand, San d\'Oria',"San d'Oria / Uleguerand Range",'Speak to Hinaree in Southern San d\'Oria, enter Uleguerand Range for a scene, then return to Southern San d\'Oria and approach the mission trigger area.','The final Southern San d\'Oria trigger position needs a field check.'),
s('chebukkis','Epilogue: Chipmy-Popmy and the Warmachine','Port Windurst / Purgonorgo Isle','Speak to Chipmy-Popmy, then examine the Warmachine on Purgonorgo Isle. Keep a free Inventory slot for the drop reward.'),
s('shikarees','Epilogue: enter Mhaura','Mhaura','View the Shikaree ending scene.'),
s('jabbos','Epilogue: enter Oldton Movalpolos','Oldton Movalpolos','View the Jabbos ending scene.'),
s('cid','Epilogue: speak to Cid','Metalworks','View Cid\'s ending. All five epilogue paths are required, in any order.'),
s('palace','Approach the ducal palace',"Ru'Lude Gardens",'After all five paths, walk into the palace entrance trigger for the scene.'),
s('ring','Visit the Marble Bridge and choose your ring','Upper Jeuno','Examine the Marble Bridge door for the ending, then choose Rajas, Sattva or Tamas Ring from the reward dialogue. Keep a free Inventory slot. You can defer the ring choice.'),
s('walnut','Examine the Walnut Door','Tavnazian Safehold','View the final safehold scene.'),
s('lufaise','View the Lufaise ending','Lufaise Meadows','Reach the ending viewpoint trigger for the final story scene.','The viewpoint route needs a field check. The journal may still display Dawn afterwards.'),
s('epilogue','Check the combined-story epilogue requirement','Norg / Jeuno','A later Norg event tied to the combined epilogue advances the journal to The Last Verse. The ring or Promathia victory alone does not advance it.','Apocalypse Nigh requirements, waits and Phoenix journal timing remain unverified.')})
add(850,{s('ending','Story epilogue reached','Vana\'diel','The Last Verse is the ending entry. Related Zilart/CoP epilogue quests are separate records; reaching this entry does not automatically complete every related quest.')})
G['cop:850'].terminal=true
-- Chapter 2 navigation only. Keep the original checklist and journal rules.
do
    local function row(k,id)
        for _,s in ipairs(G[k].steps) do if s.id==id then return s end end
        error('Missing original CoP objective: '..k..'/'..id)
    end
    local k='cop:228'
    local brief=row(k,'brief')
    brief.title='Optional: Speak to Justinius before entering'
    brief.optional=true
    brief.text='You can skip this briefing. The required conversation with Justinius is after the final Ornate Gate scene.'
    local minotaur=row(k,'minotaur')
    minotaur.title='Defeat Minotaur (Lv40 party recommended)'
    minotaur.hint='NM Lv46–48. Below Lv40? Level up first or bring a capable party; do not solo at Lv33.'
    minotaur.text='Recommended readiness: Lv40 with a tank, healer and damage dealers. Phoenix data lists the Minotaur at Lv46–48. The Aqueducts are a Lv40-era zone (actual cap depends on server configuration); lower-level players can enter, but are not ready to solo this fight. Bring Sneak/Invisibility, Holy Water and a return method. Enter by the lower-floor Sewer Entrance in Tavnazian Safehold. On Aqueducts map 2, reach J-3/J-2. Get everyone ready before pulling: it can draw in alliance members and immediately use a TP move. Get your own credit for the kill; this is not the mission clear.'
    minotaur.warning='Turn away when the Minotaur readies Mortal Ray, a Doom gaze attack. Carry Holy Water as a backup if Doom lands.'
    local ladder=row(k,'ladder')
    ladder.title='Finish the Wooden Ladder scene at E-8'
    ladder.text='If you already received kill credit, resume here; leaving the Aqueducts does not by itself reset the kill. Pass the Iron Gate at G-8 (world x−71,z60). If closed, trade one Bronze Key, or a Skeleton Key as main-job THF. Use the lower west Wooden Ladder at E-8 (world x−159,z60), not its east-side counterpart. Stand next to it, finish the mission scene, then examine it again to climb.'
    ladder.warning='Main-job THF only for lockpicking; /THF does not count. If you climb without a story scene, recheck your defeat credit and the west ladder.'
    local ornate=row(k,'ornate')
    ornate.title='Solve the F-8 lamp puzzle; finish second Ornate Gate scene'
    ornate.hint='Day pairs: Fire/Ice; Ice/Wind; Wind/Earth; Earth/Thunder; Thunder/Water; Water/Fire; Light/Dark on Lightsday or Darksday.'
    ornate.text='After climbing, take the north corridor to the bookshelf room at F-7. Examine the southwest ??? to open the south door into the F-8 lamp passage. Skip the east ???; it leads to a one-way room. On the west wall, the lamps run north to south: Dark, Light, Thunder, Ice, Wind, Water, Earth, Fire. Two players can each take one lamp and light them together. If solo, light the second lamp while the first is still lit (about 7 seconds), then cross the west passage while it stays open (about 15 seconds). Use the farther-west Ornate Gate (world x−99,z60) and finish the scene; opening the passage or using the first gate does not count.'
    ornate.warning='Use the current Vana’diel weekday: Firesday Fire + Ice; Iceday Ice + Wind; Windsday Wind + Earth; Earthsday Earth + Thunder; Lightningday Thunder + Water; Watersday Water + Fire; Lightsday or Darksday Light + Dark.'
    row(k,'report').text='After the second Ornate Gate scene, speak to Justinius upstairs at J-6 in Tavnazian Safehold and finish the cutscene. The next mission is An Eternal Melody.'

    k='cop:248'
    local gate=row(k,'gate')
    gate.title='Use the Riverne Dilapidated Gate at F-7'
    gate.text='Finish the scene at the Misareaux Coast gate at F-7, not the I-11 gate from 2-4. Continue to the Spatial Displacement near world x−540,z360 and choose Riverne Site #A01. Each player on this mission must finish their own A01 arrival scene; the #B01 approach cannot enter the Ancient Vows story fight.'
    local riverne=row(k,'riverne')
    riverne.text='Bring at least two Giant Scales for the group. From the #A01 entrance take the regular Spatial Displacement. Trade one Giant Scale to the first Unstable Displacement near world x497,z−860, then use the opening. Repeat at the second, near x333,z−814. Gather everyone before each trade: the opening is shared but temporary. If someone misses it, regroup and use another scale. Continue through the regular Spatial Displacements and accept the final one into Monarch Linn.'
    riverne.warning='Two separate unstable gates, one scale per opening. A level 40 restriction in Riverne itself depends on the server’s area-cap setting; it is separate from the battlefield.'
    local battle=row(k,'battle')
    battle.text='From the standard #A01 approach, pass the return portal and use the farther Spatial Displacement in Monarch Linn near x−39,z−540. Choose Ancient Vows. Defeat all three Mammets (up to six players, 30 minutes) and finish the victory exit scene. This advances to The Call of the Wyrmking and sends you to South Gustaberg.'
    battle.warning='Prepare for the level 40 era battlefield; check the restriction in game rather than assuming it from Riverne’s area cap.'
end
-- Chapter 3 walkthrough only. Keep the original objectives and journal rules.
do
    local function row(k,id)
        for _,s in ipairs(G[k].steps) do if s.id==id then return s end end
        error('Missing original CoP objective: '..k..'/'..id)
    end
    local k='cop:325'
    row(k,'sandy_brief').text='Zone into Northern San d’Oria and finish your branch arrival scene. If you are already in the zone and have not seen it, leave and re-enter. After the scene speak to Arnau at the cathedral, then Chasalvige.'
    local guilloud=row(k,'guilloud')
    guilloud.text='Take the northwestern Jugner Forest entrance to Carpenters’ Landing, near world x−539,z341, not the eastern tunnel. Find Guilloud near world x−124,z−469 and speak to him to spawn Overgrown Ivy. Get your own defeat credit, then speak to Guilloud again and finish the scene before leaving Carpenters’ Landing.'
    guilloud.warning=nil
    row(k,'windy_brief').text='Zone into Windurst Waters and finish your branch arrival scene before speaking to Ohbiru-Dohbiru at the Rhinostery. If you are already there and have not seen it, leave and re-enter. Visit Yoran-Oran in Walls, then Kyume-Romeh and Honoi-Gomoi in Waters for the Cracked Mimeo Mirror. Return to Yoran-Oran and finish the scene that takes the Mirror before heading to Attohwa.'
    row(k,'sand').text='After Yoran-Oran takes the Mirror, stand very close to Loose Sand in Attohwa Chasm near world x479,z42 and examine it to spawn Lioumere. Fight just away from the sand; it can run back and heal at its spawn. After your own defeat credit, examine the same Loose Sand again to get the Mimeo Jewel.'
    local climb=row(k,'climb')
    climb.text='The Jewel lasts 30 real minutes from pickup and breaks if you leave Attohwa Chasm. Start the scene at the Cradle of Rebirth near world x320,z−16 while you still have the Jewel, then finish the scene to receive all three Mimeo Feathers. If the Jewel breaks or expires, re-examine the same Loose Sand. You do not have to refight Lioumere if your defeat credit was recorded.'
    climb.warning='Scout the mountain route before taking the Jewel if needed. This checklist does not start or measure the game’s timer.'
    row(k,'windy_finish').text='Speak to Yoran-Oran in Walls with the three Mimeo Feathers; his scene takes them. Then speak to Yujuju in Port, Tosuka-Porika in Waters and Yoran-Oran in Walls again to complete the Windurst path.'

    k='cop:350'
    row(k,'jeuno').text='Enter Lower Jeuno and finish the required arrival scene. If you are already in Lower Jeuno and have not seen it, leave and re-enter. Cid’s extra conversation in Metalworks is optional.'
    row(k,'door').text='After the arrival scene, examine Door: Neptune’s Spire in Lower Jeuno near world x35,z−15 and finish its story scene. This starts Darkness Named.'

    k='cop:358'
    row(k,'doctor').text='Speak to Monberaux at the Upper Jeuno infirmary and finish the scene in which he takes the Mysterious Amulet. Then go to the Neptune’s Spire in Lower Jeuno.'
    row(k,'ghebi').text='Speak to Ghebi Damomohe and finish her request for a chip before trading. The chip trade does not substitute for this conversation.'
    local pass=row(k,'pass')
    pass.text='Trade exactly one Carmine Chip, Cyan Chip, or Gray Chip to Ghebi, by itself. Finish the scene and check that you received the Pso’Xja Pass. If you need a chip, ordinary Diremites in Pso’Xja can drop a Gray Chip.'
    pass.warning=nil
    local maw=row(k,'maw')
    maw.text='Enter the Pso’Xja tower at Beaucedine Glacier H-8. Use the colored passages in order: red, black, red, black. Take the elevator down after the last black passage. Use the Pso’Xja Pass at the Stone Gate, enter the Shrouded Maw and finish the arrival scene.'
    maw.warning='The H-8 tower can apply a level 40 area cap if enabled. Check your in-game restriction; the battlefield has a separate cap.'
    local battle=row(k,'battle')
    battle.text='Use the Memento Circle and choose Darkness Named, not Waking Dreams. Defeat Diabolos and finish the victory exit scene. The published battlefield is for up to six players and has a 30-minute limit.'
    battle.warning='Prepare for the level 40 era battlefield and check the entry restriction. Nightmare applies sleep and Bio; damage will not wake allies, so have someone ready to wake them with cures.'
    row(k,'report').text='After the victory exit scene, return to Monberaux in the Upper Jeuno infirmary and finish his report. The next mission is Sheltering Doubt.'
end
-- CoP 4-2, 4-3 and 5-1: route copy only. Preserve checkpoint IDs and proofs.
do
    local function row(k,id)
        for _,s in ipairs(G[k].steps) do if s.id==id then return s end end
        error('Missing original CoP objective: '..k..'/'..id)
    end
    local k='cop:418'
    row(k,'riverne').text='Use the Riverne-facing Dilapidated Gate in western Misareaux Coast near world x−259,z276. On the first visit, finish the scene and choose Yes to enter Riverne Site #B01. To return later, use the Coast Spatial Displacement near x−540,z360 and select #B01, not #A01.'
    local linn=row(k,'linn')
    linn.text='Bring one Giant Scale for the group on the normal #B01 route. Gather at the Unstable Displacement near world x−18,z776 before trading one scale to open it; everyone crosses while it is open. If it closes before everyone crosses, regroup and bring another scale. Use the final regular Spatial Displacement near x−537,z500 to enter Monarch Linn.'
    linn.warning='Riverne #B01 may have a level 50 area cap when enabled. The area and battlefield restrictions are separate.'
    local battle=row(k,'battle')
    battle.title='Win The Savage'
    battle.text='In Monarch Linn use the farther Spatial Displacement near world x−39,z−540 and select The Savage. Fight Ouryu until it yields below 30% HP; it does not need to die. Finish the victory exit scene. Up to six players, with a 30-minute limit.'
    battle.warning='Prepare for the level 50 era battlefield and check the restriction in game. Optional Mistmelt: start Fly High with Ferchinne in Tavnazian Safehold and trade two Hippogryph Tailfeathers for one Mistmelt. Target airborne Ouryu from within 10 yalms to force it down.'
    row(k,'report').text='After the victory exit scene, finish Justinius’s report in Tavnazian Safehold. Look for The Secrets of Worship in your own mission journal.'

    k='cop:428'
    row(k,'gate').text='After the Walnut Door scene, examine the Iron Gate in Misareaux Coast near world x53,z740. Accept the entry prompt and enter Sacrarium.'
    local reliquiarium=row(k,'reliquiarium')
    reliquiarium.text='At the shared door near world x100,z52, a Temple Knight Key holder can examine either keyhole to open it without the two crest keys. Otherwise have two players ready. The Coral Crest Key holder trades to the Small Keyhole and keeps the scene open; while it is open the Sealion Crest Key holder trades to the Large Keyhole. When the door opens, the Coral holder finishes the scene and both cross before it shuts (about 15 seconds). Then reach the separate mission Wooden Gate near x45.5,z10. Examine it from the east side and finish the initial scene before looking for the Professor.'
    reliquiarium.warning='Fomor can drop the Coral Crest Key; Keremet can drop the Sealion Crest Key. The Coral key is consumed when its scene ends, even if the other trade is missed. The Sealion key is retained. If the door did not open, regroup with another Coral key and retry together.'
    row(k,'professor').text='After the initial Wooden Gate scene, look for the Professor among the classroom ??? targets. Get your own defeat credit on Old Professor Mariselle, then re-examine the same ??? before leaving Sacrarium for the Reliquiarium Key.'
    row(k,'ending').text='Bring the Reliquiarium Key back to the same Wooden Gate near x45.5,z10. Use it from the east side again and finish the scene to advance to Slanderous Utterings.'

    k='cop:448'
    row(k,'bastok').text='Enter Port Bastok and finish the required arrival scene before going to Metalworks. If you are already in port and have not seen it, leave and re-enter. Then speak to Cid and finish his briefing.'
    local tower=row(k,'tower')
    tower.text='Use the northwestern Beaucedine Glacier tower at F-7, not the H-8 Darkness Named entrance. Finish your own Pso’Xja entry scene. Examine the upper Stone Door near world x−330,z318 to spawn Nunyunuwi. Get your own defeat credit, then examine that same Stone Door again to pass.'
    tower.warning='If the entry scene did not play, verify you used F-7 after finishing both the Port Bastok scene and Cid’s briefing. Do not count zoning alone as the story scene.'
    local vahzl=row(k,'vahzl')
    vahzl.title='Use the lower Stone Door and enter Promyvion-Vahzl'
    vahzl.text='After passing the first Stone Door, take the lift down. Examine the lower Stone Door near world x−380,z331, not an Iron Grate. Choose Yes at the prompt, enter Promyvion-Vahzl and finish your own arrival scene. The lower door alone does not complete the mission.'
end
-- Vahzl plus two Three Paths branches: walkthrough only, no new proof.
do
    local function row(k,id)
        for _,s in ipairs(G[k].steps) do if s.id==id then return s end end
        error('Missing original CoP objective: '..k..'/'..id)
    end
    local k='cop:518'
    local first=row(k,'propagator')
    first.text='Move up through active Memory Streams. Not every Memory Receptacle opens one, so keep the group ready to use an opened stream. At the first Memory Flux near world x180,z−60, examine it to spawn Propagator and get your own defeat credit. Re-examine the same Flux and finish your own rescue scene.'
    first.warning='An opened stream lasts about three real minutes. If returning through the lower Pso’Xja Stone Door, floor choices depend on the Flux scenes you finished, not just the fights. Use your own available floor options to regroup.'
    row(k,'solicitor').text='At the Memory Flux near world x420,z140, examine it to spawn Solicitor and get your own defeat credit. Re-examine the same Flux and finish your own rescue scene before leaving this floor.'
    row(k,'ponderer').text='At the Memory Flux near world x−340,z140, examine it to spawn Ponderer and get your own defeat credit. Re-examine the same Flux and finish your own rescue scene. The Spire requires all three of your own Flux scenes; someone else finishing does not count for you.'
    local battle=row(k,'battle')
    battle.text='After all three Flux scenes, enter the Spire through the exit near world x−140,z−60. Finish your Spire arrival scene, then examine the Web of Recollections and choose Desires of Emptiness. Agree who will control the next boss when it joins. The cycle is Agonizer → Cumulator → Procreator → Agonizer; the next one can join once the active one falls below 20% HP. Finish the current target while someone handles the overlap; defeat all three.'
    battle.warning='Prepare for the level 50 era battlefield and check the restriction in game. The cycle is not a required first target.'
    row(k,'glacier').text='Finish the victory exit scene. Players advancing this mission are sent to Beaucedine Glacier; helpers who already cleared may stay behind. Finish your own separate arrival scene in Beaucedine before leaving.'
    row(k,'cid').text='After the Beaucedine arrival scene, finish Cid’s report in Metalworks. Check that your own journal advances to Three Paths.'

    k='cop:530'
    local l_battle=row(k,'l_battle')
    l_battle.text='Finish your own Oldton arrival scene before going to Mine Shaft #2716. An optional route is to trade one Snow Lily to Tarnotik in Oldton and finish his transport scene. Each traveler using him needs one lily per trip. At the Shaft Entrance in Mine Shaft #2716, choose A Century of Hardship, win and finish your victory exit scene.'
    l_battle.warning='Prepare for the level 60 era battlefield and check the restriction in game. Snow Lily pays only for transport; it does not replace the Gold Key or complete the mission.'
    row(k,'l_cid').text='After the victory exit scene, finish your first report to Cid in Metalworks. Do this before returning to Mine Shaft #2716 with the Gold Key.'
    local l_key=row(k,'l_key')
    l_key.text='After the first Cid report, return to the same Shaft Entrance in Mine Shaft #2716. Trade one Gold Key alone and finish the mission scene. Then report to Cid a second time to finish Louverance’s path. If you use Tarnotik again to reach the shaft, bring another Snow Lily for each traveler using him.'
    l_key.warning='Goblin Firemen and Goblin Foremen in Newton Movalpolos can drop a Gold Key. Tarnotik’s ordinary dialogue is optional.'
    local u_headwind=row(k,'u_headwind')
    u_headwind.text='After finishing Yoran-Oran’s scene, take the Attohwa Chasm exit near world x−191,z337 into Boneyard Gully. Use the Dark Miasma near world x−619,z506 and choose Head Wind. Agree on a focus target, defeat all three Shikarees and finish your victory exit scene before heading to the Snoll fight.'
    u_headwind.warning='Prepare for the level 50 era battlefield and check the restriction in game. The three Shikarees are the victory targets, not their pets.'
    local u_flames=row(k,'u_flames')
    u_flames.text='After the Head Wind victory exit scene, enter Bearclaw Pinnacle via the Uleguerand Range entrance near world x360,z−60. Use the Wind Pillar near world x−720,z−440 and choose Flames for the Dead. Plan your strongest damage before engaging Snoll Tzar: defeat it before it explodes, then finish your victory exit scene before reporting to Cid.'
    u_flames.warning='Prepare for the level 60 era battlefield and check the restriction in game. Optional Shu’Meyo Salt: start Bombs Away with Buffalostalker Dodzbraz and trade two Cluster Cores for a chunk with room in Inventory. Once engaged, use it on Snoll Tzar from within 10 yalms; a successful use delays its next growth phase by 20 seconds. Do not wait for the explosion to start.'
end
-- Airship and ring recovery walkthrough only: preserve original checkpoints.
do
    local function row(k,id)
        for _,s in ipairs(G[k].steps) do if s.id==id then return s end end
        error('Missing original CoP objective: '..k..'/'..id)
    end
    local k='cop:638'
    row(k,'gate').text='After Cid’s briefing, go to the lower Sealion’s Den entrance in Tavnazian Safehold near world x0,z−42. Enter and finish your own Den arrival scene before examining the Iron Gate near world x612,z770. Finish its briefing, then use the gate to select One to be Feared. If it does not offer the mission, verify Cid’s briefing and re-enter the Den for the arrival scene. Talking to Sueleen is optional.'
    local battle=row(k,'battle')
    battle.text='Mammets, Omega and Ultima share one 45-minute clock; it does not reset between stages. After each of the first two wins, living players and their pets return with full HP/MP and zero TP. Raise anyone still KO’d, regroup and rebuff within the time left. Use the Airship Door to continue to the next stage, not Leave. After defeating Ultima, finish the victory exit and your separate Sealion’s Den aftermath. If the aftermath is still pending after a recorded win, re-enter the Den.'
    battle.warning='Prepare for the level 60 era battlefield and check the restriction in game. Optional CCB Polymer Pump: after Cid’s briefing, speak to Ghebi Damomohe in Lower Jeuno to start Chips. Trade one Carmine, one Cyan and one Gray Chip together to Cid with a free slot and no pump already held. Use it on Omega or Ultima in this fight for up to 60 seconds of Amnesia. Do not overlap pumps on a target already under Amnesia. The checklist does not run a battle timer.'

    k='cop:648'
    local ring=row(k,'ring')
    ring.text='Keep one free Inventory slot before One to be Feared sends you to Lufaise Meadows. Finish your own Lufaise arrival scene and check that you received the Ducal Guard’s Ring. If your bag was full, free a slot and examine the recovery ??? near the arrival spot at world x393,z−78 while Chains and Bonds is still current. Finish that scene and verify the ring before doing the three closure scenes.'
    ring.warning='If the ring was set aside, zoning back in does not collect it. Advancing the mission does not prove you received the ring.'
    row(k,'safehold').text='After verifying the ring, enter Tavnazian Safehold and finish its separate arrival scene. This is not one of the three scenes that close the mission.'
    row(k,'den').text='Zone into Sealion’s Den from Tavnazian Safehold’s lower exit near world x0,z−42 and finish your own arrival scene. You do not use the Iron Gate from the airship fight. The Walnut Door, Sewer Entrance and Den arrival are all required and can be completed in any order.'
end
-- CoP 7-3 and 7-4 navigation only. Preserve proof and wait semantics.
do
    local function row(k,id)
        for _,s in ipairs(G[k].steps) do if s.id==id then return s end end
        error('Missing original CoP objective: '..k..'/'..id)
    end
    local k='cop:728'
    row(k,'shaft').text='Return to the same Shaft Entrance used for Louverance in Mine Shaft #2716, near world x−54.5,z−580. One option is to trade one Snow Lily alone to Tarnotik in Oldton Movalpolos, then finish his transport scene. Each traveler using Tarnotik needs their own lily. Examine the Shaft Entrance and finish the investigation scene. Do not trade a Gold Key or enter another Century of Hardship battle for this step.'

    k='cop:738'
    local bog=row(k,'boggelmann')
    bog.text='In Misareaux Coast, examine the farther-west of the two Storage Compartments with the same name, near world x−312.52,z187.22. Get your own credit for Boggelmann’s defeat, then re-examine that same compartment and finish your scene for the Vessel of Light.'
    bog.warning='Do the three encounters in any order. You can fight with your group, but stay in the zone for the fights and finish your own follow-up scenes.'
    local crypt=row(k,'cryptonberries')
    crypt.text='Use the eastern Jugner Forest entrance to Carpenters’ Landing, near world x344,z8, not the northwestern route used for Guilloud. Examine the ??? near world x120.6,z−390.1 to spawn the Executor first. Start with a light damaging attack to get its attention, then wait for all three Assassins to appear before using heavy damage. Get your own credit for all four defeats with your group. Re-examine the same ??? and finish your scene before leaving the zone.'
    crypt.warning='The first interaction does not spawn the Assassins. If your follow-up is missing, check that all four were defeated with you eligible. Once none are still up, examine the ??? to retry.'
    row(k,'dalham').text='Examine the mission ??? near world x100,z941 in Bibiki Bay. Use non-Water damage: Dalham absorbs Water. After your own defeat credit, re-examine the same ??? and finish your own scene before leaving.'
    row(k,'cid').text='After finishing your own three encounter follow-up scenes, report to Cid in Metalworks. Finish his scene to receive the Letters from Ulmia and Prishe.'
    row(k,'sueleen').text='With the Letters from Ulmia and Prishe, speak to Sueleen by the Iron Gate in Sealion’s Den. It is her conversation, not the gate interaction, that advances your mission to The Warrior’s Path.'
end
-- Late CoP walkthrough only. Preserve checkpoints, waits and owned proof.
do
    local function row(k,id)
        for _,s in ipairs(G[k].steps) do if s.id==id then return s end end
        error('Missing original CoP objective: '..k..'/'..id)
    end
    local k='cop:828'
    local race=row(k,'race')
    race.text='Finish the first scene at a fourth-floor Ebon Panel. Then examine your own race’s panel within 1.8 yalms and accept its light: Hume/Vahzl, Elvaan/Mea, Tarutaru/Holla, Mithra/Dem, Galka/Al’Taieu.'
    race.warning=nil
    local brands=row(k,'brands')
    brands.text='Use the central elevator’s Brand floor. Examine the north Particle Gate near world x−420,z−280 for the Brand of Dawn and the south one near x−420,z−560 for the Brand of Twilight. Accept each prompt, then return to the elevator.'
    brands.warning=nil
    local battle=row(k,'battle')
    battle.text='Take the central elevator to the top. Examine the Particle Gate near world x420,z400 and finish the briefing. Re-examine it and choose When Angels Fall. Defeat the four Ix’zdei pots, then finish the victory exit scene.'
    battle.warning='Prepare for the level 75 era battlefield and check its restriction in game.'
    local after=row(k,'after')
    after.title='Examine the Luminous Convergence'
    after.text='After the victory exit, cross the now-empty battlefield room to the Luminous Convergence near world x420,z520. Examine it and finish the scene. The Particle Gate at the entrance is not the post-battle target.'
    after.warning=nil
    row(k,'return').text='After the Luminous Convergence scene, zone into Al’Taieu and finish your own arrival scene. The scene returns Prishe’s amulet automatically and advances to Dawn.'

    k='cop:840'
    row(k,'paradox').text='In the Garden of Ru’Hmet, use the Cermet Portal near world x−420,z360 to reach the main elevator; take the first-floor descent to Empyreal Paradox. Finish the briefing at the Transcendental Radiance near world x540,z−598, then examine it again to enter Dawn.'
    local prom=row(k,'promathia')
    prom.text='Defeat both forms of Promathia on one 30-minute clock and keep Selh’teus alive. Finish the victory exit, then both aftermath scenes in Empyreal Paradox. The first moves you within the zone. The second gives the Tear of Altana, sends you to Al’Taieu and starts the real wait. If interrupted, return to Empyreal Paradox for the pending scene. Check this step only after you get the Tear.'
    prom.warning='Prepare for the level 75 era battlefield and check the restriction in game. The fight or first aftermath alone does not start the wait.'
    row(k,'midnight').text='From the second aftermath and Tear of Altana, wait until the next real 00:00 Japan time (15:00 UTC), then finish your own five epilogue branches in any order. Use a fresh clock estimate only after a fresh Tear. If you received it earlier, try a branch or enter known remaining time instead of starting a fresh estimate.'
    local louv=row(k,'louverance')
    louv.text='After the wait, speak to Hinaree in Southern San d’Oria. Enter Uleguerand Range and finish its scene, then return to Southern San d’Oria and walk into the manor approach near world x−275,z98 for the final scene. Re-entering the city alone is not enough.'
    louv.warning=nil
    row(k,'chebukkis').text='Speak to Chipmy-Popmy in Port Windurst, then examine the Warmachine on Purgonorgo Isle in Bibiki Bay near world x−345,z−977. Keep a free Inventory slot. If the drop could not fit, make room and re-examine the Warmachine before moving on to the palace scene.'
    local ring=row(k,'ring')
    ring.title='View the Marble Bridge scene; ring optional'
    ring.text='Examine the Marble Bridge door in Upper Jeuno for the required story scene. Re-examine it if you want to choose Rajas, Sattva or Tamas Ring; leave a free Inventory slot. Deferring the ring or failing to receive it does not prevent the Walnut Door scene.'
    local lufaise=row(k,'lufaise')
    lufaise.text='After the Walnut Door scene, walk into the viewpoint at Blueblade Fell in Lufaise Meadows near world x199,z337 and finish your own scene. Dawn stays current afterward; this scene opens the way to Storms of Fate.'
    lufaise.warning=nil
    local epi=row(k,'epilogue')
    epi.text='After the Blueblade Fell scene, go back to the Ru’Lude Gardens palace approach and accept Storms of Fate while Dawn is still current. Look up Storms of Fate in Quests and continue the separate story quest line. Much later, during Apocalypse Nigh, finish a valid reward choice with Gilgamesh in Norg to advance Dawn to The Last Verse.'
    epi.warning='Leave room for the Apocalypse Nigh earring. The mission can close even if the earring is not delivered; verify the quest and item separately.'
end
return G
