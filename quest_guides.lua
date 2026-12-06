-- Curated manual walkthroughs, keyed by the bundled journal catalog key.
-- Absence of a level value means unknown, never level 0 or a solo guarantee.
-- These records describe reference instructions; they never assert live stages.
-- The Sahagin's Stash route adapts the Phoenix Wiki / Eden Wiki contributors'
-- CC BY-SA 4.0 walkthrough. This adapted guide text is offered under CC BY-SA 4.0.
-- Map images are linked to their hosts, not bundled or relicensed here.
local guides = {
    ['120:136'] = {
        name = "The Sahagin's Stash",
        category = 'Outlands',
        source = {
            url = '',
            revision = '6976f063d36f',
            page_revision = '22961',
            checked = '2026-10-18',
            confidence = 'Phoenix wiki facts; external route-grid cross-check; NPC grid conflict unresolved',
            attribution = 'Phoenix Wiki; walkthrough adapted from Eden Wiki contributors, CC BY-SA 4.0. Guide text paraphrased and split into manual checkpoints.',
            original_url = '',
            license_url = '',
            note = 'The revision is the Phoenix LSB fork cited by the page, not a live server or client verification.',
        },
        cross_checks = {
            {
                url = '',
                note = 'External grid and return-route reference; Phoenix requirements are evaluated separately.',
            },
            {
                url = '',
                note = 'Reference-only Cracked Wall name, door condition and route-grid cross-check.',
            },
            {
                url = '',
                note = 'Phoenix Norg NPC table also lists Laisrean at I-8; it does not resolve the walkthrough H-7 discrepancy.',
            },
        },
        minimum_level = nil,
        recommended_solo_level = nil,
        level_note = 'Phoenix minimum and recommended solo level are not established by the cited quest page. Fame level 4 is not job level 4.',
        prerequisites = {
            'Norg fame level 4; confirm the quest is offered by Laisrean.',
            'Reach Norg and Sea Serpent Grotto.',
            'Carry one Silver Beastcoin for the Silver Door.',
        },
        requirements = {
            {id = 750, count = 1, name = 'Silver Beastcoin', note = 'Carry in Inventory for the door trade; the coin is retained.'},
        },
        warnings = {
            'Prepare Sneak or Silent Oils for sound-detecting enemies on the route. Invisible alone is not sound protection.',
            'There are two one-way drops. Check your route and supplies before taking each drop.',
            'No mandatory battle appears in the cited walkthrough; that does not make travel safe at an arbitrary level.',
            'Laisrean location conflict: Phoenix header and Norg table say I-8; walkthrough says H-7 behind two shopkeepers. Use his name and that landmark; grid remains uncertain.',
            'With detection enabled, fresh journal evidence can confirm acceptance and quest completion. The addon can also recognize possession of the statue and your return to Norg with it. Check the other steps manually. Checking a box does not change your in-game quest log.',
        },
        maps = {
            {
                label = 'Sea Serpent Grotto Map 1 (external reference)',
                url = '',
                page_url = '',
                source_note = 'Verified link from the map page. External reference; Phoenix letter markers may differ.',
            },
            {
                label = 'Sea Serpent Grotto Map 2 (external reference)',
                url = '',
                page_url = '',
                source_note = 'Verified map link. Return connection is A on this external map and K in the Phoenix prose.',
            },
            {
                label = 'Norg map (external reference)',
                url = '',
                source_note = 'Reference map page; it does not settle the Phoenix NPC-grid conflict.',
            },
        },
        steps = {
            {
                id = 'prepare',
                title = 'Prepare your coin and sound protection',
                zone = 'Norg', zone_id = 252,
                where = 'Before entering Sea Serpent Grotto',
                text = 'Put one Silver Beastcoin in Inventory. Arrange Sneak or Silent Oils and review both grotto maps. Plan the walking return, or an available Escape/Warp route that still lets you reach Laisrean afterward.',
                complete_when = 'You have the coin, sound protection and a return plan.',
                warnings = {'No numeric solo recommendation is verified. Ask for help if you cannot travel safely.'},
                map_refs = {1, 2},
            },
            {
                id = 'accept',
                title = 'Accept Laisrean\'s request',
                zone = 'Norg', zone_id = 252,
                where = 'Laisrean, behind two shopkeepers; I-8/H-7 conflict',
                text = 'Speak to Laisrean and accept the request to retrieve something from the Sahagin storage area. If he does not offer it, confirm Norg fame and your in-game quest log before travelling.',
                complete_when = 'The Sahagin\'s Stash appears as accepted in your in-game quest log.',
                warnings = {'The Phoenix header gives I-8; its adapted prose gives H-7. The NPC name and shopkeeper landmark are the reliable search targets.'},
                map_refs = {3},
            },
            {
                id = 'leave-norg',
                title = 'Leave Norg through the Cracked Wall route',
                zone = 'Sea Serpent Grotto', zone_id = 176,
                where = 'Map 1, Cracked Wall at H-6 (Phoenix marker B)',
                text = 'Leave Norg for Sea Serpent Grotto. Use sound protection before approaching enemies, then go to the Cracked Wall at H-6 and pass through it.',
                complete_when = 'You have passed the H-6 wall and are on the Map 1 route toward K-8.',
                warnings = {'H-6 and subsequent grid coordinates are external map cross-checks, not live position checks.'},
                map_refs = {1},
            },
            {
                id = 'first-drop',
                title = 'Take the first one-way drop',
                zone = 'Sea Serpent Grotto', zone_id = 176,
                where = 'Map 1, K-8 (Phoenix marker F)',
                text = 'Follow Map 1 to the ledge at K-8. Check your protection and coin, then take the indicated drop. Continue toward the southeastern cavern.',
                complete_when = 'You are below the K-8 ledge, heading toward the Silver Door.',
                warnings = {'You cannot climb back up this drop. Use the later return connection on the way home.'},
                map_refs = {1},
            },
            {
                id = 'silver-door',
                title = 'Find the Silver Door and its silver clue',
                zone = 'Sea Serpent Grotto', zone_id = 176,
                where = 'Map 1, N-14 (Phoenix marker G)',
                text = 'Find the door between the waterfalls at the far end of the southeastern cavern. Examine it repeatedly until its description mentions silver shavings or silver glitter around the indentation. Follow the displayed condition rather than counting examinations.',
                complete_when = 'The door description has revealed the silver clue.',
                warnings = {'The source says about six examinations; this guide deliberately uses the observable silver condition, not a fixed count.'},
                map_refs = {1},
            },
            {
                id = 'open-silver-door',
                title = 'Trade the Silver Beastcoin and pass through',
                zone = 'Sea Serpent Grotto', zone_id = 176,
                where = 'Silver Door, Map 1 N-14 to Map 2',
                text = 'Trade one Silver Beastcoin to the revealed door and pass through into the Map 2 section. The trade opens access without consuming the coin. If it does not open, recheck the silver clue and the item you traded.',
                complete_when = 'You are through the Silver Door on Map 2.',
                warnings = {'Do not mistake this for the separate Gold Door or Sahagin Key route.'},
                map_refs = {1, 2},
            },
            {
                id = 'second-drop',
                title = 'Follow the tunnel to the second drop',
                zone = 'Sea Serpent Grotto', zone_id = 176,
                where = 'Map 2, H-8 (Phoenix marker H)',
                text = 'Follow the tunnel from the Silver Door to the cliff at H-8. Check the map and your sound protection, then descend this cliff.',
                complete_when = 'You have descended the H-8 cliff on Map 2.',
                warnings = {'This is another one-way drop. Do not expect to retrace your incoming route.'},
                map_refs = {2},
            },
            {
                id = 'storage-door',
                title = 'Enter the northern storage room',
                zone = 'Sea Serpent Grotto', zone_id = 176,
                where = 'Map 2, door at H-4/H-5 (Phoenix marker I)',
                text = 'Continue along the tunnel toward the northern door at H-4/H-5. Pass through to the storage room and look for the quest ??? at H-3.',
                complete_when = 'You have reached the storage room containing the H-3 ???.',
                warnings = {'Use the northern room as your target; the guide does not require exploring other branches.'},
                map_refs = {2},
            },
            {
                id = 'collect-statue',
                title = 'Examine ??? and receive the Sea Serpent Statue',
                zone = 'Sea Serpent Grotto', zone_id = 176,
                where = 'Map 2, H-3 (Phoenix marker J)',
                text = 'Examine the ??? and watch the cutscene. Confirm that Sea Serpent Statue is now in Key Items before leaving the room. This is a key item, not an ordinary inventory drop.',
                complete_when = 'You can see Sea Serpent Statue in your Key Items.',
                warnings = {'Reaching the room alone is not this checkpoint; confirm the key item.'},
                map_refs = {2},
            },
            {
                id = 'return-norg',
                title = 'Return to Norg with the statue',
                zone = 'Sea Serpent Grotto / Norg',
                where = 'Map 2 F-7 to Map 1 M-10, then H-6 and Norg',
                text = 'For the walking route, leave the room and follow Map 2 to the F-7 connection. It returns you to Map 1 at M-10. From there return via the H-6 wall to Norg. An available Escape or Warp is optional; you must still get back to Norg.',
                complete_when = 'You are back in Norg with Sea Serpent Statue still in Key Items.',
                warnings = {'The connection is K in Phoenix prose and A on the external map. Use the F-7 to M-10 grids instead of matching letters alone.', 'Maintain sound protection on the return trip.'},
                map_refs = {1, 2, 3},
            },
            {
                id = 'turn-in',
                title = 'Speak to Laisrean for Utsusemi: Ichi',
                zone = 'Norg', zone_id = 252,
                where = 'Laisrean, behind two shopkeepers; I-8/H-7 conflict',
                text = 'Speak to Laisrean again to finish the delivery and receive the Utsusemi: Ichi scroll. Check your in-game quest log for the completed entry.',
                complete_when = 'Laisrean has awarded the scroll and the in-game quest log shows completion.',
                warnings = {'Your manual checklist and the addon\'s independently observed live journal flag are separate. A checked box must never manufacture a live completed flag.'},
                map_refs = {3},
            },
        },
    },
}
for _,module in ipairs({'quest_guides_toau_retained_three','quest_guides_storms','quest_guides_waking_dreams','quest_guides_paradise','quest_guides_indomitable','quest_guides_pledge_antidote','quest_guides_mama_mia','quest_guides_toau_job_limits','quest_guides_lu_shang','quest_guides_toau_wayward_automaton','quest_guides_headstone_sidequests','quest_guides_windurst_fire_brimstone','quest_guides_embers','quest_guides_windurst_blm_remaining','quest_guides_searching_words','quest_guides_jeuno_beadeaux_ducal','quest_guides_extra','quest_guides_more','quest_guides_toau','quest_guides_travel','quest_guides_batch1','quest_guides_identification_batch2','quest_guides_cities_batch3','quest_guides_cities_batch4','quest_guides_cities_batch5','quest_guides_cities_batch6','quest_guides_cities_batch7','quest_guides_cities_batch8','quest_guides_cities_batch9','quest_guides_cities_batch10','quest_guides_cities_batch11','quest_guides_cities_batch12','quest_guides_cities_batch13','quest_guides_cities_batch14','quest_guides_cities_batch15','quest_guides_bastok_trials','quest_guides_bastok_trial_size','quest_guides_bastok_followups','quest_guides_bastok_movalpolos','quest_guides_bastok_teak','quest_guides_bastok_pup_limit','quest_guides_windurst_recollections','quest_guides_windurst_thf_rng','quest_guides_shiva','quest_guides_fenrir','quest_guides_windurst_smn','quest_guides_windurst_eco','quest_guides_windurst_tuning','quest_guides_city_trust','quest_guides_sandoria_tail','quest_guides_wind','quest_guides_water','quest_guides_trial_lightning','quest_guides_trial_fire','quest_guides_mini_avatars','quest_guides_rycharde','quest_guides_rycharde_tail','quest_guides_mhaura_antiquities','quest_guides_coastal_fishing','quest_guides_selbina_cargo_gift','quest_guides_selbina_rescue_mettle','quest_guides_belly_rods','quest_guides_tavnazia_opening','quest_guides_tavnazia_sea','quest_guides_unforgiven','quest_guides_bastok_eco','quest_guides_ovens_petals_elderly','quest_guides_wild_card','quest_guides_science_smile','quest_guides_knocking','quest_guides_public_references','quest_guides_more_references','quest_guides_fellow_chocobo','quest_guides_bellmaker','quest_guides_tango_requiem','quest_guides_mog_safe','quest_guides_bombs','quest_guides_missionary','quest_guides_kazham_opening','quest_guides_kazham_followups','quest_guides_sam_af_chain','quest_guides_leggings','quest_guides_nin_af_chain','quest_guides_norg_weapon_trials','quest_guides_gullibles_hygiene','quest_guides_divine_might','quest_guides_altepa_opening','quest_guides_demon_bounded','quest_guides_chips_bounded','quest_guides_rescue_bounded','quest_guides_cough_bounded','quest_guides_hills_bounded','quest_guides_opo_bounded','quest_guides_truth_guests','quest_guides_toau_delivery_chain','quest_guides_two_horn','quest_guides_toau_six','quest_guides_toau_next_six','quest_guides_toau_serpent_six','quest_guides_jeuno_six','quest_guides_jeuno_followup_six','quest_guides_jeuno_clock_chain','quest_guides_gobbiebag_followups','quest_guides_bastok_love_dark','quest_guides_norg_scrolls','quest_guides_norg_legacy','quest_guides_cardian_chain','quest_guides_mood_for_love','quest_guides_early_promotions','quest_guides_blu_cor_af','quest_guides_bst_brd_af','quest_guides_borghertz_hands','quest_guides_her_memories','quest_guides_toau_map_pair','quest_guides_bastok_weight_limits','quest_guides_jeuno_limit_break','quest_guides_jeuno_highest_mountains','quest_guides_jeuno_whence_wind','quest_guides_jeuno_clouds','quest_guides_jeuno_stars','quest_guides_outlands_cloak_dagger','quest_guides_bastok_missing_af','quest_guides_jeuno_axe_trial','quest_guides_borghertz_remaining'}) do
    for key,guide in pairs(require(module)) do
        assert(guides[key]==nil,'Duplicate quest guide: '..key)
        guides[key]=guide
    end
end
for _,note in ipairs(require('quest_review')) do
    local guide=assert(guides[note.quest_key],'Review note has no guide: '..note.id)
    guide.review_notes=guide.review_notes or {}
    guide.review_notes[#guide.review_notes+1]=note
end
require('quest_gotchas')(guides)
require('quest_locations').enrich(guides)
require('quest_guides_mannequin_correction')(guides)
require('quest_guides_stash_correction')(guides)
require('quest_guides_olduum_correction')(guides)
-- Stable checkpoints for the three linked Rhinostery errands.
do
    local food,overnight,water=guides['96:14'],guides['96:15'],guides['96:16']
    food.steps[1].text='Speak to Ohbiru-Dohbiru first, then accept Kerutoto’s request. If Ohbiru gives only other dialogue while Say It with Flowers is active, finish that quest and try again.'
    food.steps[1].complete_when='Food for Thought is Active in your game journal.'
    food.steps[2].text='After accepting, talk to Ohbiru-Dohbiru once and Kenapa-Keppa three times to hear their orders before trading. Kerutoto’s request already covers her hare. Getting the orders first avoids random refusal of otherwise correct trades.'
    food.steps[3].complete_when='Food for Thought is Completed in your game journal; verify individual rewards separately.'
    overnight.steps[1].complete_when='Overnight Delivery is Active in your game journal.'
    overnight.steps[2].text='Meet Kotan-Purutan by the Mhaura ticket booth (I-9) during 18:00–05:59 Vana’diel time and finish the scene for the Small Bag key item. Aim for just after 18:00: the scene finish sets the deadline, and a pre-dawn pickup leaves little time to get back.'
    overnight.steps[3].text='Speak to Kenapa-Keppa before 06:00 on the due morning (next morning after evening pickup, same morning after pre-dawn pickup) and finish his return scene. Keep one free Inventory slot for the Power Gi. If the reward fails, make room and retry while still in time. If late, finish his failure dialogue, speak again to reset, then reaccept.'
    overnight.steps[3].complete_when='Overnight Delivery is Completed in your game journal; check the Power Gi separately.'
    water.steps[1].title='Start the delivery and check your canteen'
    water.steps[1].text='First delivery: complete Overnight Delivery, zone, and reach Windurst fame 3. Leave one free Inventory slot, accept Ohbiru-Dohbiru’s request, then check for the ordinary Rhinostery Canteen. Repeat: zone after your last hand-in and ask again while Windurst fame is below 5. The lifetime Completed flag stays set.'
    water.steps[1].complete_when='First delivery: Water Way to Go is Active. Repeat: a new Rhinostery Canteen was received; check manually.'
    water.steps[2].text='Trade one Rhinostery Canteen to Giddeus Spring (Phoenix guide: K-12 or E-12). Keep an extra empty Inventory slot: the spring gives the filled Canteen of Giddeus Water before consuming the empty one. If full, make room and retry with the same empty canteen. These are ordinary items, not key items.'
    water.steps[3].text='Trade one Canteen of Giddeus Water to Ohbiru-Dohbiru. During an active delivery, ask him for a replacement if you have neither version of the canteen anywhere in your belongings.'
    water.steps[3].complete_when='First delivery: Water Way to Go is Completed in your game journal. Repeat: confirm this trade and its reward manually; an old completion does not count.'
end
-- Windurst town quests: keep existing checkpoints and close only on own journal.
do
    local star,blast,blue=guides['96:10'],guides['96:11'],guides['96:17']
    star.steps[1].title='Bring the Torn Epistle to Koru-Moru'
    star.steps[1].text='Get a Torn Epistle from Savanna Rarabs in West Sarutabaruta (Phoenix guide). Carry it when speaking to Koru-Moru and agree to help. Once the quest is Active, trading him the letter for 50 gil is optional; it is not the required hand-in.'
    star.steps[2].text='Find Crawlers around Starfall Hillock in West Sarutabaruta for a Meteorite (Phoenix guide). Leave one free Inventory slot for the Compound Eye Circlet, trade exactly one Meteorite, and finish the scene. If the reward cannot be given, make room and retry the trade. Change zones before asking about Blast from the Past.'
    star.steps[2].complete_when='Star Struck is Completed in your game journal; check the Compound Eye Circlet separately.'
    blast.steps[3].text='With the quest Active, examine the second-map F-8 Fossil Rock and defeat Ichorous Ire. Bring help if needed and make sure you actually have one Burnite Shell before leaving. The wrong rock will not spawn it. If the correct one does nothing, check whether Ire is already up, was killed in the last 10 minutes, or you already have the shell.'
    blast.steps[4].text='Leave one free Inventory slot for the Great Club. Trade exactly one Burnite Shell to Koru-Moru and finish the scene. If the reward cannot be given, make room and retry the trade.'
    blast.steps[4].complete_when='Blast from the Past is Completed in your game journal; check the Great Club separately.'
    blue.steps[1].where='Kerutoto (J-8 South); Roberta at Nchaa’s Good Goods (Windurst Woods I-13)'
    blue.steps[1].text='After Water Way to Go, change zones and reach Windurst fame 5. Speak to Kerutoto at the Rhinostery, then visit Roberta inside Nchaa’s Good Goods. Agree to take her Purple Ribbon with a free Inventory slot. The journal quest does not start until you trade it to Kerutoto.'
    blue.steps[2].text='Trade exactly one Purple Ribbon to Kerutoto and finish the scene. She keeps the ribbon for examination and gives the initial gil payment. The quest should now be Active.'
    blue.steps[2].complete_when='Blue Ribbon Blues is Active in your game journal; check the initial payment separately.'
    blue.steps[3].text='Leave a free Inventory slot and talk to Kerutoto for the ribbon; do not trade to recover it. The base script allows this 60 real seconds after the hand-in. The pre-SOA variant (and Phoenix guide) requires Japanese midnight, 15:00 UTC, plus changing zones. If you get only the wait scene, use that longer condition. If Inventory is full, make room and talk again. Trading a recovered ribbon back starts the wait over.'
    blue.steps[4].where='Eldieme via Batallia Downs (I-10), central doors → hole A → east to Hume Bones'
    blue.steps[4].text='Bring a helper to operate the gate plates and enough support for the fight. Enter Eldieme from Batallia Downs (I-10), go through the middle gates, drop down hole A, then head east to Hume Bones (Phoenix route reference). Watch for Earth Elemental aggro if present. After recovering Kerutoto’s ribbon, trade exactly one Purple Ribbon to the bones to summon Lich C Magnus.'
    blue.steps[5].text='Defeat Lich C Magnus for your own quest, then examine the same Hume Bones before zoning to take the Blue Ribbon. Leave a free Inventory slot; if full, make room and examine the bones again without leaving. If you lose the Purple Ribbon before securing the Blue Ribbon, ask Roberta for a replacement.'
    blue.steps[6].text='With the Blue Ribbon step finished, return to Kerutoto and talk to close the quest. Do not trade the Blue Ribbon. The initial gil payment was at the first hand-in; finishing gives the title and fame, not another item reward.'
    blue.steps[6].complete_when='Blue Ribbon Blues is Completed in your game journal.'
    blue.warnings[6]='The entrance and Hume Bones approach are from the Phoenix guide; the exact lower-floor grid is not claimed.'
    blue.source.additional_urls={
        'https://wiki.phoenix-xi.com/Blue_Ribbon_Blues',
        'https://wiki.phoenix-xi.com/In_Defiant_Challenge',
    }
    blue.source.attribution='Eldieme route reference: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted route wording under the same license.'
    blue.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'
end
-- Bard unlock and first two artifact quests: keep all saved checklist IDs.
do
    local old,minstrel,bard,pain,req=guides['104:11'],guides['104:12'],guides['104:20'],guides['104:63'],guides['104:64']
    old.steps[1].text='On a main job at the unlock level (public default 30), speak to Mertaire at the Merry Minstrel Meadhouse and finish his story. This quest does not appear under Active. The other tavern conversations are not required by the published handler.'
    old.steps[2].text='Keep a qualifying main job through this quest and bring one Sheet of Parchment. In Buburimu, follow the G-10 beach shallows to the hidden G-9 beach and examine the Song Runes. Finish that scene before trading. These are not the Valkurm runes.'
    old.steps[3].text='Leave one extra free Inventory slot before trading exactly one Sheet of Parchment. The runes award the Poetic Parchment before consuming the sheet. If full, clear space and retry this initial trade. Keep the Poetic Parchment for Mertaire; you need only one.'
    old.steps[3].complete_when='The Old Monument is Completed in your game journal; verify Poetic Parchment separately.'
    minstrel.steps[1].text='If you still have the Poetic Parchment from The Old Monument, go straight to Mertaire. If you lost it and A Minstrel in Despair is not yet complete, trade one new Sheet of Parchment at the Buburimu G-9 Song Runes. Leave a free Inventory slot and verify that you got the replacement: this trade consumes the sheet before trying to award it.'
    minstrel.steps[2].text='Trade one Poetic Parchment to Mertaire at the Merry Minstrel Meadhouse and finish the scene. No separate Active entry is needed. Once Completed, you can head to the Valkurm runes.'
    minstrel.steps[2].complete_when='A Minstrel in Despair is Completed in your game journal; check the gil separately.'
    bard.steps[1].text='Finish Mertaire’s Poetic Parchment hand-in for A Minstrel in Despair. Once it is Completed, go directly to Valkurm. The published handler does not require another Jeuno conversation.'
    bard.steps[2].text='Go to the far west of Valkurm Dunes via C-6, then cross Secret Beach toward the southeast end at B-7. Examine the Song Runes and finish the scene. No parchment trade is needed here. Check the job menu for Bard.'
    bard.steps[2].complete_when='Path of the Bard is Completed in your game journal; verify Bard separately in your job menu.'
    pain.steps[2].text='Accept Painful Memory from Mertaire and verify Mertaire’s Bracelet under Key Items. You need BRD for the offer; after acceptance, you can use another job for the fight.'
    pain.steps[3].title='Find Waters of Oblivion'
    pain.steps[3].where='Waters of Oblivion (E-5, northwest Ranguemont Pass)'
    pain.steps[3].text='In Ranguemont Pass, go through the room with the large stone door and guards, then head northwest to E-5. Examine Waters of Oblivion with Mertaire’s Bracelet to spawn Tros.'
    pain.steps[3].complete_when='Tros has appeared from examining the waters.'
    pain.steps[4].where='Tros at Waters of Oblivion (E-5)'
    pain.steps[5].where='Same Waters of Oblivion (E-5)'
    pain.steps[5].text='After your own Tros credit, re-examine Waters of Oblivion at E-5 and finish the scene with one free Inventory slot for the Paper Knife. No return to Mertaire is required.'
    pain.steps[6].where='Same Waters of Oblivion (E-5)'
    req.steps[3].text='Trade exactly one Flask of Holy Water to Bki Tbujhja and agree to her request in the scene. The same flask remains in Inventory for Eldieme. Mataligeat’s clue is optional. Attarena sells the flask when San d’Oria controls Li’Telor; a crafter can also make it with Light Crystal and Distilled Water.'
    req.steps[4].title='Reach the fixed D-4 sarcophagus'
    req.steps[4].where='Eldieme D-4 crypt via Beaucedine → Batallia F-5'
    req.steps[4].text='Enter Batallia Downs from Beaucedine Glacier to reach the F-5 Eldieme entrance. Follow the passage to the five-coffin dead end at D-4. Use the fixed fourth Sarcophagus in server order (world coordinates x −420.996, y 6.5, z 502.891), not a random coffin or the A New Dawn coffin. Trade the blessed flask only when ready for Yum Kimil and both guardians. After a successful spawn the flask is consumed; if the group wipes, wait until the enemies are gone and examine the same coffin to retry without another flask.'
    req.steps[4].complete_when='Yum Kimil and both guardians have spawned from your first Holy Water trade.'
    req.steps[5].where='Yum Kimil and guardians at the D-4 crypt'
    req.steps[6].title='Recover Star Ring'
    req.steps[6].where='Same fixed Sarcophagus (Eldieme D-4)'
    req.steps[6].text='After your own Yum Kimil credit, re-examine the same coffin. Agree to receive Star Ring and verify it under Key Items before leaving.'
    req.steps[7].text='Return to Bki Tbujhja with Star Ring and one free Inventory slot for Choral Slippers. Finish her reward scene. Star Ring is retained for The Circle of Time.'
    local pin='21dff3a01128c1905fd794ae667429beeae30cb4'
    for _,r in ipairs({
        {old,'The_Old_Monument'}, {minstrel,'A_Minstrel_In_Despair'}, {bard,'Path_of_the_Bard'},
        {pain,'Painful_Memory'}, {req,'The_Requiem'},
    })do
        local source=r[1].source
        source.url='https://github.com/phoenixffxi/Phoenix/blob/'..pin..'/scripts/quests/jeuno/'..r[2]..'.lua'
        source.revision=pin
        source.checked='2026-11-23'
        source.confidence='Pinned and published Phoenix source reviewed; deployed gameplay not verified.'
        source.note='Only the exact own game-journal endpoints are detected. Travel, intermediate events, items and job menu checks remain manual.'
        local wiki_slug=r[2]=='A_Minstrel_In_Despair' and 'A_Minstrel_in_Despair' or r[2]
        source.additional_urls={'https://wiki.phoenix-xi.com/'..wiki_slug}
        source.attribution='Route reference: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted route wording under the same license.'
        source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'
    end
end
-- Bard AF finish: visible locations and distinct optional coffers, no new checkoffs.
do
    local circle,hands=guides['104:65'],guides['104:53']
    circle.steps[2].text='Finish Mertaire’s clue at the Lower Jeuno Meadhouse (I-8). Then speak to Imasuke near the Qufim tunnel in Port Jeuno (E-6) on BRD main at the configured AF3 level (public default 50). Agree to help; a refusal can be followed by a shorter offer. Only Imasuke starts the journal quest.'
    circle.steps[3].title='Bury Star Ring in Perennial Snow'
    circle.steps[3].where='Perennial Snow (I-10), Xarcabard'
    circle.steps[3].text='Examine the named Perennial Snow at I-10, not another ???. Choose to bury Star Ring and finish the scene; the wait starts at the end of that scene.'
    circle.steps[4].title='Recover the ring at the same snow'
    circle.steps[4].where='Same Perennial Snow (I-10), Xarcabard'
    circle.steps[4].text='After burial, the base script lets you retrieve it after 30 real seconds. The pre-SOA variant described in the Phoenix walkthrough instead waits until Japanese midnight (15:00 UTC). If the snow still says to wait, use that longer condition; neither source requires zoning. Finish the retrieval scene before returning to Imasuke.'
    circle.steps[5].text='Return to Imasuke in Port Jeuno (E-6) after retrieving the ring. Finish the appraisal and hear his direction to the Château before visiting Chalvatot.'
    circle.steps[6].text='Speak to Chalvatot in Château d’Oraguille (F-7), agree to his request, and verify Moon Ring in Key Items. If you declined, speak again to accept his shorter offer.'
    circle.steps[7].title='Find the Altar and defeat Bugaboo'
    circle.steps[7].where='Named Altar (I-8), Monastic Cavern'
    circle.steps[7].text='Use the ordinary Davoi H-11 entrance to Monastic Cavern and find the named Altar at I-8. Do not take the separate Wall of Banishing route for the Orcish Crest. Clear nearby enemies or bring support before examining it: Bugaboo spawns and attacks. Invisibility alone will not protect you from any nearby true-sight Orcish Warlord. Obtain credit for your own active quest.'
    circle.steps[8].title='Place both rings on the Altar'
    circle.steps[8].where='Same named Altar (I-8), Monastic Cavern'
    circle.steps[8].text='After credited defeat, examine the same Altar again and accept the scene to place the rings. Both rings are removed here, before Chalvatot’s final reward.'
    circle.source.url='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/jeuno/The_Circle_of_Time.lua'
    circle.source.checked='2026-11-23'
    circle.source.confidence='Pinned and published source checked; deployment and gameplay unverified.'
    circle.source.additional_urls={'https://wiki.phoenix-xi.com/The_Circle_of_Time','https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/modules/era/lua/quests/jeuno/the_circle_of_time.lua'}
    circle.source.attribution='Route reference: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted route wording under the same license.'
    circle.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'

    hands.steps[1].where='Guslam (H-8), Durable Shields'
    hands.steps[2].text='Open a Treasure Coffer in Castle Zvahl Baileys with one Zvahl Coffer Key. After accepting, this is the Old Gauntlets coffer and does not require BRD main. A THF main can trade one lockpick instead, but may fail. Stand close, without Weakness, and wait for the opening to finish before checking Key Items for Old Gauntlets.'
    hands.steps[3].where='Guslam (H-8), Durable Shields'
    hands.steps[4].where='Deadly Minnow (Durable Shields) → Yin Pocanakhu (Tenshodo, J-8)'
    hands.steps[4].text='First-ever hands quest: speak to Deadly Minnow in Guslam’s shop, then Yin Pocanakhu inside Lower Jeuno’s Tenshodo (J-8). Carry 1,000 gil for Yin’s conversation payment; do not trade it. If you already finished a Borghertz hands quest, Guslam skips these talks and sends you straight to the Port Jeuno box.'
    hands.steps[5].where='??? on crates outside Duty-Free (H-8), downstairs'
    hands.steps[8].where='Same ??? outside Duty-Free (H-8), downstairs'
    hands.warnings[3]='The two optional BRD armor coffers are separate: Crawlers’ Nest for Choral Roundlet and Castle Oztroja for Choral Cannions. Open them on BRD main after starting or completing this hands quest, with free Inventory space. They are not required for Choral Cuffs; eligibility may be recorded before the delayed item grant succeeds.'
    table.insert(hands.source.additional_urls,'https://wiki.phoenix-xi.com/Borghertz%27s_Harmonious_Hands')
    hands.source.attribution='Jeuno landmarks: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted route wording under the same license.'
    hands.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'
end
-- Corsair unlock through AF3. Existing checklist IDs and evidence stay separate.
do
    local lotd,af1,af2,af3=guides['128:6'],guides['128:24'],guides['128:25'],guides['128:26']
    local reef='Second-ship ??? under the stairs (H-10, Reef map 1)'
    local ratihb='Ratihb, Shararat Teahouse (J-12)'
    local cutter='Cutter dock (H-8, Reef map 5)'
    lotd.steps[6].where=reef
    lotd.steps[9].text='With one free Inventory slot, examine the Rock Slab and finish the final scene. The successful reward grants Corsair Die, uses the Forgotten Hexagun and unlocks Corsair here, not back at Ratihb. If the reward fails for lack of space, free a slot and examine the slab again.'
    lotd.steps[10].title='Optional after unlock: prepare for Corsair AF'
    lotd.steps[10].where=ratihb
    lotd.steps[10].text='If you plan to do Corsair AF, speak to Ratihb for his one-time follow-up when you are back in Whitegate. This is not required to unlock Corsair and does not accept Equipped for All Occasions. It is needed by that quest’s final Trump Gun conversation. Once your COR main meets the AF1 level (public default 40), return to the same H-10 Reef ??? to start AF1.'
    local function related(guide,key,name,relation,note)
        guide.related_quests=guide.related_quests or {}
        table.insert(guide.related_quests,{key=key,name=name,relation=relation,note=note})
    end
    related(lotd,'128:24','Equipped for All Occasions','Next Corsair artifact quest','Start at the H-10 second-ship ??? on COR main at the AF1 level (public default 40). Ratihb’s follow-up is preparation for the final reward, not acceptance.')
    lotd.source.url='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/ahtUrhgan/Luck_of_the_Draw.lua'

    af1.prerequisites[1]='Start on COR main at the configured AF1 level. Ratihb’s post-unlock scene is needed only by the final reward; you can visit him early or before that hand-in.'
    af1.steps[1].title='Check COR level and plan the H-10 ship'
    af1.steps[1].where='Before heading to the second ship (H-10)'
    af1.steps[1].text='Before setting out, check COR main and the AF1 offer level (public default 40). Arrange the same Arrapago access as Luck of the Draw. If Ratihb’s one-time post-unlock scene is pending, you can finish it now to save a stop later; it is not the AF1 offer.'
    af1.steps[2].where=reef
    af1.steps[2].text='Examine the same H-10 second-ship ??? used to unlock Corsair and finish the scene. Choose Maze of Shakhrami if asked. Verify that Equipped for All Occasions is Active before leaving.'
    af1.steps[3].where='Iron Door (K-9, Maze map 2)'
    af1.steps[3].text='Examine the Iron Door at K-9 on the second map to spawn the quest Lost Soul. You can change off COR after accepting; arrange help if needed. Ordinary door dialogue or other skeletons are not a credited quest defeat.'
    af1.steps[4].where='Same Iron Door (K-9, Maze map 2)'
    af1.steps[5].where=reef
    af1.steps[6].where=ratihb
    af1.steps[6].text='If you did not see Ratihb’s post-unlock scene before this trip, finish it now and speak to him again. This separate conversation prepares the reward but does not give you Trump Gun or prove the earlier ship hand-in.'
    af1.steps[7].where=ratihb
    related(af1,'128:6','Luck of the Draw','Shared Reef route','See the travel and gate-access steps for the H-10 ship, and Ratihb’s one-time post-unlock follow-up.')
    related(af1,'128:25','Navigating the Unfriendly Seas','Next Corsair artifact quest','After AF1 is complete, return to the same Reef ??? on eligible COR main (public AF2 default 50).')

    af2.steps[1].where=reef
    af2.steps[2].where=reef
    af2.steps[2].text='After AF1 completion, examine the H-10 second-ship ??? again on eligible COR main (public AF2 default 50). Finish the scene and confirm Navigating the Unfriendly Seas is Active before fishing.'
    af2.steps[3].where='Nashmau shore; Whitegate or Al Zahbi also work'
    af2.steps[3].text='While the quest is Active, fish for Hydrogauge from shore in Whitegate, Al Zahbi or Nashmau; both ferries can also catch it, but fishing aboard is not required. Nashmau is convenient for Leleroon. The quest has no separate minimum Fishing skill in the public handler; normal fishing restrictions still apply.'
    af2.steps[4].where='Leleroon (G-7), Nashmau'
    af2.steps[5].where='Leypoint (G-8), Wajaom Woodlands'
    af2.steps[6].where='Same Leypoint (G-8), Wajaom Woodlands'
    af2.steps[6].text='After a successful placement, the base script waits 60 real seconds. Try the same Leypoint then; if it still gives only the wait message, the pre-Rhapsodies variant described by the Phoenix guide uses Japanese midnight (15:00 UTC). Neither source requires zoning. Finish the measurement scene before returning to the Reef.'
    af2.steps[7].where=reef
    related(af2,'128:26','Against All Odds','Next Corsair artifact quest','After AF2 is complete, walk into the Shararat Teahouse approach on eligible COR main (public AF3 default 50).')

    af3.steps[1].where='Shararat Teahouse approach, by Ratihb (J-12 landmark)'
    af3.steps[2].where='Shararat Teahouse approach, by Ratihb (J-12 landmark)'
    af3.steps[2].text='After AF2, walk into the Shararat Teahouse approach by Ratihb (J-12 landmark) on eligible COR main (public AF3 default 50) to trigger the scene. This is an approach trigger, not a trade or a normal Ratihb conversation. Finish it and check both the Active journal and Life Float.'
    af3.steps[3].where=cutter
    af3.steps[3].text='From Dvucca Isle take the western Reef entrance near the Caedarva Mire F-9/G-9 border, then go north to the map 5 Cutter at H-8. Walk up to it and finish both consecutive scenes before examining the Cutter to enter. This is not the map 1 H-10 AF ship.'
    af3.steps[4].where=cutter
    af3.steps[4].text='The registering player needs their own Life Float and must have finished the two approach scenes. Examine the Cutter and enter Against All Odds, not The Black Coffin. A Life Float is consumed for each entrant who carries one. The public instance is for one party (up to six), with 30 minutes to defeat both Gowam and Yazquhl. Both strongly resist Sleep; don’t count on it to separate them. On a win finish the exit, then the separate Reef reward scene. Other party members can help; only Active players who finished their own approach scenes receive quest progress.'
    af3.steps[5].where=cutter
    af3.warnings[2]='The Black Coffin can take priority if the registering player also meets that mission’s conditions. Check which battle the Cutter offers before entering; The Black Coffin is not a prerequisite.'
    af3.warnings[3]='Entry consumes each carried Life Float. After a failed attempt, ask Ratihb for a replacement when the next Japanese midnight (15:00 UTC) from your last float grant has passed. It is not a new 24-hour wait from defeat.'
    local wiki='https://wiki.phoenix-xi.com/'
    for _,entry in ipairs({
        {lotd,'Luck_of_the_Draw'}, {af1,'Equipped_for_All_Occasions'},
        {af2,'Navigating_the_Unfriendly_Seas'}, {af3,'Against_All_Odds'},
    })do
        local g=entry[1]
        g.source.additional_urls=g.source.additional_urls or {}
        table.insert(g.source.additional_urls,wiki..entry[2])
        if not g.source.attribution then
            g.source.attribution='Route reference: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted route wording under the same license.'
            g.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'
        end
    end
end
-- Samurai unlock and artifact routes. Intermediate actions remain separate.
do
    local sam,af1,af2,af3=guides['120:129'],guides['120:140'],guides['120:141'],guides['120:142']
    local smith='Jaucribaix (K-8), upper hall'
    local ranemaud='Ranemaud (I-7), below the long stairs'
    local lake='??? by the lake (E-8)'
    local hut='??? outside the hut (F-8)'
    local beach='??? on the Secret Beach shore (northwest)'
    local palborough='Palborough Mines third-floor exit (H-10)'
    local function step(g,i,where,copy)
        local s=g.steps[i]
        s.where=where
        if copy then s.text=copy end
    end
    local function related(g,key,name,relation,note)
        g.related_quests=g.related_quests or {}
        table.insert(g.related_quests,{key=key,name=name,relation=relation,note=note})
    end
    local function close(g,i)
        g.steps[i].complete_when='This quest is listed as Completed in your game journal.'
    end

    step(sam,1,smith,'On a qualifying main job (public default 30), speak to Jaucribaix at the end of the upper hall, accept and confirm Forge Your Destiny is Active.')
    step(sam,7,smith)
    step(sam,8,smith)
    step(sam,9,smith,'Leave a free Inventory slot and return to Jaucribaix after forging. Finish the scene and verify both the Mumeito and Samurai unlock. Keep Mumeito in storage if not using it: The Sacred Katana trades this sword for Magoroku. Do not discard it.')
    sam.source.url='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/outlands/Forge_Your_Destiny.lua'
    sam.source.revision='21dff3a01128c1905fd794ae667429beeae30cb4'
    sam.source.note='Pinned public code; deployed configuration is unverified. Keep separate manual checks for the two fights and their pickups.'
    related(sam,'120:140','The Sacred Katana','Next Samurai artifact quest','Keep your Mumeito. Return to Jaucribaix once SAM main meets the AF1 level (public default 40).')

    step(af1,1,smith,'After Forge Your Destiny, speak to Jaucribaix on SAM main at the AF1 level (public default 40). Accept and confirm The Sacred Katana is Active.')
    step(af1,2,ranemaud..'; Zi’Tah Goblin Robbers','Pull Mumeito out of storage first. If it is truly missing, trade exactly 30,000 gil to Ranemaud after acceptance; make room and finish the scene. The paid trade only completes on successful delivery. Bring one Sack of Fish Bait, a drop from Zi’Tah Goblin Robbers, to the lakeside ???.')
    step(af1,3,lake,'At the Zi’Tah E-8 lake, trade exactly one Sack of Fish Bait to the ??? when your group is ready. It is consumed on a successful pop. Defeat Isonade and stay in Zi’Tah until you claim the scales yourself.')
    step(af1,4,'Same lakeside ??? (E-8)','Examine the same E-8 ??? after the kill. Verify the Handful of Crystal Scales in your Key Items before zoning: kill credit alone does not award it and the pickup eligibility is local.')
    step(af1,5,smith,'With the crystal scales and an extra free Inventory slot, trade exactly one Mumeito to Jaucribaix and finish the scene. If the reward fails, clear a slot and retry the trade: the sword and scales are kept. Check the quest under Completed and separately verify Magoroku in Inventory. Successful completion starts the next quest’s wait and zone requirement.')
    close(af1,5)
    related(af1,'120:141','Yomi Okuri','Next Samurai artifact quest','Leave and re-enter Norg and clear the AF2 wait. Start on eligible SAM main (public default 50).')

    step(af2,1,smith,'After The Sacred Katana, leave and re-enter Norg AND clear the wait. Base code uses 60 real seconds; the documented pre-SOA variant waits until next Japanese midnight (15:00 UTC). On SAM main at the AF2 level (public default 50), accept from Jaucribaix.')
    step(af2,2,'Washu (J-8)')
    step(af2,3,hut,'Enter Onzozo from Buburimu Peninsula and follow the left wall to the hut at F-8. Prepare for party Sleep from Horde Lullaby. Examine the ??? and confirm to consume Washu’s Tasty Wurst and call Ubume. If you fail before getting credit, return to Washu with the same four ingredients for another wurst.')
    step(af2,4,'Same ??? by the hut (F-8)','After getting Ubume credit, examine the same hut’s ??? again and finish the follow-up. Check the Yomotsu Feather in Key Items before heading back to Norg.')
    step(af2,5,smith)
    step(af2,6,beach,'Bring Yomotsu Hirasaka to the shore ??? on the northwest Secret Beach. Examine it between 18:00 and 04:59 Vana’diel time to get the prompt, stay within 2 yalms, and confirm when both targets are absent. Be ready for Doman and Onryo together.')
    step(af2,7,'Same Secret Beach shoreline ???','Defeat both NMs, then re-examine the same shore ??? and finish the scene before zoning. Check that your Key Items now show Faded Yomotsu Hirasaka. You can claim it after dawn; the nighttime rule is for the initial prompt.')
    step(af2,8,smith,'With the faded key item and a free Inventory slot, finish Jaucribaix’s reward scene. On a full bag, free a slot and speak to him again. Check Yomi Okuri under Completed and separately verify Myochin Sune-Ate. Successful completion starts AF3’s wait and zone requirement.')
    close(af2,8)
    related(af2,'120:142','A Thief in Norg','Next Samurai artifact quest','Leave and re-enter Norg and clear the AF3 wait. Start on eligible SAM main (public default 50).')

    step(af3,1,smith,'After Yomi Okuri, leave and re-enter Norg AND clear the wait: 60 real seconds in base code, or next Japanese midnight (15:00 UTC) in the documented pre-SOA variant. Speak to Jaucribaix on SAM main at the AF3 level (public default 50), accept, then go to Sanosuke.')
    step(af3,2,'Sanosuke, Duty Free Shop (H-8)','In Port Jeuno, find Sanosuke in the Duty Free Shop at H-8 and finish his quest scene. Then head to Mhaura.')
    step(af3,3,'Phoochuchu, under the bridge (H-8)','Talk to Phoochuchu under the Mhaura bridge and finish the quest scene. Once you have her lead, go to the lower road in Bastok Mines.')
    step(af3,4,'Door on the lower road (J-6)','Examine the J-6 door on the lower road in Bastok Mines and finish its scene. Then enter Waughroon Shrine from Palborough Mines for the next scene.')
    step(af3,5,palborough,'From the I-8 lift on Palborough Mines’ first floor, go to the third floor and take its H-10 zone exit to Waughroon Shrine. Finish the story cutscene on entry, then return to Jaucribaix. Do not register for the fight on this first visit.')
    step(af3,6,smith)
    step(af3,7,'Burning Circle, Waughroon Shrine','Return to Waughroon after getting the charm. The registering player trades exactly one Banishing Charm at the Burning Circle and selects A Thief in Norg; registration requires their own quest at the charm stage. The charm is kept. Helpers can enter subject to capacity and shared entry rules. The public battle is uncapped, up to six players in 30 minutes, with no level sync or trusts by default. Defeat Gaki, Rasetsu and Onki; Sleep and Silence do not work on the three demons. Their pets do not count toward victory.')
    step(af3,8,'Battlefield victory scene','Finish the victory scene and check your own Key Items for Charred Helm. Joining as a helper does not by itself grant quest credit. If the fight fails, the registrant normally keeps the charm for another attempt; do not check this row without the helm.')
    step(af3,9,smith)
    step(af3,10,smith)
    step(af3,11,smith,'After both the repair timer and zone change, leave a free Inventory slot and speak to Jaucribaix. A failed grant leaves the repair-ready conversation available to retry. Check A Thief in Norg under Completed and separately verify Myochin Kabuto.')
    close(af3,11)

    for _,entry in ipairs({
        {sam,'Forge_Your_Destiny'}, {af1,'The_Sacred_Katana'},
        {af2,'Yomi_Okuri'}, {af3,'A_Thief_in_Norg!%3F'},
    })do
        local g=entry[1]
        g.source.additional_urls=g.source.additional_urls or {}
        table.insert(g.source.additional_urls,'https://wiki.phoenix-xi.com/'..entry[2])
        g.source.attribution='Route reference: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted route wording under the same license.'
        g.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'
    end
    table.insert(af3.source.additional_urls,'https://wiki.phoenix-xi.com/Windurst_Mission_2-3')
end
-- Selbina and Mhaura: distinct quest gates and literal own-journal endpoints.
do
    local sea,sand,gift,real=guides['112:17'],guides['112:8'],guides['112:21'],guides['112:22']
    local oswald='Oswald, Shepherd’s Muster inn (I-9)'
    local zaldon='Zaldon (H-9)'
    local blandine='Blandine, town side of the docks (I-9)'
    local celestina='Celestina, Goldsmithing Guild (G-8)'
    local function row(g,i,where,copy)
        local s=g.steps[i]
        s.where=where
        if copy then s.text=copy end
        return s
    end
    local function close(g,i,where,copy)
        row(g,i,where,copy).complete_when='This quest is listed as Completed in your game journal.'
    end
    local function related(g,key,name,relation,note)
        g.related_quests=g.related_quests or {}
        table.insert(g.related_quests,{key=key,name=name,relation=relation,note=note})
    end

    local offer=row(sea,1,'Yaya, below the Fishing Guild (H-9)','Reach Selbina/Rabao fame 2 and speak to Yaya below the Fishing Guild. Finish her opening scene and check that Under the Sea is Active. The public handler only offers it if fishing is enabled.')
    offer.complete_when='Under the Sea is listed as Active in your game journal.'
    row(sea,2,'Oswald (I-9), then Jimaida (H-9)','Speak to Oswald in the Shepherd’s Muster inn about his missing ring. Finish his scene, then go back to H-9 and finish Jimaida’s scene.')
    row(sea,3,zaldon,'Talk to Zaldon and finish his explanation about Fat Greedies before you start trading fish. This is separate from his Inside the Belly exchanges.')
    row(sea,5,zaldon,'Trade exactly one Fat Greedie and finish the scene. Either result uses up the fish. The public code rolls a 20% chance to find the ring per trade, not a 20% fishing catch rate. If it fails, catch another Fat Greedie. Stop once Etched Ring is in Key Items.')
    close(sea,6,oswald,'With Etched Ring in Key Items and one free Inventory slot, talk to Oswald. If the Amber Earring cannot be delivered, make room and speak again; the ring stays with you until success. Check the quest under Completed and verify the Amber Earring separately.')
    related(sea,'112:8','The Sand Charm','Unlocks Oswald’s follow-ups','Accept it in Mhaura for the Danceshroom request; finish it for the Shall Shell request.')
    related(sea,'112:21','The Gift','Oswald’s Danceshroom request','After Under the Sea closes, The Sand Charm may be Active or Completed.')
    related(sea,'112:22','The Real Gift','Oswald’s Shall Shell request','Both Under the Sea and The Sand Charm must be Completed. The Gift is not required.')

    row(sand,1,blandine,'At Windurst fame 2, talk to Blandine from the town side of Mhaura’s dock gate. If the scene does not start, step away from the boarding area toward town and talk again. This starts the conversation chain, not the Active journal entry.')
    row(sand,2,'Zexu, by Grimr at the dock (I-9); then Blandine','Find Zexu by Grimr near the dock and finish Zexu’s scene. Return to Blandine on the town side for her second scene. Grimr is a landmark, not a required quest conversation.')
    row(sand,3,celestina,'Go up to the Goldsmithing Guild in G-8. Speak to Celestina, finish her request and check that The Sand Charm is Active. At this point it can qualify you for The Gift once Under the Sea is Completed; The Real Gift still needs the charm turn-in.')
    close(sand,5,celestina,'Trade just one Sand Charm to Celestina. Do not add items or gil: the successful hand-in consumes the entire trade. Check the quest under Completed and verify the Map of Bostaunieux Oubliette separately. The pre-SOA reward override gives the map only; do not rely on extra rewards.')
    row(sand,6,blandine,'Blandine has optional follow-up dialogue after the quest closes. You can hear it or skip it; neither Oswald request needs this conversation.')
    sand.warnings[3]='Blandine’s first two quest scenes only start while you stand outside the boarding area. Move to the town side of the dock gate before both conversations.'
    sand.warnings[7]='Speak to the normal town NPCs: Blandine by the ferry dock and Celestina at the Goldsmithing Guild, not their cutscene stand-ins.'
    related(sand,'112:21','The Gift','Active or Completed qualifies','Also complete Under the Sea, then talk to Oswald for the Danceshroom request.')
    related(sand,'112:22','The Real Gift','Requires Sand Charm Completed','Also complete Under the Sea, then talk to Oswald for the Shall Shell request. The Gift is not required.')

    row(gift,1,oswald,'Complete Under the Sea and get The Sand Charm to Active or Completed; it does not need to be turned in. Speak to Oswald for the Danceshroom request, accept it and check that The Gift is Active. The offer requires fishing enabled in the public handler.')
    close(gift,3,oswald,'Keep one extra free Inventory slot before trading exactly one Danceshroom. The Sleep Dagger is granted before the mushroom is removed. If the reward fails, free a slot and retry the trade. Check The Gift under Completed and verify the Sleep Dagger separately.')
    related(gift,'112:22','The Real Gift','Separate Shall Shell request','This is not a prerequisite chain: finishing The Gift is optional. Finish Under the Sea and The Sand Charm to get the shell request.')

    row(real,1,oswald,'Complete both Under the Sea and The Sand Charm. Active Sand Charm is not enough, and The Gift is not required. Ask Oswald for the Shall Shell request, accept it and check that The Real Gift is Active. If you get another scene, finish it and talk again. The offer requires fishing enabled in the public handler.')
    close(real,3,oswald,'Keep one extra free Inventory slot before trading exactly one Shall Shell. The Glass Fiber Fishing Rod is awarded before the shell is removed. If the reward fails, free space and retry. Check The Real Gift under Completed and verify the rod separately.')

    for _,entry in ipairs({
        {sea,'Under_the_Sea'}, {sand,'The_Sand_Charm'}, {gift,'The_Gift'}, {real,'The_Real_Gift'},
    })do
        local g=entry[1]
        g.source.additional_urls=g.source.additional_urls or {}
        table.insert(g.source.additional_urls,'https://wiki.phoenix-xi.com/'..entry[2])
        g.source.attribution='Route reference: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted route wording under the same license.'
        g.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'
    end
end
-- Storage expansions: game journal closure and actual capacity are separate.
do
    local bags={
        {'104:27','I',30,'Phoenix Wiki lists Jeuno reputation 3; the exact live cutoff was not independently verified.'},
        {'104:28','II',35,'A PhoenixXI player reported Jeuno reputation 4 for Part II.'},
        {'104:29','III',40,'Public fame thresholds: base 1 or pre-SoA 5. Live requirement is unverified.'},
        {'104:30','IV',45,'Public fame thresholds: base 1 or pre-SoA 5. Live requirement is unverified.'},
    }
    local function related(g,key,name,relation,note)
        g.related_quests=g.related_quests or {}
        table.insert(g.related_quests,{key=key,name=name,relation=relation,note=note})
    end
    for n,b in ipairs(bags)do
        local g=assert(guides[b[1]])
        local start=b[3]
        local finish=start+5
        local prior=bags[n-1]
        local accept,trade,cap=g.steps[1],g.steps[3],g.steps[4]
        assert(accept.id=='accept' and trade.id=='trade' and cap.id=='verify')
        local npc='Bluffnix (H-9)'
        g.prerequisites[1]='Exactly '..start..' maximum Inventory slots, not free slots.'
        g.reward_summary='Inventory capacity '..start..' to '..finish..'; an existing Mog Satchel also gains 5 in the public source.'
        accept.where=npc
        accept.text='Speak to Bluffnix in Lower Jeuno (H-9) with exactly '..start..' maximum Inventory slots'..
            (prior and (' and Gobbiebag '..prior[2]..' completed') or '')..'. '..b[4]..
            ' Confirm this exact offer before gathering the four materials. Agree, then check that the quest is Active.'
        trade.where=npc
        trade.text='Trade exactly one of each of the four listed materials together, with no extras or gil. Finish the conversation and check this part under Completed. Check your actual bag size separately. The public script has no day wait or zone-out between eligible expansions.'
        trade.complete_when='This quest is listed as Completed in your game journal.'
        cap.text='Check that maximum Inventory capacity is now '..finish..'. The public source also adds 5 to an existing Mog Satchel, but does not create one. A Completed journal entry does not read either current container size.'
        cap.complete_when='The expected maximum Inventory capacity is manually confirmed.'
        local pin='21dff3a01128c1905fd794ae667429beeae30cb4'
        local code='https://github.com/phoenixffxi/Phoenix/blob/'..pin..'/scripts/quests/jeuno/'
        g.source.url=code..'The_Gobbiebag_Part_'..b[2]..'.lua'
        g.source.revision=pin
        g.source.confidence='Published source and offline addon checks; deployed settings are not independently verified.'
        g.source.note='An own Completed journal entry does not prove current maximum Inventory or Mog Satchel capacity.'
        g.source.additional_urls={code..'helpers.lua','https://wiki.phoenix-xi.com/Bluffnix'}
        g.cross_checks=g.cross_checks or {}
        table.insert(g.cross_checks,{url='https://wiki.phoenix-xi.com/Bluffnix',note='Bluffnix’s Lower Jeuno H-9 location.'})
    end
    related(assert(guides['104:30']),'104:74','The Gobbiebag Part V','Next Inventory expansion','Start by verifying 50 maximum Inventory slots, then check Bluffnix for the next offer.')

    local safe={
        {'112:100','Give a Moogle a Break','Mog’s Kind Master','give_a_moogle_a_break'},
        {'112:101','The Moogle Picnic','Mog’s Exceptionally Kind Master','the_moogles_picnic'},
        {'112:102','Moogles in the Wild','Mog’s Loving Master','moogles_in_the_wild'},
    }
    for n,b in ipairs(safe)do
        local g=assert(guides[b[1]])
        local a,z=g.steps[2],g.steps[5]
        assert(a.id=='step2' and z.id=='step5')
        a.text=a.text..' For optional timing notes, open Pinned > Mog House | beds, waits & Moghancements > Mog Safe expansion checks. These are player notes, not server readiness checks.'
        z.title='Finish the Moogle’s return scene'
        z.text='Speak to your Moogle after the wait and re-entry, and finish the return scene. Check the quest under Completed. The public source awards '..b[3]..
            ' and then attempts +10 for both Mog Safe containers. Verify your actual accessible capacities separately; the journal does not read sizes. No reward item or free Inventory slot is needed.'
        z.complete_when='This quest is listed as Completed in your game journal.'
        local before,after=safe[n-1],safe[n+1]
        if before then related(g,before[1],before[2],'Required Mog Safe expansion','Finish the previous expansion before requesting this one.') end
        if after then related(g,after[1],after[2],'Next Mog Safe expansion','Check the next bed, home-nation fame and exact trade pair before setting up.') end
        table.insert(g.source.additional_urls,'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/modules/era/lua/quests/otherareas/'..b[4]..'.lua')
    end
end
-- Travel scrolls: keep field and item attestations separate from journal closure.
do
    local warp,golem,dem,mea,holla,vahzl=guides['88:25'],guides['96:63'],guides['88:49'],guides['96:64'],guides['80:82'],guides['80:83']
    local eperdur='Eperdur, Cathedral upper floor (M-7)'
    local virnage='Virnage, Bat’s Lair Inn back room (I-5)'
    local gantineux='Gantineux, upper hostelry (E-10, north map)'
    local shantotto='Shantotto (K-7)'
    local function row(g,i,where,copy)
        local s=g.steps[i]
        s.where=where
        if copy then s.text=copy end
        return s
    end
    local function close(g,i,name,where,text)
        row(g,i,where,text..' Check the quest under Completed and verify the '..name..' scroll separately.').complete_when=
            'This quest is listed as Completed in your game journal.'
    end
    local function related(g,key,name,relation,note)
        g.related_quests=g.related_quests or {}
        table.insert(g.related_quests,{key=key,name=name,relation=relation,note=note})
    end
    local function sources(g,...)
        g.source.additional_urls=g.source.additional_urls or {}
        for i=1,select('#',...)do
            table.insert(g.source.additional_urls,(select(i,...)))
        end
    end
    local wiki='https://wiki.phoenix-xi.com/'
    local github='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/'
    for _,g in ipairs({warp,golem,dem,mea,holla,vahzl})do
        g.source.attribution='Route references: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted route wording under the same license where used.'
        g.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'
    end

    warp.source.url=github..'quests/bastok/Mean_Machine.lua'
    warp.source.revision='21dff3a01128c1905fd794ae667429beeae30cb4'
    warp.source.note='Fresh journal status is independent of Slime Oil ownership and any current Warp scroll or learned spell.'
    warp.steps[2].text='Bring one Slime Oil from any source and put it in Inventory. If you want to farm it near Bastok, Korroloka Tunnel Jellies list it as a possible drop. You do not need to personally kill a slime to hand it in.'
    close(warp,3,'Warp','Unlucky Rat (G-7)','With one free Inventory slot, trade exactly one Slime Oil to Unlucky Rat in Metalworks. Do not add extras or gil. If the reward does not arrive because your bag is full, free space and retry the trade.')
    sources(warp,wiki..'Mean_Machine',wiki..'Jelly')

    row(golem,1,shantotto,'Complete Curses, Foiled...Again!? and zone afterward. On main job level 10+ with Windurst fame 4, agree to help Shantotto at K-7 and finish the scene. The Total Loser title by itself is not acceptance. Check the Active log before travelling.')
    row(golem,2,'Torino-Samarino, Beaucedine tower (I-7)','At the Beaucedine H-9 fork, go east and take the I-8 slope down, then head north to the I-7 tower. Agree to carry Shantotto’s New Spell and check your Key Items. If it spoils, talk to Torino-Samarino with the Ex-Spell so he removes it, then speak again on the next Vana’diel date for a replacement. No extra zone is needed for this replacement.')
    row(golem,3,'Northwest Cermet Door (F-6, map 2)','From Torino’s tower go south to I-9, down the slope, east toward J-9, then north past the tower and frozen pond. Descend the J-6 slope and head north to Fei’Yin. Avoid fights while carrying the New Spell. Examine the Cermet Door at F-6 on map 2 and finish Rukususu’s scene. If you got the spoiled-spell scene, return to Torino for a replacement.')
    close(golem,4,'Warp II',shantotto,'After the successful Cermet Door scene, leave one free Inventory slot and return to Shantotto in Windurst Walls. If no scroll is awarded, make room and speak again.')
    related(golem,'96:33','Curses, Foiled...Again!?','Required quest','Complete the second Curses, Foiled Again quest and zone before returning to Shantotto for Warp II.')
    sources(golem,wiki..'Curses%2C_Foiled_A-Golem%21%3F')

    row(dem,1,virnage,'On main job level 10+ with Bastok fame 4, talk to Virnage in the back room of the Bat’s Lair Inn and agree to help. Finish the scene and confirm Altana’s Sorrow is Active.')
    row(dem,2,'First-floor room (G-8/H-8)','Enter Garlaige Citadel from Sauromugue Champaign. Stay on the first floor; watch for holes. Find the quest ??? in the G-8/H-8 room, examine it and check for the Bucket of Divine Paint in Key Items before leaving.')
    row(dem,3,virnage,'Return to Virnage in Bastok Mines. Talk with the paint in Key Items and finish his scene. Verify the Letter from Virnage before going to San d’Oria.')
    close(dem,4,'Teleport-Dem',eperdur,'Bring the Letter from Virnage to Eperdur upstairs in the Cathedral. Leave a free Inventory slot, talk and finish the scene. If the reward fails, make room and speak again; the letter remains until successful closure.')
    dem.warnings[3]='The paint is in a first-floor room, not the lower passages. The map anchor is a published route reference; live movement is unverified.'
    sources(dem,wiki..'Altana%27s_Sorrow')

    row(mea,1,gantineux,'On main job level 10+ with Windurst fame 4, speak to Gantineux in the upper hostelry and agree to help. Check the Spirit Incense in Key Items before setting out; the Active journal alone is not this checkpoint.')
    row(mea,2,'Brazier ??? on map 2: D-5, I-7, I-10 or M-6','Check the three usual Batallia entrances for the I-7, I-10 and M-6 rooms. For D-5, enter the northwest Batallia ledge at F-5 from Beaucedine Glacier. With Spirit Incense, examine the active brazier ???. A foul-smell message is expected; if the incense is gone, continue. The target moves after use, so recheck the other locations if someone reached it first.')
    row(mea,3,gantineux,'Once the incense has been used, return to Gantineux in the upper hostelry for his letter. Confirm Gantineux’s Letter in Key Items before leaving Windurst.')
    close(mea,4,'Teleport-Mea',eperdur,'Take Gantineux’s Letter to Eperdur upstairs in the Cathedral, leaving one free Inventory slot. Talk and finish the scene. If your bag is full, make room and speak again; the letter is kept until successful closure.')
    mea.warnings[3]='Three usual Batallia entrances reach the I-7/I-10/M-6 candidates; the elevated F-5 route via Beaucedine reaches D-5. Published references disagree on some of the three ordinary exterior grid labels.'
    sources(mea,wiki..'Acting_in_Good_Faith',github..'zones/The_Eldieme_Necropolis/Zone.lua')

    row(holla,1,eperdur,'On main job level 10+ with San d’Oria fame 4, speak to Eperdur upstairs and agree to carry the seal. Verify Seal of Banishing in Key Items before setting out.')
    row(holla,2,'??? behind the lower-area shed (G-8)','Enter Gusgen Mines from Konschtat Highlands. The reference route takes the first central gate, then the next western gate; follow the left wall and take the drop into the lower area. Examine the quest ??? behind the G-8 shed, not the unrelated RSE monster target. The seal disappears after the interaction; check that before returning.')
    close(holla,3,'Teleport-Holla',eperdur,'Return to Eperdur after placing the seal with one free Inventory slot. Speak to him and finish the scene. If the scroll is not granted, free a slot and speak again. To start Sorcery of the North afterward, leave and re-enter Northern San d’Oria.')
    related(holla,'80:83','Sorcery of the North','Next Eperdur quest','After Healing the Land completes, zone and return to Eperdur upstairs for the Fei’Yin tome request.')
    sources(holla,github..'zones/Gusgen_Mines/npcs/qm3.lua',wiki..'Gusgen_Mines')

    row(vahzl,1,eperdur,'Complete Healing the Land, then leave and re-enter Northern San d’Oria before asking Eperdur upstairs. Agree to find the tome and check the Active journal. The published follow-up has no separate fame or main-level check.')
    row(vahzl,2,'Treasure Chest in Fei’Yin (variable spawn)','While Sorcery of the North is Active, bring a Fei’Yin Chest Key to an unopened Treasure Chest. Use one key on the Chest, not a Coffer; stand within 2 yalms and do not try while weakened. Verify the Fei’Yin Magic Tome in Key Items before leaving.')
    close(vahzl,3,'Teleport-Vahzl',eperdur,'Return to Eperdur with the tome and one free Inventory slot. Finish the reward scene. If delivery fails, free space and retry; successful reward delivery consumes the tome.')
    related(vahzl,'80:82','Healing the Land','Required quest','Complete it and zone before accepting this follow-up.')
    sources(vahzl,github..'zones/FeiYin/npcs/Treasure_Chest.lua')
end
-- Thief artifact route references and literal journal closes only.
do
    local a,b,c=guides['96:69'],guides['96:70'],guides['96:71']
    local nanaa='Nanaa Mihgo (J-3)'
    local harnek='Harnek, inside Tenshodo HQ (J-7)'
    local elfriede='Elfriede, Shepherd’s Muster inn (J-9)'
    local sniggnix='Sniggnix, back of Muckvix’s Junk Shop (H-10)'
    local hagain='Hagain, upstairs at the Sailor’s Stay (H-8)'
    local function row(g,i,where,copy)
        local s=g.steps[i]
        if where then s.where=where end
        if copy then s.text=copy end
        return s
    end
    local function close(g,i,where,copy)
        row(g,i,where,copy).complete_when='This quest is listed as Completed in your game journal.'
    end
    local function related(g,key,name,relation,note)
        g.related_quests=g.related_quests or {}
        table.insert(g.related_quests,{key=key,name=name,relation=relation,note=note})
    end
    a.prerequisites[2]='Arrange Tenshodo HQ access in Lower Jeuno for Harnek after accepting. It is not part of Nanaa’s opening check.'
    row(a,1,nanaa,'Start on THF main at the AF1 level (public default 40). Speak to Nanaa Mihgo in Windurst Woods and finish the scene. Check Letter from the Tenshodo in Key Items. You can start this before arranging access to the HQ.')
    row(a,2,harnek,'Use the Tenshodo entrance in Neptune’s Spire. Once inside the HQ, speak to Harnek at J-7 with Nanaa’s letter. Finish his scene and check for the Tenshodo Envelope before heading to Selbina.')
    row(a,3,elfriede,'Speak to Elfriede at the inn and finish the Sneaking Tiger scene before trading the stew.')
    row(a,5,elfriede,'Return to the same inn and trade exactly one Quadav Stew by itself. Finish the scene and confirm the Signed Envelope; a stew in Inventory is not the signed hand-in.')
    close(a,6,harnek,'Return to Harnek with the Signed Envelope and a free Inventory slot. Speak to him and finish the scene. If the reward fails, clear space and try again. Check the quest under Completed and verify Marauder’s Knife separately.')
    related(a,'104:17','Tenshodo Membership','HQ access','If you still need to arrange Tenshodo access, see the membership routes before visiting Harnek.')
    related(a,'96:70','As Thick as Thieves','Next Thief artifact quest','After AF1 closes, return to Nanaa on eligible THF main (public AF2 default 50).')

    row(b,1,nanaa,'After The Tenshodo Showdown, speak to Nanaa on THF main at the AF2 level (public default 50). Agree and check for the Gang Whereabouts Note and both Forged Envelopes. Do either envelope branch first; no Marauder’s Knife equipment check is coded.')
    row(b,2,'Sauromugue Champaign tower ??? targets','Examine the tower ??? targets until the active one spawns Climbpix Highrise. The candidate is redrawn on the next Vana’diel date, so you can recheck accessible towers rather than force a gate you cannot cross. Defeat Climbpix and verify the Grapnel in Inventory.')
    row(b,3,'Climbing tower ??? (I/J-7, qm2)','Go to the I/J-7 tower even if Climbpix appeared elsewhere. Unequip every slot from Main through Back, including ammo and accessories, then trade exactly one Grapnel to that tower’s ???. Finish the scene for the First Signed Forged Envelope.')
    row(b,4,sniggnix,'Find Sniggnix in the back of Muckvix’s Junk Shop. Finish his challenge dialogue and agree to the next stage before heading to Dangruf Wadi. Optional same-trip stop: visit Guslam (H-8) in Upper Jeuno on main-job THF 50+ to start Borghertz’s Sneaky Hands if no other Borghertz hands quest is active. As Thick as Thieves can still be Active; you do not need its reward first.')
    row(b,5,'Saltvix F-7 → Grasswix F-4/5 → Eggblix E-12','Win in order. Saltvix: trade one Rock Salt to the F-7 ??? on the west edge of the G-7 room. Grasswix: trade one Gausebit Wildgrass at the F-4/5 tunnel exit. Eggblix: take the hidden passage through the F-11 west wall, drop through the hole and go south to E-12; trade one Lizard Egg. Bring spares: losses consume the item but let you retry the current game, not restart all three.')
    row(b,6,'North Gustaberg waterfall, south bank','After all three wins, ride the J-3 geyser in Dangruf Wadi and follow the upper path into North Gustaberg. Head east on the south bank to the waterfall. Examine the ??? for Gambilox Wanderling, defeat it, then examine the same spot again for Regal Die. It does not come from the loot pool; bring help and keep a free main Inventory slot. If your bag is full when you check after the fight, free a slot and examine the same spot again.')
    row(b,7,sniggnix,'Return to Sniggnix and trade exactly one Regal Die. Finish the scene and verify the Second Signed Forged Envelope before going back to Nanaa.')
    close(b,8,nanaa,'Bring both Signed Forged Envelopes to Nanaa and leave a free Inventory slot. Talk and finish the scene. If the reward fails, make room and speak again. Check the quest under Completed and verify Rogue’s Bonnet separately.')
    related(b,'96:71','Hitting the Marquisate','Next Thief artifact quest','After AF2 is marked Completed, leave and re-enter Windurst Woods, then speak to Nanaa Mihgo on eligible THF main. You need to zone, not wait for a new day.')

    row(c,1,'Boytz (H-7), Bastok Mines; bring four Quake Grenades',
        'Bring four Quake Grenades, not ordinary Grenades, and one ordinary Pickaxe. Boytz in Bastok Mines (H-7) is a public-source Pickaxe vendor. Leave space for the Rare/Exclusive coal and eventual boots, and bring help for Chandelier.')
    row(c,2,nanaa,'Once As Thick as Thieves shows Completed, leave and re-enter Windurst Woods to unlock the next offer. Speak to Nanaa Mihgo on THF main at the AF3 level (public default 50), finish the scene, and verify Cat Burglar’s Note.')
    row(c,3,'Yatniel, south of the gem shop (G-10)','Talk to Yatniel, then trade exactly four Quake Grenades together and nothing else. One normal synth (Alchemy 58, Smithing 29) yields four. A high-quality synth yields more of the same item; split off exactly four for this trade. Finish his handover and do not trade another set: his handler can take four again. This branch and Hagain’s can be done in either order.')
    row(c,4,hagain,'Speak to Hagain upstairs at the Sailor’s Stay and verify Bomb Incense in Key Items. This starts the Garlaige trail. Arrange helpers for the first Banishing Gate and the Chandelier fight.')
    local trail={
        {'Ceiling ??? near the first gate (I-9)','From the Garlaige entrance head southeast toward the first Banishing Gate and look up for the I-9 ceiling target.'},
        {'Ceiling ??? farther west (H-9)','Head west to the H-9 ceiling target.'},
        {'Ceiling ??? west of the intersection (F-9)','Pass the first Banishing Gate; take the F-9 target just west of the intersection. If the gate is closed, coordinate all four floor switches with helpers.'},
        {'Ceiling ??? across the hall (F/G-9)','Cross the hall east to the next target.'},
        {'Ceiling ??? back toward the gate (G-8/9)','Head back toward the gate for the G-8/9 target.'},
        {'Ceiling ??? north of the prior spot (G-7)','Head north to the G-7 target.'},
    }
    for i,t in ipairs(trail)do
        row(c,4+i,t[1],t[2]..' Examine it with Bomb Incense and choose to use it. Finish the scene and confirm the presence moved; declining leaves you here. Do not trade an item.')
    end
    row(c,11,'Final ceiling ??? (I-6)','Head east to the I-6 target after all six scenes. Agree to use the incense, then wait five seconds. Be ready to establish enmity at spawn: unclaimed proximity aggro can trigger Self-Destruct and disable drops. Defeat Chandelier and confirm the Lump of Chandelier Coal in Inventory. If it is already up or just died, wait for the shared ten-minute death cooldown.')
    row(c,12,hagain)
    row(c,13,nanaa)
    close(c,14,nil,'Finish Nanaa’s final instruction first. At the quest ???, trade exactly one ordinary Pickaxe by itself; clicking without a trade will not do it. Leave a free slot and finish the scene. If the reward fails, clear space and retry the trade. Check the quest under Completed and verify Rogue’s Poulaines separately.')
    c.warnings[8]='Garlaige grid route is a published player reference. Bring helpers for the first Banishing Gate: keep all four floor switches held until it opens, then cross during its 30-second opening. Do not assume the Weighted Stones solo shortcut works under pre-Abyssea rules.'
    related(c,'96:70','As Thick as Thieves','Required quest','Complete AF2 before requesting AF3.')
    local wiki='https://wiki.phoenix-xi.com/'
    for _,r in ipairs({{a,'The_Tenshodo_Showdown'},{b,'As_Thick_as_Thieves'},{c,'Hitting_the_Marquisate#Garlaige_Citadel'}})do
        local g=r[1]
        g.source.additional_urls=g.source.additional_urls or {}
        table.insert(g.source.additional_urls,wiki..r[2])
        g.source.attribution='Route references: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted route wording under the same license.'
        g.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'
    end
end
-- Classic beginner route choices, without new checklist or detection semantics.
do
    local elder,old,member,road=guides['112:24'],guides['112:10'],guides['104:17'],guides['104:91']
    local wiki='https://wiki.phoenix-xi.com/'
    local revision='21dff3a01128c1905fd794ae667429beeae30cb4'
    local code='https://github.com/phoenixffxi/Phoenix/blob/'..revision..'/scripts/quests/'
    local faursel='Faursel, inside the Tenshodo HQ (J-8)'
    local function step(g,id)
        for _,s in ipairs(g.steps)do if s.id==id then return s end end
        error('Missing starter guide step '..id)
    end
    local function related(g,key,name,relation,note)
        g.related_quests=g.related_quests or {}
        table.insert(g.related_quests,{key=key,name=name,relation=relation,note=note})
    end
    local function source(g,path,...)
        g.source.url=code..path
        g.source.revision=revision
        g.source.confidence='Published route and quest handlers; deployment and live tracking are not independently verified.'
        g.source.additional_urls=g.source.additional_urls or {}
        for i=1,select('#',...)do
            table.insert(g.source.additional_urls,wiki..(select(i,...)))
        end
    end
    local function handin(g,n,npc,item,where)
        step(g,'trade-'..n).text='Farm reference: '..where..'. Bring the listed drop, then trade just one '..item..' to '..npc..
            ' when requested. Finish the conversation before moving on.'
    end

    handin(elder,1,'Isacio','Magicked Skull','Ghouls in Valkurm Dunes or Gusgen Mines can drop Magicked Skull')
    handin(elder,2,'Isacio','Damselfly Worm','Damselflies in Valkurm Dunes can drop Damselfly Worm')
    handin(elder,3,'Isacio','Crab Apron','Snippers in Valkurm Dunes can drop Crab Apron')
    handin(old,1,'Vera','Wild Rabbit Tail','Mighty Rarabs in Buburimu Peninsula can drop Wild Rabbit Tail')
    handin(old,2,'Vera','Dhalmel Saliva','Bull Dhalmels in Buburimu Peninsula can drop Dhalmel Saliva')
    handin(old,3,'Vera','Bloody Robe','Buburimu Bogies can drop Bloody Robe; the public spawn data lists them at night')
    for _,g in ipairs({elder,old})do
        g.source.note='Choose only one support-job route. A receipt does not establish individual hand-ins or another quest’s materials.'
        table.insert(g.warnings,'These three drops are Rare/Ex. Turn them in one by one here, not as a set. If you later choose the six-item Boarding Permit route, collect a new copy of each item consumed here.')
        related(g,'104:91','The Road to Aht Urhgan','Later use of the same drops','The optional beginner permit route uses both trios. This does not require completing both support-job quests.')
    end
    source(elder,'otherAreas/Elder_Memories.lua','Elder_Memories','Magicked_Skull','Damselfly_Worm','Crab_Apron')
    source(old,'otherAreas/The_Old_Lady.lua','The_Old_Lady','Wild_Rabbit_Tail','Dhalmel_Saliva','Bloody_Robe')
    table.insert(old.source.additional_urls,'https://github.com/phoenixffxi/Phoenix/blob/'..revision..'/data/zones/buburimu_peninsula/mobs.yaml#L82-L103')

    local membership=step(member,'membership')
    membership.text=membership.text..' For Aht Urhgan access, continue inside this same Tenshodo HQ to Faursel (J-8). Ghebi does not give the Boarding Permit.'
    related(member,'104:91','The Road to Aht Urhgan','Separate permit quest','With Tenshodo access, visit Faursel at J-8 inside headquarters. Membership itself is not the permit.')
    source(member,'jeuno/Tenshodo_Membership.lua','Tenshodo_Membership','Faursel')
    member.source.note='The invite and application are alternative routes. Membership and current Member’s Card are distinct from the later Boarding Permit.'

    step(road,'tenshodo').text='Use Tenshodo Membership or the invite route at Ghebi’s Neptune’s Spire counter (I-7). Then enter the same HQ and continue to Faursel at J-8.'
    local accept=step(road,'accept')
    accept.text='Choose the blank third option with Faursel, hear him out, then speak again. For items, review a list and finish by choosing to think about it; viewing the list alone does not accept the quest. For the separate payment route, choose the 500,000-gil payment option. Check the quest is Active before leaving.'
    local items=step(road,'items')
    items.text='Beginner route: trade one each of all six together. Valkurm trio: Damselfly Worm from Damselflies, Crab Apron from Snippers, and Magicked Skull from Ghouls (Gusgen Mines also lists Ghouls). Buburimu trio: Wild Rabbit Tail from Mighty Rarabs, Dhalmel Saliva from Bull Dhalmels, and Bloody Robe from nighttime Bogies. All six are Rare/Ex. If your support-job quest consumed three, collect those three again; don’t try to stock spare copies before the hand-ins.\n\nOther item routes: one each of Jade Cryptex, Silver Engraving and Thirteen-Knot Quipu (they are consumed; pick another route if saving them for Garrison); the Carmine/Cyan/Gray chip set; or one eligible coffer key/testimony. Choose one whole route and confirm Faursel’s list, not a mixture. The paid route does not require any items.'
    local wait=step(road,'wait')
    wait.text='After your item hand-in or accepted payment, leave Lower Jeuno and return once the next Vana’diel date starts. This is not Japanese midnight. The guide’s optional clock is only an item-route estimate; do not use it as proof of readiness or for the paid route.'
    wait.hint='Next Vana’diel day AND re-enter Lower Jeuno. Guide timer: item route only.'
    local permit=step(road,'permit')
    permit.where=faursel
    permit.hint='Paid route: get the permit in Wajaom, then return to Faursel to close the quest.'
    permit.text='Item route: finish Faursel’s reward scene and check for the Boarding Permit and a Completed journal entry. Paid route: Faursel warps you to Wajaom Woodlands. The Permit is granted on arrival, but the quest is still Active. Return to Faursel in Lower Jeuno and finish the separate closing scene. The Permit alone does not confirm that last conversation.'
    local ferry=step(road,'ferry')
    ferry.title='Optional travel: take the ferry from Mhaura'
    ferry.hint='Paid route still Active? Finish with Faursel first. Ferry is optional.'
    ferry.text='If you paid and the quest is still Active after getting the Permit, go back to Faursel to finish it. The ferry is optional travel, not a quest requirement. For the boat route, take the Aht Urhgan-bound ship from Mhaura, not the Selbina ferry. Arriving in Whitegate does not make you a mercenary; Naja and the early missions are separate.'
    related(road,'112:24','Elder Memories','Valkurm trio farm reference','This is one support-job route, not a permit prerequisite.')
    related(road,'112:10','The Old Lady','Buburimu trio farm reference','This is the alternative support-job route, not a permit prerequisite.')
    source(road,'jeuno/The_Road_to_Aht_Urhgan.lua','The_Road_to_Aht_Urhgan','Faursel')
    road.source.note='Item-route finish grants the Permit and closes the quest. Paid Wajaom arrival grants the Permit first; the later Faursel return closes the quest. The optional ferry is never closure proof.'
end
-- White Mage artifact walkthroughs; closure is separate from present gear/Key Items.
do
    local af1,af2,af3,hands=guides['80:87'],guides['80:88'],guides['80:89'],guides['104:46']
    local church='Narcheral, Cathedral upstairs (M-6)'
    local door='Prince Regent’s Room door (H-8 courtyard)'
    local guslam='Guslam, armor shop (H-8)'
    local box='Old box ??? (H-8)'
    local wiki='https://wiki.phoenix-xi.com/'
    local repo='https://github.com/phoenixffxi/Phoenix/blob/live/'
    local function row(g,i,where,copy)
        local s=g.steps[i]
        if where then s.where=where end
        if copy then s.text=copy end
        return s
    end
    local function close(g,i,where,copy)
        row(g,i,where,copy).complete_when='This quest is listed as Completed in your game journal.'
    end
    local function related(g,key,name,relation,note)
        g.related_quests=g.related_quests or {}
        table.insert(g.related_quests,{key=key,name=name,relation=relation,note=note})
    end
    local function sources(g,...)
        g.source.additional_urls=g.source.additional_urls or {}
        for i=1,select('#',...)do table.insert(g.source.additional_urls,(select(i,...))) end
    end

    row(af1,1,church,'On WHM main at the AF1 level (public default 40), speak to Narcheral upstairs in the Northern San d’Oria Cathedral. Finish the scene and check that Messenger From Beyond is Active.')
    row(af1,2,'Secret Beach wall ??? near Song Runes (B-8)','Go to the northwest Secret Beach in Valkurm Dunes. Look for the wall ??? near the Song Runes, not the runes themselves. The public zone script shows it from 18:00 to 04:59 Vana’diel time. Examine it while the quest is Active and bring help for Marchelute if needed.')
    row(af1,3,'Marchelute at Secret Beach (B-8)','Defeat Marchelute and make sure Tavnazia Pass reaches your Inventory. It is on the published loot table; a defeat alone is not this item check.')
    close(af1,4,church,'Return to Narcheral with the pass and a free Inventory slot. Trade exactly one Tavnazia Pass by itself. If the reward fails, the pass is kept; free a slot and retry. Check the quest under Completed and verify Blessed Hammer separately.')
    af1.warnings[5]='The published Valkurm loot table lists Tavnazia Pass on Marchelute. Make sure it reaches Inventory before leaving.'
    related(af1,'80:88','Prelude of Black and White','Next White Mage artifact quest','After AF1 closes, use the Prince Regent’s Room door as eligible WHM main (public AF2 default 50).')
    sources(af1,wiki..'Messenger_From_Beyond',repo..'scripts/zones/Valkurm_Dunes/Zone.lua#L8-L19',repo..'data/zones/valkurm_dunes/mobs.yaml#L1362-L1369')

    row(af2,1,door,'After Messenger From Beyond, go to the small H-8 courtyard in Chateau d’Oraguille on WHM main at the AF2 level (public default 50). Examine the door to the Prince Regent’s Room and finish the scene. Narcheral is the later turn-in, not the starter.')
    row(af2,2,'One Yagudo Holy Water and one ordinary Moccasins','Prepare exactly one Yagudo Holy Water and one normal-quality Moccasins in Inventory. Public Castle Oztroja data lists the water on Yagudo Abbots and the Moccasins on Yagudo Prelates or Priors; do not expect both from Abbots. Existing items work. Ordinary Holy Water and Moccasins +1 do not count.')
    close(af2,3,church,'With an extra free Inventory slot, trade the two exact items together to Narcheral. The public quest grants Healer’s Duckbills before consuming the pair. If the bag is full, clear a slot and retry. Check the quest under Completed and verify the Duckbills separately.')
    af2.warnings[2]='Public Castle Oztroja data lists the water and footwear on different Yagudo. These are source examples, not guaranteed drops.'
    related(af2,'104:46',"Borghertz's Healing Hands",'Separate hands quest','Guslam may offer it while Prelude is Active or Completed, on WHM main at 50+ if no other Borghertz hands quest is active.')
    related(af2,'80:89','Pieuje’s Decision','Next White Mage artifact quest','Complete Prelude before returning to the same Prince Regent’s Room door.')
    sources(af2,wiki..'Prelude_of_Black_and_White',repo..'data/zones/castle_oztroja/mobs.yaml#L551-L581',repo..'data/zones/castle_oztroja/mobs.yaml#L1126-L1248')

    row(af3,1,door,'After Prelude of Black and White, return to the Prince Regent’s Room door in the H-8 courtyard as eligible WHM main (public AF2 setting, default 50). Finish the royal scene and check the Active journal entry.')
    row(af3,2,'Dark Stalkers in The Eldieme Necropolis','Fight Dark Stalkers in The Eldieme Necropolis and confirm a Tavnazia Bell in Inventory before leaving. The bell is a listed drop, not guaranteed credit for a kill.')
    row(af3,3,'Fei’Yin entrance from Beaucedine Glacier','Zone directly into Fei’Yin from Beaucedine Glacier to get the story scene if you have not seen it; another arrival scene can take precedence. Finish the quest scene when offered. The bell interaction itself does not check that scene flag.')
    row(af3,4,nil,'Find this quest ??? in Fei’Yin and trade one Tavnazia Bell by itself to spawn Altedour I Tavnazia. A successful pop consumes the bell; the source refuses if the NM is already up or you already hold the mask. Bring help, defeat him and confirm the Tavnazian Mask in Inventory. No extra ??? visit after the kill is required.')
    close(af3,5,church,'Return with exactly one Tavnazian Mask and a free Inventory slot. Trade it by itself and finish Narcheral’s scene. If your bag is full, keep the mask and retry after making room. Check the quest under Completed and verify Healer’s Bliaut separately.')
    related(af3,'80:88','Prelude of Black and White','Required quest','Complete it before requesting the royal mission.')
    sources(af3,repo..'scripts/zones/FeiYin/Zone.lua#L30-L51',repo..'scripts/zones/FeiYin/npcs/qm1.lua#L10-L24',repo..'scripts/zones/Northern_San_dOria/npcs/Narcheral.lua#L10-L30')

    row(hands,1,guslam,'With Prelude of Black and White Active or Completed, speak to Guslam in Upper Jeuno (H-8) on WHM main at level 50+. No other Borghertz hands quest can be active. Finish the scene on WHM and check that this specific quest is Active.')
    row(hands,2,'Beadeaux Treasure Coffer (not a Chest)','For Old Gauntlets, use the Beadeaux Coffer Key on a Treasure Coffer in Beadeaux. Check the Key Items after its delayed opening. You do not need to stay on WHM for the gauntlets. The two optional WHM armor coffers are in different zones and do not replace this step.')
    row(hands,3,guslam)
    row(hands,4,'Upper Jeuno armor shop → Tenshodo HQ (J-8), first hands only','On your first-ever Borghertz hands quest, speak to Deadly Minnow at the Upper Jeuno armor shop, then Yin Pocanakhu at the Tenshodo HQ in Lower Jeuno (J-8). Carry 1,000 gil for Yin’s conversation payment; do not trade it. If a prior hands quest is Completed, follow Guslam directly to the Port Jeuno box instead; these two conversations are skipped.')
    row(hands,5,box)
    row(hands,8,box,'Leave a free Inventory slot. With Old Gauntlets and Shadow Flames, return to the same old box and finish the reward scene. Verify Healer’s Mitts separately. If the item fails to arrive, make room and try the box again.')
    close(hands,9,'Quest journal; check rewards and Key Items separately','Check Borghertz’s Healing Hands in your Completed journal. After a successful hand-in, also manually verify Healer’s Mitts and that the old gauntlets and flames from this run were removed. A historical Completed entry does not read your current gear or Key Items.')
    hands.warnings[3]='Optional WHM armor: Healer’s Pantaloons use the Crawlers’ Nest Treasure Coffer; Healer’s Cap uses the Garlaige Citadel Treasure Coffer. These are separate from the Beadeaux hands step. Be WHM main with this hands quest Active or Completed and that optional reward not already recorded. Keep Inventory space; the reward flag can be set before a delayed grant succeeds.'
    hands.warnings[4]='The journal confirms first-clear acceptance and completion only. Payment, first-time talks, battle, Key Items, and actual gear remain separate checks.'
    related(hands,'80:88','Prelude of Black and White','Accept or complete first','This does not require Prelude completed if you already accepted it.')
    sources(hands,wiki..'Borghertz%27s_Healing_Hands',wiki..'Guslam',wiki..'Yin_Pocanakhu',repo..'scripts/quests/jeuno/helpers.lua#L516-L535')

    for _,g in ipairs({af1,af2,hands})do
        g.source.attribution='Route references: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted route wording under the same license.'
        g.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'
    end
end
-- Blue Mage artifact routes and optional commissions. No new checkpoints or clocks.
do
    local beginnings,omens,transform=guides['128:21'],guides['128:22'],guides['128:23']
    local p='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/'
    local function related(g,key,name,relation,note)
        g.related_quests=g.related_quests or {}
        table.insert(g.related_quests,{key=key,name=name,relation=relation,note=note})
    end
    local function source(g,urls)
        g.source.checked='2026-11-23'
        g.source.confidence='Pinned public Phoenix scripts and route references; deployed settings and gameplay unverified.'
        g.source.additional_urls=urls
        g.source.attribution='Route references: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted route wording under the same license.'
        g.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'
    end
    local waoud='Waoud (J-10), Heretic’s Alley'
    local lathuya='Lathuya (F-8), upstairs'
    local waiting='Leave Whitegate and return after finishing the prior quest. The public base uses a 60-second wait from completion; the pre-Rhapsodies era module instead waits until Japanese midnight. Both require the area change. If Waoud still does not offer it after zoning and a minute, retry after the Japanese midnight boundary.'
    beginnings.steps[1].where=waoud
    beginnings.steps[1].text='Finish An Empty Vessel and Immortal Sentries. If Waoud still has the extra Blue Mage unlock scene, agree to hear it and finish it. Then return on BLU main at the AF1 level (public default 40). Use staging-point portals you already unlocked; otherwise reach those posts on foot.'
    beginnings.steps[2].where=waoud
    beginnings.steps[2].text='Speak to Waoud on BLU main and agree to the five-sentry request. Confirm Beginnings is Active. The public offer does not require paid fortune-telling.'
    beginnings.steps[3].where='Meyaada, Ilrusi Atoll Staging Point'
    beginnings.steps[3].text='At Ilrusi Atoll Staging Point in Arrapago Reef, talk to Meyaada on BLU main. Finish the scene and check Key Items for Brand of the Springserpent.'
    beginnings.steps[4].where='Daswil, Mamool Ja Staging Point'
    beginnings.steps[4].text='At Mamool Ja Staging Point in Bhaflau Thickets, talk to Daswil on BLU main. Finish the scene and check for Brand of the Skyserpent.'
    beginnings.steps[5].where='Nahshib, Dvucca Isle Staging Point (I-9)'
    beginnings.steps[5].text='At Dvucca Isle Staging Point in Caedarva Mire (I-9), talk to Nahshib on BLU main. Finish the scene and check for Brand of the Galeserpent.'
    beginnings.steps[6].where='Nareema, Azouph Isle Staging Point (K-9)'
    beginnings.steps[6].text='Leave Nashmau to the north and go through the Heavy Iron Gate at Caedarva Mire (K-9), or use the Azouph Isle portal if already unlocked. Talk to Nareema on BLU main and check for Brand of the Stoneserpent.'
    beginnings.steps[7].where='Waudeen, Halvung Staging Point'
    beginnings.steps[7].text='At Halvung Staging Point in Mount Zhayolm, talk to Waudeen on BLU main. Finish the scene and check for Brand of the Flameserpent.'
    beginnings.steps[8].where=waoud
    beginnings.steps[8].text='Return to Waoud on BLU main with all five brands and a free Inventory slot. Finish the scene and verify Beginnings is Completed; check the scimitar separately. To start Omens, leave and re-enter Whitegate and see its wait instructions.'
    related(beginnings,'128:22','Omens','Next Blue Mage artifact quest','Return to Waoud on eligible BLU main after the area change and the applicable wait.')
    source(beginnings,{'https://wiki.phoenix-xi.com/Beginnings',p..'scripts/quests/ahtUrhgan/An_Empty_Vessel.lua#L193-L225',p..'modules/era/lua/quests/ahturhgan/beginnings.lua'})

    omens.steps[1].where=waoud
    omens.steps[1].text=waiting
    omens.steps[2].where=waoud
    omens.steps[2].text='Speak to Waoud on BLU main at the AF2 level (public default 50). Finish the offer scene and confirm Omens is Active. The fight does not require you to stay on BLU main.'
    omens.steps[3].where='Decorative Bronze Gate'
    omens.steps[3].text='From Halvung Staging Point, pass the Mount Zhayolm gate at J-7 with the Cast Metal Plate. Go to the Mount Zhayolm G-7 entrance into Halvung, then leave Halvung at E-7 back into Mount Zhayolm and continue to Navukgo Execution Chamber. At the Decorative Bronze Gate select Omens; no item trade is required. You have 30 minutes and room for up to 18 players. One Flan starts; additional Flans can spawn with larger groups. Defeat them all and finish the victory scene for your own quest.'
    omens.steps[4].where=waoud
    omens.steps[4].text='After your credited win, speak to Waoud and finish the scene that grants the Sealed Immortal Envelope. Do not pay for an optional divination.'
    omens.steps[5].where=lathuya
    omens.steps[5].text='Take the envelope to Lathuya upstairs at F-8 in Whitegate. Talk to her and finish the fishing clue before going to Aydeewa. Do not trade the envelope.'
    omens.steps[6].where='Blank target by the lake, north of the Wajaom K-9 entry'
    omens.steps[6].text='Enter Aydeewa Subterrane from Wajaom Woodlands (K-9). Head north to the lake, select the unnamed target beside it and finish the scene. This is not the Bhaflau entrance or the BLU-unlock pool trigger.'
    omens.steps[7].where=lathuya
    omens.steps[7].text='Go back to Lathuya upstairs at F-8, with a free Inventory slot. If the reward fails, free a slot and speak to her again; do not redo the battlefield. Confirm Omens is Completed and verify the Magus Charuqs separately.'
    omens.warnings[5]='Alternative without the Cast Metal Plate: leave Nashmau east to Tyamah at Caedarva Mire J-10. Trade one Imperial Silver Piece or use the Captain Wildcat Badge or Remnants Permit. Inside, take the west blue porter and exit south into Mount Zhayolm at G-6. Follow the right wall through the tunnel, then the left wall to the same Halvung entrance at G-7.'
    related(omens,'128:21','Beginnings','Previous Blue Mage artifact quest','Complete the five-brand quest before this offer.')
    related(omens,'128:23','Transformations','Next Blue Mage artifact quest','Leave/re-enter Whitegate and clear the wait before Waoud’s divination. The next quest’s opening unlocks optional armor commissions.')
    source(omens,{'https://wiki.phoenix-xi.com/Omens',p..'scripts/battlefields/Navukgo_Execution_Chamber/omens.lua',p..'modules/era/lua/quests/ahturhgan/omens.lua'})

    transform.steps[1].where=waoud
    transform.steps[1].text=waiting..' Bring 1,000 gil for the opening divination and a free slot for the final reward.'
    transform.steps[2].where=waoud
    transform.steps[2].text='On BLU main at the AF3 level (public default 50), choose the 1,000-gil divination. Once Waoud points you to the gate, proceed there rather than paying again. The divination alone does not accept Transformations.'
    transform.steps[3].where='Imperial Whitegate (L-8)'
    transform.steps[3].text='Examine Imperial Whitegate at L-8 and finish its scene. Confirm Transformations is Active. This also unlocks the optional Magus armor orders from Lathuya at F-8 upstairs, before the fight.'
    transform.steps[4].where='Tyamah’s entrance, then the corridor before the porters'
    transform.steps[4].text='Leave Nashmau east to Tyamah at Caedarva Mire (J-10). Trade exactly one Imperial Silver Piece, or speak with the Captain Wildcat Badge or Remnants Permit to enter without paying. In the ruins walk south toward the room with two porters; finish the first automatic scene in the corridor before using a porter.'
    transform.steps[5].where='West blue porter, then the far passage'
    transform.steps[5].text='After finishing the first scene, take the west blue porter in that room. Continue south toward the far passage until the second scene starts; finish it before leaving. If it does not start, verify the first scene was finished. The public script requires the two approaches in order.'
    transform.steps[6].where='Blank target in the chamber near Nuimahn’s entrance'
    transform.steps[6].text='After both scenes, use the Dvucca Isle side of Caedarva Mire: from its staging point go south to Nuimahn (I-10), using the same entry fee or badge/permit rule. Inside, find the blank target in the northwest chamber. Examine the blank target and finish the opening scene to spawn Nepionic Soulflayer. Defeat it for your own quest; if already up, do not assume another spawn or credit.'
    transform.steps[7].where='Same blank target, near Nuimahn’s entrance'
    transform.steps[7].text='After a credited win, examine the same blank target with a free Inventory slot and finish the scene. If the reward fails, free a slot and use the same target again; no second fight is required for that retry. Confirm Transformations is Completed and check the Magus Keffiyeh separately.'
    transform.warnings[2]='Optional Magus armor is unlocked by the Imperial Whitegate scene, not the Soulflayer. At Lathuya (Whitegate F-8, upstairs), choose one piece, trade exactly its four materials together, then trade only the listed Imperial Mythril Pieces in a separate hand-in.'
    transform.warnings[3]='Armor pickup: after paying, change areas and return once the next Vana’diel date starts. Keep a free Inventory slot. If delivery fails, clear space and retry Lathuya without trading or paying again.'
    transform.warnings[4]='Another order: after successful pickup, change areas again. Base scripts use another Vana’diel date; the reviewed era module instead waits until Japanese midnight before the next order. It does not change the pickup wait. Deployment is not verified.'
    transform.warnings[6]='Magus Bazubands: 1 each Platinum Sheet, Velvet Cloth, Karakul Leather and Venom Potion; then 2 Imperial Mythril Pieces.'
    transform.warnings[7]='Magus Shalwar: 1 each Gold Chain, Velvet Cloth, Flan Meat and Imperial Silk Cloth; then 2 Imperial Mythril Pieces.'
    transform.warnings[8]='Magus Jubbah: 1 each Velvet Cloth, Chimera Blood, Karakul Cloth and Imperial Silk Cloth; then 4 Imperial Mythril Pieces.'
    related(transform,'128:22','Omens','Previous Blue Mage artifact quest','Complete the battlefield and Lathuya’s finish before the opening divination.')
    related(transform,'128:40','The Beast Within','Later Blue Mage limit quest','See its own level, testimony and era wait requirements after completing Transformations.')
    source(transform,{
        'https://wiki.phoenix-xi.com/Transformations','https://wiki.phoenix-xi.com/Omens',
        p..'scripts/zones/Alzadaal_Undersea_Ruins/Zone.lua#L6-L30',
        p..'scripts/zones/Caedarva_Mire/npcs/Tyamah.lua',
        p..'scripts/zones/Caedarva_Mire/npcs/Nuimahn.lua',p..'scripts/quests/hiddenQuests/Crafted_Magus_Artifact.lua',
        p..'modules/era/lua/quests/hiddenquests/crafted_magus_artifact.lua',
    })
end
-- Red Mage artifact routes. Only the owner's final journal entries are added to detection.
do
    local crimson,boots,peace=guides['80:84'],guides['80:85'],guides['80:86']
    local p='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/'
    local function src(g,refs)
        g.source.checked='2026-11-23'
        g.source.confidence='Pinned Phoenix quest and interaction sources; deployed configuration and gameplay unverified.'
        local used={}
        g.source.additional_urls=g.source.additional_urls or {}
        for _,v in ipairs(g.source.additional_urls) do used[v]=true end
        for _,v in ipairs(refs) do
            if not used[v] then table.insert(g.source.additional_urls,v);used[v]=true end
        end
    end
    local function link(g,key,name,relation,note)
        g.related_quests=g.related_quests or {}
        table.insert(g.related_quests,{key=key,name=name,relation=relation,note=note})
    end
    local journal='Completed in your game journal; check the reward in Inventory separately.'
    crimson.steps[1].text='Speak to Sharzalion in the Lion Springs Tavern (K-6) on RDM main at the AF1 level (default 40). Agree to his request and confirm The Crimson Trial is Active.'
    crimson.steps[2].text='Enter Davoi once the quest is Active. If you do not have the food and Purpleflash Brukdok is not already up, entry can spawn him. Defeat him and confirm you actually receive the Davoi Storage Key. The storage key is not the Davoi Chest Key.'
    crimson.steps[3].text='Find the named Storage Hole. It moves each Vana’diel day. Trade exactly one Davoi Storage Key to it and verify Orcish Dried Food in Key Items. Examining it alone does not grant the food.'
    crimson.steps[4].where='Sharzalion (K-6), Lion Springs Tavern'
    crimson.steps[4].text='Speak to Sharzalion again with the food in Key Items and one free Inventory slot. Do not use the trade window. If the reward does not fit, clear a slot and speak again; the food stays until successful completion. Confirm the journal, then verify your Fencing Degen separately.'
    crimson.steps[4].complete_when=journal
    link(crimson,'80:85','Enveloped in Darkness','Next Red Mage artifact quest','After completing this quest, see Curilla on eligible RDM main.')
    src(crimson,{p..'scripts/zones/Davoi/Zone.lua#L33-L54',p..'data/zones/davoi/mobs.yaml#L1342-L1370','https://wiki.phoenix-xi.com/The_Crimson_Trial'})

    boots.steps[1].text='After The Crimson Trial, speak to Curilla (I-9) on RDM main at the AF2 level (default 50). Agree and verify Old Pocket Watch in Key Items and Enveloped in Darkness in your active journal.'
    boots.steps[2].text='Speak to Pagisalis in the cathedral basement at M-6, then trade him one Velvet Cloth by itself. Finish the scene and verify Old Boots in Key Items. The watch has served its purpose; do not repeat the cloth trade.'
    boots.steps[3].title='Optional: hear Curilla’s purification clue'
    boots.steps[3].text='After the chapel, you may speak to Curilla (I-9) about the ghost and purification. If you want to go straight to Crawlers’ Nest with the Old Boots, skip this conversation and check this row manually to continue the guide.'
    boots.steps[3].complete_when='Hear Curilla’s optional clue, or mark this row manually if you skip it.'
    boots.steps[4].text='After receiving Old Boots from Pagisalis, use one Nest Chest Key on an ordinary Treasure Chest in Crawlers’ Nest, not a Treasure Coffer. Confirm Crawler Blood in Key Items before going to the burial spot.'
    boots.steps[5].text='With both Old Boots and Crawler Blood, examine the burial ??? and choose to bury them. Finish the scene. Both key items are removed at burial; you do not need to obtain them again while waiting.'
    boots.steps[6].text='Check the same burial spot after 30 real seconds in the base rules, or after the next Japanese midnight with the era wait. No extra zone change is required for either. Leave one free Inventory slot; if the reward fails, free space and retry at the same spot. Confirm Completed in the journal and verify the Warlock’s Boots separately.'
    boots.steps[6].complete_when=journal
    link(boots,'80:84','The Crimson Trial','Previous Red Mage artifact quest','Complete this before Curilla’s offer.')
    link(boots,'80:86','Peace for the Spirit','Next Red Mage artifact quest','Return to Curilla after picking up the boots and completing the quest.')
    src(boots,{p..'scripts/zones/Crawlers_Nest/npcs/Treasure_Chest.lua#L8-L20',p..'modules/era/lua/quests/sandoria/enveloped_in_darkness.lua','https://wiki.phoenix-xi.com/Enveloped_in_Darkness'})

    peace.steps[1].text='After completing Enveloped in Darkness, speak to Curilla (I-9) on RDM main at the AF2 level (default 50). Agree to investigate and confirm Peace for the Spirit is Active.'
    peace.steps[2].where='Sharzalion (K-6), Lion Springs Tavern'
    peace.steps[2].text='Speak to Sharzalion at the Lion Springs Tavern (K-6) and finish his first ghost briefing before entering Fei’Yin.'
    peace.steps[3].where='Miser Murphy, then the named Dry Fountain'
    peace.steps[3].text='After the briefing, enter Fei’Yin. If you have no Antique Coin, entry can spawn Miser Murphy. Bring healing for his Drain attacks; do not rely on Sleep or Silence. Get the Antique Coin from the fight and trade exactly one coin to the named Dry Fountain. Examining the fountain only gives a hint. Finish the trade scene.'
    peace.steps[4].where='Sharzalion, then Daggao (K-6), Lion Springs Tavern'
    peace.steps[4].text='Back at the tavern, talk to Sharzalion first, then finish Daggao’s scene. Do not leave for Garlaige until Daggao has sent you; the earlier conversations do not enable the Guardian Statue.'
    peace.steps[5].where='Oaken Box just beyond Banishing Gate #1'
    peace.steps[5].text='Arrange help for Banishing Gate #1. Its normal route uses four pressure plates and the gate stays open for 30 seconds. Find the named Oaken Box just beyond it. After Daggao, examine the box if you do not have a Nail Puller; fight the Guardian Statue and verify the drop. Bring healing and sustained damage rather than relying on Sleep or Stun. Trade one Nail Puller by itself to the box and finish the scene. Clicking while holding it is not a trade.'
    peace.steps[6].title='Enter Northern San d’Oria for the reward'
    peace.steps[6].where='Northern San d’Oria zone entrance'
    peace.steps[6].text='After the box trade, free at least one Inventory slot and enter Northern San d’Oria for the final scene. If your bag was full, free a slot, leave and re-enter the zone. Curilla’s dialogue is not the reward. Confirm Completed in the journal and verify the Warlock’s Chapeau separately.'
    peace.steps[6].complete_when=journal
    link(peace,'80:85','Enveloped in Darkness','Previous Red Mage artifact quest','Finish the boots quest before Curilla’s next offer.')
    src(peace,{
        p..'scripts/zones/Southern_San_dOria/npcs/Sharzalion.lua#L7-L40',p..'scripts/zones/Southern_San_dOria/npcs/Daggao.lua#L8-L22',
        p..'scripts/zones/FeiYin/Zone.lua#L12-L35',p..'scripts/zones/FeiYin/npcs/Dry_Fountain.lua#L10-L29',
        p..'scripts/zones/FeiYin/mobs/Miser_Murphy.lua#L8-L24',p..'scripts/zones/Garlaige_Citadel/npcs/Oaken_Box.lua#L10-L40',
        p..'scripts/zones/Garlaige_Citadel/Zone.lua#L43-L69',p..'scripts/zones/Garlaige_Citadel/mobs/Guardian_Statue.lua#L6-L24',
        p..'scripts/zones/Northern_San_dOria/Zone.lua#L17-L25',p..'scripts/zones/Northern_San_dOria/Zone.lua#L63-L70'
    })
end
-- Cooking-chain directions and the separate Qufim fishing quest. Keep manual routes separate from journal checks.
do
    local way,chase,valgeir,expert,clue,basics=guides['112:1'],guides['112:2'],guides['112:3'],guides['112:4'],guides['112:5'],guides['112:6']
    local hook=guides['104:71']
    local p='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/'
    local live='https://github.com/phoenixffxi/Phoenix/blob/live/'
    local rycharde='Rycharde upstairs at Sailors’ Stay (I-8)'
    local take='Take at Sailors’ Stay (I-8)'
    local chef='Valgeir at Shepherd’s Muster (I-9)'
    local function location(g,ids,text)
        for _,i in ipairs(ids) do g.steps[i].where=text end
    end
    local function source(g,refs)
        g.source.checked='2026-11-23'
        g.source.confidence='Published Phoenix quest handlers and reference walkthroughs; not in-game tested.'
        local used={}
        g.source.additional_urls=g.source.additional_urls or {}
        for _,v in ipairs(g.source.additional_urls) do used[v]=true end
        for _,v in ipairs(refs) do
            if not used[v] then table.insert(g.source.additional_urls,v);used[v]=true end
        end
    end
    local function related(g,key,name,relation,note)
        g.related_quests=g.related_quests or {}
        table.insert(g.related_quests,{key=key,name=name,relation=relation,note=note})
    end
    local function verified(g,step)
        g.steps[step].complete_when='Completed in your game journal; check your actual reward separately.'
    end

    location(way,{1,3},rycharde)
    way.steps[1].text='After Rycharde the Chef, wait through eight Vana’diel date changes and reach Windurst fame 3. Bring one Dhalmel Meat and one Beehive Chip before accepting upstairs at Sailors’ Stay (I-8). The delivery clock starts when you accept.'
    way.steps[3].text='Trade exactly one Dhalmel Meat and one Beehive Chip together. Complete the conversation. The full 1,500 gil base reward requires delivery before three elapsed Vana’diel days from acceptance, not merely three midnight crossings. Late still completes for 1,000 gil base.'
    way.warnings={'Bring both ingredients first. The three-day delivery deadline changes the gil, not whether a late turn-in can complete.'}
    verified(way,3)
    related(way,'112:2','Unending Chase','Next cooking quest','After this quest, wait eight Vana’diel date changes before returning to Rycharde.')
    source(way,{p..'scripts/quests/otherAreas/RQ2_Way_of_the_Cook.lua','https://wiki.phoenix-xi.com/Rycharde'})

    location(chase,{1,2,3},rycharde)
    chase.steps[1].text='After Way of the Cook, wait through eight Vana’diel date changes and reach Windurst fame 3. The seventh change is too early.'
    chase.steps[2].text='Talk to Rycharde upstairs in Sailors’ Stay (I-8) and accept. If you declined before, speak again for the follow-up offer. Confirm Unending Chase is active; there is no delivery deadline.'
    chase.steps[3].text='Trade exactly one Puffball by itself to Rycharde. Finish the conversation and confirm the journal. The date of this completion starts the wait for His Name is Valgeir.'
    chase.warnings={'No delivery deadline. After turn-in, wait three Vana’diel date changes for His Name is Valgeir.'}
    verified(chase,3)
    related(chase,'112:1','Way of the Cook','Previous cooking quest','Complete this and let eight Vana’diel dates change.')
    related(chase,'112:3','His Name is Valgeir','Next cooking quest','Return after the third Vana’diel date change.')
    source(chase,{'https://wiki.phoenix-xi.com/Rycharde'})

    location(valgeir,{1,2,5},rycharde)
    location(valgeir,{4},chef)
    valgeir.steps[1].text='After Unending Chase, wait for the third Vana’diel date change and reach Windurst fame 3. Then visit Rycharde upstairs at I-8.'
    valgeir.steps[2].text='Agree to the delivery. Verify that His Name is Valgeir is active and Aragoneu Pizza appears in Key Items; it does not need an Inventory slot.'
    valgeir.steps[3].where='Selbina by your available route'
    valgeir.steps[3].text='Travel to Selbina with the pizza key item. Felisa near the Mhaura dock offers a one-time optional scene before delivery, but plan fare and return travel; do not rely on it to grant transport.'
    valgeir.steps[4].text='Talk to Valgeir inside Shepherd’s Muster (I-9) with the Aragoneu Pizza in Key Items. Finish his scene; it removes the pizza. Do not try to trade inventory food.'
    valgeir.steps[5].text='Return to Rycharde upstairs in Mhaura (I-8) after Valgeir has taken the pizza. Finish his report and check the journal. Verify the Toraimarai Canal map separately. The pre-Adoulin module gives the map only; do not count on the base gil, fame or EXP.'
    valgeir.warnings={'Talk to deliver the pizza key item, then return to Mhaura. The one-time dock scene is optional; it is not a guaranteed ticket or free return.'}
    verified(valgeir,5)
    related(valgeir,'112:2','Unending Chase','Previous cooking quest','Complete the Puffball delivery first.')
    related(valgeir,'112:4','Expertise','Next cooking quest','Wait nine Vana’diel date changes, then speak to Take, not Rycharde.')
    source(valgeir,{'https://wiki.phoenix-xi.com/His_Name_is_Valgeir'})

    location(expert,{1,2,6},take)
    location(expert,{3,4,5},chef)
    expert.steps[1].text='After His Name is Valgeir, reach Windurst fame 3 and wait for nine Vana’diel date changes. The eighth change is too early.'
    expert.steps[2].text='Speak to Take at Sailors’ Stay (Mhaura I-8) and finish her scene to accept Expertise. Rycharde does not start this quest.'
    expert.steps[3].text='Go to Valgeir inside Shepherd’s Muster (Selbina I-9) for the recipe clue. Bring one Scream Fungus and one Land Crab Meat for the hand-in.'
    expert.steps[4].text='Trade exactly one Scream Fungus and one Land Crab Meat together to Valgeir. Finish the trade scene. It consumes the ingredients and starts the real-time cooking wait; another ingredient trade can consume a second set and restart it.'
    expert.steps[5].text='Wait 57 minutes 36 seconds from the ingredient scene, not merely until the next Vana’diel midnight. Talk to Valgeir again and verify Land Crab Bisque in Key Items.'
    expert.steps[6].text='Return to Take in Mhaura with the bisque and a free Inventory slot. If the Tableware Set does not fit, clear space and speak to Take again; you keep the bisque until success. Confirm Expertise in the completed journal and verify your reward separately.'
    expert.warnings={'Only Take starts and finishes Expertise. Do not trade the ingredients again while waiting or after collecting the bisque.'}
    verified(expert,6)
    related(expert,'112:3','His Name is Valgeir','Previous cooking quest','Complete the pizza delivery and Rycharde’s report first.')
    related(expert,'112:5','The Clue','Next cooking quest','After Expertise, reach fame 5 and wait eight Vana’diel date changes.')
    source(expert,{'https://wiki.phoenix-xi.com/Take','https://wiki.phoenix-xi.com/His_Name_is_Valgeir'})

    location(clue,{1,2,3},rycharde)
    clue.steps[1].text='After Expertise, reach Windurst fame 5 and wait through eight Vana’diel date changes. The seventh change is too early.'
    clue.steps[2].text='Speak to Rycharde upstairs at Sailors’ Stay (I-8) and accept The Clue. If you declined before, talk again. Confirm the active journal entry.'
    clue.steps[3].text='Trade exactly four Crawler Eggs to Rycharde together, with nothing else. A partial trade does not finish the quest. Complete the conversation and check the journal.'
    clue.warnings={'Give all four Crawler Eggs at once. No delivery deadline.'}
    verified(clue,3)
    related(clue,'112:4','Expertise','Previous cooking quest','Hand the completed bisque to Take in Mhaura first.')
    related(clue,'112:6','The Basics','Next cooking quest','Wait through eight Vana’diel date changes, retaining Windurst fame 5.')
    source(clue,{'https://wiki.phoenix-xi.com/Rycharde'})

    location(basics,{1,2,4},rycharde)
    location(basics,{3},chef)
    basics.steps[1].text='After The Clue, keep Windurst fame 5 and wait through eight Vana’diel date changes. Then visit Rycharde upstairs in Mhaura.'
    basics.steps[2].text='Agree to the delivery. Verify Mhauran Couscous in Key Items and The Basics in your active journal. Plan your own route to Selbina and back; do not assume free ferry fare.'
    basics.steps[3].text='Free an Inventory slot before speaking to Valgeir in Shepherd’s Muster (I-9). Finish his scene and verify the Baked Popoto actually arrived. The couscous goes away and the quest advances even if delivery fails. Do not eat it. If it is missing, get another ordinary Baked Popoto; the original is not required.'
    basics.steps[4].text='Return to Rycharde with one ordinary Baked Popoto and one extra free Inventory slot. Trade it alone. The Tea Set must fit before the Popoto is consumed; clear space and retry if needed. Confirm the completed journal. Later comments from Rycharde or Valgeir are optional.'
    basics.warnings={'Missing the return food? The normal Cooking 22 recipe uses one Fire Crystal, one Selbina Butter and one Popoto. The HQ Pipin’ Popoto does not count. Only use this fallback after delivering the couscous to Valgeir.'}
    verified(basics,4)
    related(basics,'112:5','The Clue','Previous cooking quest','Finish the egg turn-in, then wait eight Vana’diel date changes.')
    source(basics,{p..'sql/synth_recipes.sql#L4284','https://wiki.phoenix-xi.com/Baked_Popoto','https://wiki.phoenix-xi.com/His_Name_is_Valgeir'})

    hook.steps[1].text='Advance past Promathia Mission 3-2, A Vessel Without a Captain. Then speak to Omer in Lower Jeuno (G-10).'
    hook.steps[2].text='Speak to Omer at G-10 and finish the opening request. Confirm Hook, Line, and Sinker in your active quest journal before attempting the quest fish.'
    hook.steps[2].complete_when='Hook, Line, and Sinker appears in your active game journal.'
    hook.steps[3].title='Fish up the quest Kraken for the Egret Fishing Rod'
    hook.steps[3].where='Qufim Island, quest Kraken (while quest is Active)'
    hook.steps[3].text='While the quest is active, fish on Qufim Island for the special quest Kraken. Defeat it and verify the Egret Fishing Rod in Inventory. The public quest handler selects this Kraken, not the ordinary roaming Krakens or Sea Bishops.'
    hook.steps[4].text='Trade exactly one Egret Fishing Rod to Omer at Lower Jeuno (G-10) and finish the scene. An ordinary conversation is only a reminder. Confirm the completed journal and check any reward separately.'
    hook.warnings={'Use the active-quest fishing route, not the ordinary monsters. No bait, minimum skill or hook odds are established here.'}
    verified(hook,4)
    hook.source.url=live..'scripts/quests/jeuno/Hook_Line_and_Sinker.lua'
    source(hook,{live..'data/zones/qufim_island/mobs.yaml#L1000-L1031','https://wiki.phoenix-xi.com/Hook,_Line,_and_Sinker'})
    hook.source.confidence='Current public Phoenix live-branch handler and quest Kraken loot. Older reference lumped ordinary monsters together; deployed behavior unverified.'
end
-- Fishing milestones: exact first quest status only, with repeat services still manual.
do
    local p='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/'
    local setups={
        {'80:75','Gallijaux','The Rivalry','Joulet','The Competition'},
        {'80:76','Joulet','The Competition','Gallijaux','The Rivalry'},
    }
    for _,a in ipairs(setups) do
        local key,npc,name,other,otherquest=unpack(a)
        local g=guides[key]
        g.steps[1].text='Choose '..npc..' on the Port San d’Oria docks (H-8), not '..other..'. Agree to help and confirm '..name..' in your active quest journal. Accepting '..otherquest..' instead locks you out of this choice.'
        g.steps[1].complete_when='This quest appears in your active game journal.'
        g.steps[2].text='Trade only Moat Carp or Forest Carp to '..npc..'. Mixed batches and several stacks are accepted; do not include other items. Check your running total before the batch that would reach 10,000 so you can make room for the rod first.'
        g.steps[3].text='Talk to Ufanne at the same docks (H-8) for your character’s own carp total. Her dialogue alternates; speak again if she does not show the number. It is not a server-wide total.'
        g.steps[4].title='Finish your 10,000-carp turn-in'
        g.steps[4].text='Keep one extra Inventory slot free before trading the carp that bring your own total to at least 10,000. The reward must fit before that batch is consumed or added to your count. If Inventory was full, clear a slot and retry the same carp. Confirm the completed journal, then verify Lu Shang’s Fishing Rod and Testimonial separately.'
        g.steps[4].complete_when='Completed in your game journal; current rod and Testimonial are separate checks.'
        g.warnings={
            'The journal quest and rod reward are one-time. You can still trade carp to your chosen brother afterward for normal gil and fame; do not read the old Completed entry as a new trade.',
            'Use Ufanne for your own number. Her dialogue and ordinary carp payments do not finish the quest.',
        }
        g.source.checked='2026-11-23'
        g.source.confidence='Published Phoenix quest handler and reward delivery order; not in-game tested.'
        g.source.additional_urls={p..'scripts/globals/npc_util.lua'}
    end

    local belly=guides['112:26']
    belly.steps[3].title='Finish your first fish examination'
    belly.steps[3].text='Before trading, leave room for any prize. Trade exactly one supported fish to Zaldon with no extras. The fish is consumed immediately, before the result scene. Finish the scene: either an item or no-item result completes the first quest. Check gil and any actually delivered prize separately. A failed prize delivery is not retried.'
    belly.steps[3].complete_when='Inside the Belly is Completed in your game journal for the first time; inspect the actual result separately.'
    belly.source.checked='2026-11-23'
    belly.source.confidence='Pinned first-completion and repeat handlers plus era fish filter; not in-game tested.'

    local cook=guides['128:15']
    cook.steps[2].where='Nashmau shore; Talacca Cove for Istavrit'
    cook.steps[2].text='For a two-bait route, try Ball of Crayfish Paste in Nashmau for Ahtapot, Istiridye and Mercanbaligi. Then take Nashmau’s west exit into Caedarva Mire and enter Talacca Cove at E-9. Try Sinking Minnow there for Istavrit and Istakoz. Ahtapot and Istavrit are large fish; use a suitable rod. These are possible bites in the published data, not guaranteed catches. Keep one each in main Inventory. Trade all five together with no extras. Reserve one spare Inventory slot before the first turn-in; repeats need room when the optional award is attempted.'
    cook.source.additional_urls=cook.source.additional_urls or {}
    table.insert(cook.source.additional_urls,p..'sql/fishing_group.sql#L1237-L1254')
    table.insert(cook.source.additional_urls,p..'sql/fishing_bait_affinity.sql#L34-L50')
    table.insert(cook.source.additional_urls,p..'sql/fishing_bait_affinity.sql#L531-L540')
    table.insert(cook.source.additional_urls,'https://wiki.phoenix-xi.com/Fishing')
    table.insert(cook.source.additional_urls,'https://wiki.phoenix-xi.com/Luck_of_the_Draw')
end
-- AF navigation only. The manual objectives and journal detection remain unchanged.
do
    local pup,bst=guides['128:27'],guides['104:60']
    assert(pup.name=='The Wayward Automaton' and bst.name=='Wings of Gold')
    local function row(g,id)
        for _,s in ipairs(g.steps) do if s.id==id then return s end end
        error('Missing original AF objective: '..id)
    end
    local dnegan,spawn=row(pup,'dnegan'),row(pup,'spawn')
    dnegan.where='Dnegan (H-6), upstairs'
    dnegan.text='In Nashmau, go upstairs at H-6 and finish Dnegan’s conversation. This opens the Caedarva Mire encounter.'
    spawn.where='Island ???, east side of the lake (I-10)'
    spawn.text='After Dnegan, leave Nashmau through the east gate into Caedarva Mire. Follow the east side of the lake at I-10 and cross the lily pads to the island ???. This is not the Arrapago Reef route. Prepare your group, then examine the ??? to spawn Caedarva Toad. If it is already present, do not assume another spawn succeeded.'
    table.insert(pup.source.additional_urls,'https://wiki.phoenix-xi.com/The_Wayward_Automaton#Walkthrough')
    pup.source.attribution='Walking route: Phoenix Wiki / Eden Wiki contributors, CC BY-SA 4.0; adapted under the same license.'
    pup.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'

    local bell=row(bst,'guiding_bell')
    assert(bell.zone_id==158)
    bell.zone="Middle or Upper Delkfutt's Tower"
    bell.where='Treasure Chest'
    bell.text='Use a Treasure Chest in either Middle Delkfutt’s Tower or Upper Delkfutt’s Tower. If you find one in Middle, you do not need to go higher. Trade one Delkfutt Chest Key to the chest for the Guiding Bell. This is not a Coffer, and the separate Delkfutt’s Key for tower travel does not open it. Approach closely, without Weakness, and wait if the chest is in use.'
    bst.source.additional_urls=bst.source.additional_urls or {}
    table.insert(bst.source.additional_urls,'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/jeuno/Wings_of_Gold.lua#L48-L79')
    table.insert(bst.source.additional_urls,'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/globals/treasure.lua#L58-L64')
end

-- Map routes for existing Outlands guides. Preserve IDs and saved progress.
do
    local a,b=guides['120:193'],guides['120:147']
    assert(a.name=='The Missing Piece' and b.name=='Bugi Soden')
    local function step(g,id)
        for _,r in ipairs(g.steps) do if r.id==id then return r end end
        error('Missing Outlands objective: '..id)
    end
    for _,id in ipairs({'step1','step3'}) do step(a,id).where='Rabao (H-7), Alfesar' end
    local tablet=step(a,'step2')
    tablet.where='Quicksand Caves: Map 1 (H-6, E-9, H-10); Map 2 (D-9, L-11)'
    tablet.text='Enter at Eastern Altepa Desert J-7. Inside, hug the west wall on the I-7 drop for H-6 near the beetle. If it is empty, use the D-5 exit and re-enter from Eastern Altepa J-7. For E-9 and H-10 use the east wall on the J-7 drop inside the caves. If neither has it, drop along the east wall at F-10 and take Tunnel A to reach D-9 and L-11 on Map 2. Examine the tablet ??? and check your own Ancient Tablet Fragment. One player finding it can move it for everyone; each person needs their own fragment.'
    for _,id in ipairs({'step4','step5'}) do step(a,id).where='Northern San d’Oria (M-7), bottom of the cathedral stairs' end
    local scroll=step(a,'step5')
    scroll.text='Keep one main Inventory slot open. Plan to return after the next midnight JST under the era rules. The base server script uses a one real minute wait if the era override is not running. Finish the reward scene and confirm your journal says Completed. If the scroll could not be delivered, make room and speak to him again. The title from the prior visit is not the reward.'
    a.warnings[2]='The tablet ??? can move after a pickup. Another player’s fragment does not give you one.'
    a.source.additional_urls=a.source.additional_urls or {}
    table.insert(a.source.additional_urls,'https://github.com/phoenixffxi/Phoenix/blob/72d0ff1ee0fc6a468ae79b12aec0511fdf12e845/modules/era/lua/quests/outlands/the_missing_piece.lua')
    for _,id in ipairs({'step1','step3','step7'}) do step(b,id).where='Norg (H-8), Ryoma' end
    for _,id in ipairs({'step4','step5','step6'}) do step(b,id).where='Labyrinth of Onzozo (I-5), Megapod Megalops ???' end
    for _,g in ipairs({a,b}) do
        g.source.additional_urls=g.source.additional_urls or {}
        table.insert(g.source.additional_urls,'https://wiki.phoenix-xi.com/'..(g==a and 'The_Missing_Piece' or 'Bugi_Soden')..'#Walkthrough')
        g.source.attribution='Map route adapted from Phoenix Wiki / Eden Wiki contributors under CC BY-SA 4.0.'
        g.source.license_url='https://creativecommons.org/licenses/by-sa/4.0/'
    end
end
return guides
