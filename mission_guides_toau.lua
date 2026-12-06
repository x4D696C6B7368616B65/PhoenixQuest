-- Authored route checkpoints. Provenance and open checks are kept in notes/.
local G={}
local whitegate='Aht Urhgan Whitegate'
local naja_reception=whitegate..' (I-10) | Naja, upstairs reception'
local function s(id,title,zone,text,warning)
    return {id=id,title=title,zone=zone,text=text,warning=warning}
end
local function add(id,steps,checks)
    G['toau:'..id]={steps=steps,checks=checks}
end
local function naja(text)
    return s('naja','Return to Naja Salaheem',naja_reception,text or "Approach Salaheem's Sentinels and speak to Naja. Finish the mission cutscene before leaving.")
end
local function wait(kind)
    if kind=='jst' then
        return s('wait','Zone and wait until Japanese midnight',whitegate,'Leave the area after the preceding scene and wait until the next 00:00 Japan time (15:00 UTC). Return afterward; this is a real-world reset, not a Vana\'diel day.')
    end
    return s('wait','Zone and wait for the next Vana\'diel day',whitegate,'After the preceding scene, leave and re-enter the area. Wait until the next in-game 00:00 before continuing; you may return before midnight and wait inside. A full Vana\'diel day is 57m36s.')
end
add(0,{
    s('permit','Have the Boarding Permit',"Lower Jeuno (J-8) | Faursel, inside the Tenshodo / Neptune's Spire",'Finish The Road to Aht Urhgan with Faursel if you do not already have the Boarding Permit. Having the permit alone does not complete this mission.'),
    s('ferry','Reach Aht Urhgan Whitegate',whitegate,'Reach Aht Urhgan Whitegate with the Boarding Permit. From Mhaura, board the Aht Urhgan service; the Selbina service is a different route. If already in Whitegate, continue to Naja.'),
    s('arrival','Approach Salaheem\'s Sentinels',naja_reception,'Go to Salaheem\'s Sentinels at (I-10) and walk up onto Naja Salaheem\'s reception platform. Finish the introduction. The Supplies Package is granted if missing; an already-owned package is retained. The journal then advances to Immortal Sentries. Merely entering Whitegate does not finish this scene.'),
})
add(1,{
    s('deliver','Deliver the Supplies Package to one Immortal','Aht Urhgan staging points','Deliver to ONE Immortal. Azouph Isle route: Whitegate (I-5) ferry → Nashmau north exit → Caedarva Mire Heavy Iron Gate (K-9) → Nareema. Accept the handover to exchange the Supplies Package for 150 Imperial Standing.\nAlternatives: Nahshib (Dvucca Isle), Daswil (Mamool Ja), Waudeen (Halvung), or Meyaada (Ilrusi Atoll).\nBring Sneak/Invisibility; check nearby enemies.'),
    s('return','Return to Naja Salaheem',naja_reception,'After the package handover, return to Salaheem\'s Sentinels in Whitegate (I-10) and speak to Naja Salaheem. Finish the registration scene. The PSC Wildcat Badge is granted if missing; an already-owned badge is retained. The journal then advances to President Salaheem. Opening Naja\'s dialogue alone does not complete registration. Before leaving the staging point, you may check its Runic Portal for available return travel; that check is not required for registration.'),
},{'Outdoor route and enemy safety are not field-tested.'})
add(2,{
    s('naja','Hear the Mog Locker explanation',naja_reception,'Speak to Naja → finish the Mog Locker explanation. This is the first conversation, not the later Raillefal scene.'),
    s('wait',"Check Naja's readiness",naja_reception,'Talk to Naja. After her explanation, leave Whitegate and return if you have not already. Already made that trip? Record it below. If a JP-midnight wait is required, use the recorded timer and check again after it expires.'),
    s('raillefal','Finish the second Naja conversation',naja_reception,'Finish the Naja/Raillefal scene → confirm Knight of Gold in the journal. An Assault assignment from Rytaal is not required.'),
},{'Area change required; JST midnight may also apply (server timing unconfirmed). Timers are reminders only. No Rytaal level-50 Assault access or Mog Locker lease required.'})
add(3,{
    s('cacaroon','Pay Cacaroon for information',"Aht Urhgan Whitegate (G-11) | Cacaroon",'Agree → trade exactly 1,000 gil OR one Imperial Bronze Piece → finish the payment scene. Declined? Speak again. Do not trade both alternatives.'),
    s('temple','Finish the Walahra Temple scene',whitegate,'After payment, enter the Walahra Temple approach → finish its scene → continue to the teahouse. Nadeey dialogue does not replace this walk-in scene.'),
    s('teahouse',"Finish the teahouse scene and receive Raillefal's Letter", "Aht Urhgan Whitegate (K-12) | Shaharat Teahouse",'Enter the teahouse approach → follow the dialogue topics → finish the scene and receive Raillefal\'s Letter. Confirm Confessions of Royalty in the journal.'),
})
add(4,{
    s('halver',"Deliver Raillefal's Letter to Halver", "Chateau d'Oraguille (I-9) | Halver",'Bring Raillefal\'s Letter; use ONE route.\nNormal access: enter the Chateau → speak to Halver → agree to hand over the letter.\nEntrance blocked: speak to Guilerme in Northern San d\'Oria → accept special entry → finish the automatic scene → return outside.\nConfirm Easterly Winds. No extra Halver conversation is needed after the automatic scene.'),
})
local easterly_wait=s('wait','Wait only if the palace scene is blocked',"Ru'Lude Gardens | Ducal Palace approach",'Try the Ru\'Lude palace approach first. If your route/server blocks the scene until JST midnight, retry after the next 00:00 Japan time (15:00 UTC). No return to Whitegate is needed. This optional reminder does not block the palace objective.')
easterly_wait.optional=true
add(5,{easterly_wait,s('palace','Approach the palace in Ru\'Lude Gardens',"Ru'Lude Gardens",'Approach the Ducal Palace entrance → finish the scene. No trade is required. If blocked, see the conditional wait.\nOptional 10 Imperial Bronze Pieces: leave inventory room; if full, free space → retry the approach to finish.')})
G['toau:5'].steps[2].wait_step='wait' -- Keep conditional clock controls reachable without blocking the palace.
add(6,{naja("After Jeuno, finish the Shaharat Teahouse approach scene in Whitegate (K-12). Keep at least one inventory slot free for Raillefal's Note and the Imperial Silver Piece; if full, free space and retry. Keep room for the final report reward too. Then speak to Naja: finish her separate report, hand over the note and advance to A Mercenary Life.")})
add(7,{
    s('wait','Leave Whitegate and return',naja_reception,
      "After finishing Westerly Winds, leave Whitegate, return and try Naja's reception platform right away. The reviewed base mission only requires the zone change.",
      "If the live mission explicitly requires a real-world reset, use the conditional Japanese-midnight estimate (15:00 UTC). Do not start a clock just because you spoke to Naja."),
    s('report','Finish the reception-platform scene',naja_reception,
      "Walk onto the first reception platform, choose both conversation topics and finish the A Mercenary Life scene. Speaking to Naja by herself is not the approach trigger. Check for Undersea Scouting in the journal."),
},{'Try the platform after zoning before waiting. The optional clock estimates next Japanese midnight (15:00 UTC) only if your server actually requires it.'})
add(8,{
    s('ruins','Finish the Alzadaal scouting scene','Alzadaal Undersea Ruins',
      "Go through Al Zahbi to Bhaflau Thickets and find Kamih Mapokhalam at F-6. Trade exactly one Imperial Silver Piece for this entrance. If you have the Captain Wildcat Badge or Remnants Permit, speak to her instead of paying.\n"
      .."From her entrance, walk east on Alzadaal map 7 toward the Gilded Doors. No porter is needed for this direct route. Finish the approach scene, verify Astral Compass in Key Items and check that Astral Waves is current.",
      "For the optional Map of Alzadaal Ruins, trade three Imperial Mythril Pieces separately. This is not the entry fee. Your exact route, fee and current compass possession are not inferred from a checkmark."),
})
add(9,{
    naja("After the Alzadaal scene, return to Salaheem's Sentinels at Whitegate I-10 and speak to Naja. Finish her Astral Waves report. The next mission's Vana-day clock and zone requirement begin after this report, not after entering Alzadaal."),
})
add(10,{wait('vana'),
    s('naja','Approach Salaheem’s Sentinels first platform',whitegate..' | Salaheem’s Sentinels, first platform',
      "After the Astral Waves report, leave and re-enter Whitegate and let the next in-game day begin. Either order is fine. At I-10, walk onto the first reception platform and finish Imperial Schemes. Talking to Naja does not replace the approach scene. Verify Royal Puppeteer is current."),
})
-- Keep the initial conversation separate from the trade and its follow-up scene.
add(11,{
    s('pyopyoroon','Speak to Pyopyoroon','Nashmau',
      "From Whitegate, take the Nashmau ferry at I-5 if needed. In Nashmau find Pyopyoroon at H-7 and finish the initial conversation. It unlocks the trade; it does not award the Vial of Spectral Scent."),
    s('spectral_scent','Receive the Vial of Spectral Scent','Nashmau',
      "After the first scene, trade exactly one Vial of Jody's Acid (item 2307) by itself to Pyopyoroon at H-7. Finish the trade scene, check for the Vial of Spectral Scent and confirm Lost Kingdom is current."),
})
add(12,{
    s('headstone','Finish the headstone introduction','Caedarva Mire',
      "With the Vial of Spectral Scent, take the west exit out of Nashmau into Caedarva Mire. In the graveyard at E-10, examine Jazaraat's Headstone and finish its introduction. Stop after this first scene if the group is not ready to fight.",
      'Examining the headstone again can spawn Jazaraat and draw immediate aggro. Prepare the group before the second interaction.'),
    s('jazaraat','Defeat Jazaraat, then recheck the headstone','Caedarva Mire',
      "After the introduction, examine the same headstone again to spawn Jazaraat. Once your character has fight credit, examine it a third time and finish the scene. Your scent is exchanged for the Ephramadian Gold Coin; verify the coin in Key Items and that The Dolphin Crest is current.",
      "If your coin is missing later, recheck this headstone after Lost Kingdom is complete. The replacement does not require another fight."),
})
add(13,{
    naja("With The Dolphin Crest current, return to Naja at Whitegate I-10 and speak to her about the headstone. Finish her report and confirm The Black Coffin before travelling to the Cutter. Her later Black Coffin reminder is not another required report."),
})
add(14,{
    s('ship','Reach the Cutter and finish its approach scene','Arrapago Reef',
      "If you have unlocked Dvucca Isle and can use the Whitegate Runic Portal, take it to its staging point (Caedarva Mire map 2, I-9). Otherwise leave Nashmau to the west, visit Nasheefa at E-11 and trade one Imperial Silver Piece, or speak to her if you have the Captain Wildcat Badge or Remnants Permit. Follow the passage to the right-hand porter, then exit to Dvucca Isle near Nuimahn (I-10).\n"
      .."On Dvucca, use the western Arrapago Reef entrance around the F-9/G-9 border. Continue north to the Cutter at H-8 on Reef map 5. If The Black Coffin is current and you have not finished its introduction, approach with your Ephramadian Gold Coin and finish that scene before examining the Cutter.",
      'Dvucca travel is a manual route. Bring Sneak and Invisible as needed; use the route to Reef map 5, not the nearer Corsair/Puppetmaster ship on map 1.'),
    s('fight','Win The Black Coffin','The Ashu Talif',
      "Examine the Cutter and choose The Black Coffin. The registering player must be on this exact mission; helpers must be on The Black Coffin or a later mission. Everyone entering needs their own Ephramadian Gold Coin, which is consumed on registration.\n"
      .."Gessho joins you. Clear the first wave of five crew. In wave two, reduce the captain to 20% HP or below to force surrender. He cannot be killed, and clearing every add in wave two is not required.",
      'A successful fight is not journal completion yet. Automatic fight catch-up comes after the Reef and Nashmau scenes.'),
    s('aftermath','Watch the Reef and Nashmau follow-up scenes','Arrapago Reef / Nashmau',
      "After the win, exit normally and finish the Reef scene. Let it send you to Nashmau and finish that arrival scene too; only then does the journal advance to Ghosts of the Past. If retrying after your coin was consumed, get a replacement from Jazaraat's Headstone at E-10 before returning to the Cutter."),
})
add(15,{
    naja("With Ghosts of the Past current, speak to Naja at Whitegate I-10 and finish the dress-up discussion. You do not need an approved outfit for this conversation. The actual dress gate is in the next mission, Guests of the Empire."),
})
add(16,{
    naja("With Guests of the Empire current, put on approved palace clothing (see the outfit step), then speak to Naja at Whitegate I-10 and finish her approval scene. If she only runs the dress-up discussion, put on the outfit and speak to her again for approval before going to the palace."),
    s('dress',"Wear approved palace clothes and empty both weapon slots",whitegate,
      "Use an approved body piece and equip something on hands, legs and feet. Examples: Brigandine or Brigandine +1 at level 45 on eligible jobs; Holy Breastplate or Divine Breastplate for WHM at level 40. Empty your main and sub slots, including a shield.",
      "Keep the outfit and empty slots until you click Imperial Whitegate. Naja's approval does not replace the palace's equipment recheck."),
    s('audience','Examine Imperial Whitegate',"Aht Urhgan Whitegate (L-8) | Imperial Whitegate",
      "After Naja approves you, examine Imperial Whitegate at L-8 while still correctly equipped. Leave room for one Imperial Mythril Piece. Finish the audience and confirm Passing Glory is current. The next mission's zone/day gate begins when the audience finishes, not when it opens.",
      "If the guard turns you away, recheck the outfit and both empty weapon slots. An audience offer is not a finished scene or the coin reward."),
})
add(17,{
    s('wait','Zone and check after the next Vana’diel day',naja_reception,
      "After the palace audience, leave and re-enter Whitegate once. Let the next in-game day begin, then check Naja. You can return before in-game midnight and wait inside; you do not have to wait a full Vana'diel day.",
      "Try zoning and the next Vana'diel day first. If the scene still will not start, Phoenix Wiki gives Japanese midnight (15:00 UTC) as a fallback. The optional clock estimates that fallback only; it cannot confirm the deployed rule."),
    naja("When ready, speak to Naja at Whitegate I-10 or walk onto Salaheem's Sentinels' second platform. Finish the Passing Glory scene and confirm Sweets for the Soul in the journal. Naja's reminder while you are waiting is not the finishing scene."),
},{'Published Phoenix code requires both a zone change and the next Vana day. The Phoenix Wiki describes a JST reset instead. Live timing has not been confirmed.'})
add(18,{
    s('teahouse','Finish the Shaharat Teahouse approach scene',"Aht Urhgan Whitegate (K-12) | Shaharat Teahouse",
      "With Sweets for the Soul current, go to the Shaharat Teahouse upstairs at K-12. Walk into the approach and finish the scene; check that Teahouse Tumult is current afterward.",
      "Abquhbah's briefing is optional and separate. Speaking to him or hearing Naja's reminder does not finish this mission."),
},{'This walkthrough follows the public Phoenix script; availability beyond Passing Glory is not confirmed on the deployed server.'})
add(19,{
    s('arrival','Finish the Aydeewa entry scene','Aydeewa Subterrane',
      "With Teahouse Tumult current, enter Aydeewa Subterrane and finish the arrival scene. A direct walking route is the Wajaom Woodlands G-7 entrance into Aydeewa map 2. The arrival scene and the later target interaction are separate."),
    s('investigate','Examine the blank investigation point','Aydeewa Subterrane',
      "On Aydeewa map 2, use the D-8 or E-9 connection down to map 5. Find the blank target by the roots near G-8 (world x-299.891, y36.977, z-39.022), examine it and finish the scene. Verify Finders Keepers is current.",
      "If the target does nothing, make sure the Aydeewa entry scene finished and the correct mission is current. Merely reaching the room or opening dialogue is not completion."),
},{'Map directions are for the Wajaom G-7 route. The public Phoenix script and target are available; deployed reachability is not confirmed.'})
local second_platform=whitegate.." (I-10) | Salaheem's Sentinels, second platform"
local navukgo='Navukgo Execution Chamber'
local toau_public={'Walkthrough follows published Phoenix references; deployed mission access and behavior have not been verified.'}
add(20,{
    s('naja','Finish the second-platform scene',second_platform,
      "After Teahouse Tumult, return to Salaheem's Sentinels at Whitegate I-10. Walk onto the second reception platform instead of clicking Naja. Finish Finders Keepers and confirm Shield of Diplomacy is current."),
},toau_public)
add(21,{
    s('arrival','Finish the Navukgo entry scene',navukgo,
      "Use the Mount Zhayolm D-8 entrance. From the Halvung staging point, go through the Gates of Halvung at J-7 (bring someone with the Cast Metal Plate). Take the G-7 cave into Halvung and head west over the lava bridge to the E-7 exit. Back in Mount Zhayolm, head to D-8. Watch for Wamoura on the way.\n"
      .."With Shield of Diplomacy current, finish the scene on entering the chamber. Naja's Whitegate dialogue is optional and does not unlock the fight."),
    s('gate','Finish the Decorative Bronze Gate scene',navukgo,
      "After the zone-in scene, go down to the Decorative Bronze Gate and examine it. Finish this second scene to unlock the battlefield menu. Do not confuse this first gate interaction with entering the fight."),
    s('battle','Defeat Khimaira 13 and finish the exit scene',navukgo,
      "Examine the same gate again and choose Shield of Diplomacy. The person opening the fight must have it current and have finished both scenes. Unfinished helpers also need both scenes; helpers who cleared it already can join. Bring up to six players for a 30-minute fight at the server's configured maximum level.\n"
      .."Have one player hold Khimaira 13 away from Karababa and a healer watch her HP. Do not count on sleep or on her damage. In published code, at 20% HP or lower she can begin a Warp sequence that can cost the fight; her death also ends it. Finish the victory scene and confirm Social Graces in the journal."),
},{'Route: Phoenix Wiki. Fight admission and failure conditions: published Phoenix scripts, not live-tested.'})
add(22,{
    s('naja','Finish the second-platform scene',second_platform,
      "After the Shield of Diplomacy victory scene, return to Salaheem's Sentinels at Whitegate I-10. Walk onto the second reception platform and finish Social Graces. The next mission's time gate starts when this scene finishes, not at the battlefield."),
},toau_public)
add(23,{
    s('wait','Zone and wait for the next Vana’diel day',second_platform,
      "After finishing Social Graces, leave and re-enter Whitegate once and let the next in-game day start. You can return early and wait inside. After the reset, approach the second platform again; an elapsed timer is not a finished scene."),
    s('naja','Finish the second-platform scene and collect five gold pieces',second_platform,
      "Leave room in Inventory for five Imperial Gold Pieces. When ready, walk onto the second reception platform and finish Foiled Ambition. Speaking to Naja gives different dialogue and does not finish the mission. If the reward cannot fit, free room and walk onto the platform again. Check the reward and that Playing the Part is current.",
      "The next mission has a separate readiness gate after this scene. Do not reuse the Social Graces countdown."),
},toau_public)
add(24,{
    s('wait','Zone and check when Naja is ready',naja_reception,
      "After finishing Foiled Ambition, leave and re-enter Whitegate and let the next Vana'diel day begin. You can return early and wait inside. Then speak to Naja at I-10 to check readiness. If she only gives waiting dialogue, try again when ready.",
      "Try the next in-game day first. The optional Japanese-midnight clock (15:00 UTC) is a manual estimate only if that timing applies. It is not proof that you zoned or that Naja is ready."),
    s('naja','Finish Naja’s Playing the Part scene',naja_reception,
      "When Naja gives the actual Playing the Part scene, finish it and verify Seal of the Serpent is current. Her waiting dialogue is not the closing scene."),
},{'Published Phoenix code checks the next Vana day. The existing optional Japanese-midnight estimate is conditional; deployed timing is not confirmed.'})
add(25,{
    s('palace','Empty both weapon slots and examine Imperial Whitegate',"Aht Urhgan Whitegate (L-8) | Imperial Whitegate",
      "Unequip both Main and Sub, including any shield, before examining Imperial Whitegate at L-8. The published Seal of the Serpent gate does not require the palace outfit from Guests of the Empire. Finish the accepted scene and confirm Misplaced Nobility; guard rejection or talking to Naja is not completion."),
})
add(26,{
    s('investigate','Finish the new scene at the Aydeewa blank target','Aydeewa Subterrane',
      "Take Wajaom Woodlands G-7 into Aydeewa map 2, then the D-8 or E-9 connection down to map 5. Examine the blank target by the roots near G-8. It is the same spot as Teahouse Tumult, but now you need the new Misplaced Nobility scene. Finish it and confirm Bastion of Knowledge."),
},{'Map directions are for the Wajaom G-7 entrance. The previous mission at this same target does not finish this one.'})
add(27,{
    s('temple','Finish the Walahra Temple approach scene',whitegate..' (K-8) | Walahra Temple',
      "Back in Whitegate, walk into the Walahra Temple approach at K-8. Finish its scene and confirm Puppet in Peril. Naja's reminder is separate; no return to Aydeewa is needed after Misplaced Nobility closes."),
})
add(28,{
    s('door','Finish the Ornamental Door introduction','Jade Sepulcher',
      "If unlocked, use the Whitegate Runic Portal to Mamool Ja Staging Point in Bhaflau Thickets map 2 (H-11). Go out through the gate and head north to Jade Sepulcher (H-8). First time? Enter Mamook from Wajaom Woodlands D-12 and use Mamook's F-10 exit to the isolated Bhaflau map 2, then go to H-8. Watch for true-detection enemies in Mamook.\n"
      .."Inside Jade Sepulcher, examine the Ornamental Door and finish its introduction. This first visit to the door is not battlefield entry."),
    s('battle','Defeat Lancelord Gaheel Ja and finish the exit scene','Jade Sepulcher',
      "Recheck the same Ornamental Door and choose Puppet in Peril. The registrant must be on this mission and have finished the door scene; unfinished helpers need that scene too, and prior clears can join. Published limit: up to six players, 30 minutes, server-configured maximum level.\n"
      .."Defeat Lancelord Gaheel Ja and finish the victory scene. Confirm Prevalence of Pirates is current. A door scene or shared battlefield menu is not a win."),
},{'Route: Phoenix Wiki. Admission and win conditions: published Phoenix scripts; no high-tier remake tactics or live-access claim.'})
add(29,{
    s('reef','Finish the Arrapago Reef entry scene','Arrapago Reef',
      "Use the Dvucca Isle route: take its unlocked Runic Portal to Caedarva Mire map 2 (I-9), then use the western Reef entrance around F-9/G-9. If Dvucca is not unlocked, go west out of Nashmau to Nasheefa at E-11, trade one Imperial Silver Piece or speak to her if you have the Captain Wildcat Badge or Remnants Permit. Use the right-hand porter and exit toward Dvucca.\n"
      .."If an Arrapago Survival Guide is enabled and already unlocked, it can trigger the entry scene too; it does not put you at the Cutter. Finish the Reef arrival scene before heading to the dock."),
    s('ship','Walk onto the Cutter approach','Arrapago Reef (H-8) | map 5 dock',
      "On Reef map 5, walk onto the docks at H-8 toward the Cutter, the same approach as The Black Coffin. Do not click the Cutter or enter a fight for this mission. Finish the dock scene, verify the Periqia Assault Area Entry Permit and check for Shades of Vengeance. Keep the permit for that next instance."),
})
add(30,{
    s('entry','Enter at the Periqia Runic Seal',"Caedarva Mire map 2 (I-9) | Dvucca Isle Runic Seal",
      "From the Cutter, go south to the Caedarva Mire exit and return to Dvucca Isle staging point at map 2 I-9. If already unlocked, the Whitegate Runic Portal can also take you there. Examine the Periqia Runic Seal and select Shades of Vengeance. The person registering must be on this mission and have the Periqia Assault Area Entry Permit from the previous mission.\n"
      .."Gather beside that player at the Seal. Each player still on the mission needs their own permit, which is consumed on registration. Helpers whose mission is already past Shades of Vengeance can join without that permit, but cannot register it or earn personal story credit again. Ordinary Periqia Assault Orders and an Assault Armband are not a substitute."),
    s('battle','Clear the Lamia encounter','Periqia',
      "You have 30 minutes. Pull the Lamiae in manageable groups and keep fighting until the encounter ends. Ten can spawn, but kills contribute different amounts of progress; you do not have to defeat a fixed number. Failure also triggers the exit scene. Your own Caedarva Mire follow-up and the journal change confirm the win."),
    s('aftermath','Finish the successful return scene in Caedarva Mire','Caedarva Mire',
      "Finish the exit normally. After a win, finish your separate Caedarva Mire return scene. Players who were on this mission can then verify In the Blood is current. Helping the party is not personal mission completion.\n"
      .."If you failed and your permit was consumed, let the next Vana'diel day begin and speak to Nahshib at Dvucca Isle for a replacement. Finish his separate permit scene before registering again."),
})
add(31,{
    s('naja','Finish Naja’s In the Blood report',naja_reception,
      "Return to Naja at Whitegate I-10 with room in Inventory for one Imperial Gold Piece. Finish the report and verify Sentinels' Honor is current. If the reward cannot fit, free space and speak to her again. The next mission's in-game-day wait starts only after this report successfully closes."),
})
add(32,{
    s('wait','Wait for the next Vana’diel day and check Naja',naja_reception,
      "After In the Blood closes, let the next in-game day begin and speak to Naja at Whitegate I-10. If she still gives waiting dialogue, leave Whitegate and return before trying again. Check this row when Naja offers the actual Sentinels' Honor scene, not just because time passed."),
    s('naja','Finish Naja’s Sentinels’ Honor scene',naja_reception,
      "Finish Naja's actual Sentinels' Honor scene and verify Testing the Waters is current. Her reminder dialogue does not close the mission."),
},{'The published source uses the next Vana day. Zoning is a retry if the scene is blocked, not a separate verified timer. Live timing is unconfirmed.'})
add(33,{
    s('coin','Bring an Ephramadian Gold Coin','Caedarva Mire (E-10) | Jazaraat’s Headstone',
      "Check Key Items for the Ephramadian Gold Coin. If it is missing, examine Jazaraat's Headstone at E-10 in Caedarva Mire for a replacement after Lost Kingdom. You do not need to fight Jazaraat again for a replacement."),
    s('ship','Walk to the Cutter and accept passage','Arrapago Reef (H-8) | map 5 dock',
      "From Dvucca Isle, use the western Reef entrance around F-9/G-9, then walk onto the map 5 Cutter approach at H-8. The approach opens the scene; do not use the Cutter to enter another battlefield. Choose to accept passage and allow the transfer to Talacca Cove. If you decline, zone out and back before retrying."),
    s('cove','Finish the Talacca Cove arrival scene','Talacca Cove',
      "After accepting passage, finish the Talacca Cove arrival scene. Verify the Ephramadian Gold Coin was exchanged for the Percipient Eye and Legacy of the Lost is current. Seeing the Cutter offer alone does not prove passage or the exchange. Stay in Talacca Cove for the next fight."),
})
add(34,{
    s('entry','Choose Legacy of the Lost at the Rock Slab','Talacca Cove | Rock Slab',
      "Stay in Talacca Cove after Testing the Waters. Examine the Rock Slab toward the northwest end of the cave and choose Legacy of the Lost. Have the player on the mission register; previously cleared players may help. Published limit: up to six players, 30 minutes, server-configured maximum level. The Percipient Eye is the previous mission reward, not a separate trade at the Slab."),
    s('battle','Win against Gessho and finish the exit scene','Talacca Cove',
      "Keep damage on the original Gessho and deal with any clones as needed. Do not rely on a fixed clone phase or HP threshold; wait for the battlefield win. Finish the victory scene and confirm Gaze of the Saboteur. Entering the fight or helping another player does not complete it for you."),
},{'Admission and win conditions follow the published Phoenix scripts. The clone routine is incomplete in the reference; deployed behavior has not been tested.'})
add(35,{
    s('arrival','Finish the Hazhalm arrival scene','Hazhalm Testing Grounds',
      "After Legacy of the Lost, use the southern Talacca Cove exit into Caedarva Mire. Follow the southwest approach to Hazhalm Testing Grounds; finish the zone-in scene before going to the gate."),
    s('gate','Finish the Entry Gate scene','Hazhalm Testing Grounds | Entry Gate',
      "Follow the entrance passage to the Entry Gate and examine it after the arrival scene. Finish the scene to exchange the Percipient Eye for the Luminian Dagger. Verify Path of Blood is current. No Einherjar entry or fight is required."),
})
add(36,{
    s('naja','Finish the second-platform scene',second_platform,
      "At Salaheem's Sentinels in Whitegate I-10, walk onto the second platform instead of speaking to Naja. Finish the first Path of Blood scene and allow the automatic reload within Whitegate."),
    s('followup','Finish the automatic Whitegate follow-up',whitegate,
      "Stay with the automatic transfer and finish the second scene. The first scene does not close the mission; verify Stirrings of War. Its wait begins after the follow-up finishes."),
})
-- Preserve the old Naja ID and manual history; it never proves the new endpoint.
add(37,{
    s('wait','Check the teahouse after the next Vana’diel day',whitegate..' (K-12) | Shaharat Teahouse, upper level',
      "After Path of Blood's second scene, let the next in-game day start. Walk into the upstairs teahouse approach at K-12. If blocked, leave Whitegate and return before retrying. Check readiness when the scene actually opens, not just after time passes.",
      "Try the next in-game day first. The existing manual Japanese-midnight clock is only an estimate if that timing applies. It does not confirm a scene or a zone requirement."),
    {id='naja',title='Speak to Naja Salaheem (optional)',zone=naja_reception,optional=true,
        text="Naja may have extra dialogue after the wait. It is optional; her conversation does not replace the upstairs teahouse scene."},
    s('teahouse','Finish the Shaharat Teahouse scene',whitegate..' (K-12) | Shaharat Teahouse, upper level',
      "Walk into the upstairs teahouse approach and finish the scene. Verify the Allied Council Summons and that Allied Rumblings is current."),
})
add(38,{
    s('council','Finish the front palace approach scene',"Ru'Lude Gardens | Grand Duchy's Palace, front entrance",
      "Go to Ru'Lude Gardens and walk through the front entrance to the Grand Duchy's Palace. Finish the council scene before starting the next Vana'diel-day wait. Use the front approach; the back approach is not confirmed."),
})
local pherimociel_post="Ru'Lude Gardens (G-6) | Palace guard post, Pherimociel"
add(39,{
    s('wait','Check the ship after the next Vana’diel day',pherimociel_post,
      "After Allied Rumblings, let the next in-game day begin and speak to Pherimociel. If he still has no offer, leave Ru'Lude Gardens and return. You must do this after finishing his ship-not-ready scene. An elapsed clock alone is not the ready offer."),
    s('pherimociel','Accept Pherimociel’s ready departure offer',pherimociel_post,
      "Speak to Pherimociel at the palace guard post at G-6 once the ship is ready. Accept and allow the transfer to Wajaom Woodlands. If you declined the ready offer, speak to him again; declining alone does not require zoning."),
    s('scenes','Finish all three Wajaom arrival scenes','Wajaom Woodlands',
      "Let all three scenes finish in order. The first two automatically reload the same spot for the next scene. Do not walk away after the first arrival. The third scene closes Unraveling Reason; your journal should show Light of Judgment."),
})
add(40,{
    s('rodin','Finish Rodin-Comidin’s route handoff',whitegate..' (I-7) | upper level by the Automaton Workshop',
      "Speak to Rodin-Comidin upstairs beside the Automaton Workshop at I-7 and finish his scene. Verify Nyzul Isle Route in Key Items and that Path of Darkness is current. Naja's dialogue does not award the route. The Alzadaal lamp and Runic Seal belong to the next mission."),
})
local nyzul_lamp='Alzadaal Undersea Ruins (J-9) | Nyzul staging hub, blank lamp'
local nyzul_seal='Alzadaal Undersea Ruins (I-9) | Nyzul staging hub, Runic Seal'
add(41,{
    s('lamp','Finish your own blank-lamp scene',nyzul_lamp,
      "If unlocked, use the Whitegate Chamber of Passage Runic Portal to the Nyzul Isle staging point. Examine the blank lamp by the Runic Portals at J-9, accept the prompt, and finish the scene. Every first-time player who wants credit should do their own lamp scene, even if someone else registers."),
    s('seal','Register Path of Darkness at the Runic Seal',nyzul_seal,
      "The Runic Seal at I-9 is at the other side of the same room, separate from the lamp. The registrant must have Path of Darkness current, their own lamp scene finished and their Nyzul Isle Route. Choose Path of Darkness, not a regular Nyzul Isle operation.\n"
      .."Gather at the Seal and accept entry. Other entrants must be on Path of Darkness or later. A replay helper does not need a lamp scene or Route to join. Any held Route is consumed on entry."),
    s('battle','Keep Naja alive through all three Amnaf phases','Nyzul Isle',
      "You have 30 minutes. Assign someone to watch Naja's HP and keep enemies off her: if she dies, the run fails. Stay close as she moves between rooms.\n"
      .."Fight through both Blue Mage phases. When Amnaf retreats, clear the Imperial Gears before following Naja. Then defeat Amnaf's Psycheflayer form in the last room. The first retreat is not a clear."),
    s('return','Finish your Alzadaal return scene','Alzadaal Undersea Ruins',
      "Victory automatically sends the party back to Alzadaal. If Path of Darkness is current and you finished your own lamp scene, finish the separate return scene and confirm Fangs of the Lion. Helping, leaving the instance or arriving in Alzadaal alone does not finish your mission.\n"
      .."If you need to retry and the Route is missing, speak to Rodin-Comidin at Whitegate I-7 and finish his replacement scene before registering again."),
},{'The lamp and Runic Seal are separate targets at the Nyzul staging hub. Admission, phases and return follow published Phoenix scripts; deployed behavior is unverified.'})
add(42,{
    s('naja','Finish Fangs of the Lion on the second platform',second_platform,
      "Return to Salaheem's Sentinels at Whitegate I-10 and walk onto the second reception platform instead of clicking Naja. Finish the scene, verify your own Mythril Mirror, and check Nashmeira's Plea in the journal."),
})
add(43,{
    s('mirror','Check for your Mythril Mirror',naja_reception,
      "Before going to Alzadaal, check Key Items. If your Mythril Mirror is missing while Nashmeira's Plea is current, speak to Naja at Whitegate I-10 and finish the replacement scene. Her already-owned reminder does not replace the Mirror."),
    s('lamp','Finish your lamp scene, then use the Runic Seal',nyzul_lamp,
      "Recheck the same J-9 blank lamp used in Path of Darkness and accept the prompt. Every first-time player seeking story credit needs their own finished lamp scene. Then gather at the separate I-9 Runic Seal and select Nashmeira's Plea.\n"
      .."The registrant needs Nashmeira's Plea current, their own lamp scene and their Mythril Mirror. Other entrants must be on this mission or later but do not need a Mirror or lamp just to enter. Held Mirrors are consumed on entry."),
    s('battle','Clear Raubahn and Razfahd, then defeat Alexander','Nyzul Isle',
      "You have 45 minutes. Defeat Raubahn three times; he rises twice. Bring more than one damage type and switch if your attacks stop working. Reduce Razfahd to half HP rather than trying to kill him. Both checks are needed to reach Alexander.\n"
      .."The transition takes you back to the entry room. Next, defeat Alexander himself. Keep recovery ready for area attacks and do not assume a fixed resistance or attack schedule."),
    s('return','Finish your Alzadaal aftermath scene','Alzadaal Undersea Ruins',
      "Victory automatically returns the party to Alzadaal. If Nashmeira's Plea is current and you finished your own lamp scene, finish the separate aftermath and check for Ragnarok. An earlier fight phase, exiting or helping someone else is not personal completion. If the Mirror was consumed and you need to register again, finish Naja's replacement scene first."),
},{'The published mission instance is separate from Waking the Colossus. No clone mechanic or live deployment is assumed.'})
add(44,{
    s('naja','Finish Ragnarok on the second platform',second_platform,
      "After finishing the Alzadaal aftermath, return to Salaheem's Sentinels at Whitegate I-10. Walk onto the second reception platform, rather than clicking Naja. Finish Ragnarok and confirm Imperial Coronation is current."),
})
local imperial_gate=whitegate..' (L-8) | Imperial Whitegate'
add(45,{
    s('dress','Wear approved armor and empty Main and Sub',imperial_gate,
      "Wear an approved Body piece and equip Hands, Legs and Feet. Examples: level 40 Holy Breastplate or Divine Breastplate for WHM, or level 45 Brigandine or Brigandine +1 for eligible jobs. Head is not checked. Empty Main and Sub, including a shield or offhand, and keep the outfit on at the gate."),
    s('palace','Finish the coronation at Imperial Whitegate',imperial_gate,
      "Examine Imperial Whitegate at L-8 in the correct outfit and finish the coronation. Check that The Empress Crowned is current. The optional ring and Imperial Standard are separate from story completion.\n"
      .."Leave Inventory room if claiming a reward. You can decline the ring choice or, if a reward cannot fit, return to the same gate still dressed and check the remaining options. Do not assume you can swap an already-chosen ring."),
})
add(46,{
    s('naja','Finish The Empress Crowned on the second platform',second_platform,
      "Make room in Inventory for the Glory Crown, then walk onto Salaheem's Sentinels' second platform at Whitegate I-10. No separate Naja conversation is needed. Finish the scene and verify the Crown arrived and Eternal Mercenary is current. If Inventory blocked Crown delivery, free a slot and retry the approach."),
})
add(47,{s('epilogue',"Eternal Mercenary: story complete",whitegate,"Eternal Mercenary is the final journal entry. Naja's continuing Whitegate dialogue is optional; there is no additional mission scene to finish.")})
G['toau:47'].terminal=true
for id=18,47 do
    G['toau:'..id].availability='Progression after Passing Glory may be gated on Phoenix. Confirm the next mission is offered before following later steps.'
end
return G
