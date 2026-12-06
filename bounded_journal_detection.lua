-- Strict existing-guide journal endpoints, Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4.
-- Acceptance is never reconstructed from completion. No middle steps, optional
-- closing scenes, current possession, or post-completion side effects inferred.
local Packet=require('packet_event')
local Detection=require('step_detection')
local Journal=require('detector')
local Zinc=require('zinc_step_evidence')
local Possession=require('quest_possession_evidence')
local NorgPossession=require('norg_possession_evidence')
local ArtifactHistory=require('artifact_acceptance_history')
local artifact_context,artifact_context_valid=ArtifactHistory.capture_context,ArtifactHistory.validate_context
local artifact_commit=Detection.commit_artifact_acceptance
local artifact_reject_host=ArtifactHistory.reject_host_authority
local artifact_pcall,artifact_error,artifact_equal,artifact_type,artifact_get=pcall,error,rawequal,type,rawget
local LiteralHistory=require('literal_completion_history')
local literal_context,literal_context_valid=LiteralHistory.capture_context,LiteralHistory.validate_context
local literal_commit=Detection.commit_literal_completion
local literal_reject_host=LiteralHistory.reject_host_authority
local literal_pcall,literal_error,literal_equal,literal_type,literal_get=pcall,error,rawequal,type,rawget
local M={rules={},endpoints={
    -- Windurst stable quests: only personal journal state, not trades or repeat payout.
    {port=96,id=27,accepted='accept',accepted_requires_incomplete=true,completed='return',completed_reason='Your fresh quest journal confirms Chocobilious closed. The Tapoh scenes, grass and payout are not separately verified.'},
    {port=96,id=45,accepted='accept',accepted_requires_incomplete=true},
    -- Rank introductions and journal closes only; no badges or intermediate work are inferred.
    {port=128,id=92,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms the Lance Corporal promotion quest closed. Current badge, mixture bonus and intermediate checkpoints are not verified."},
    {port=128,id=93,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms the Corporal promotion quest closed. Current badge, transmitter and hoofprint use are not verified."},
    {port=128,id=94,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms the Sergeant promotion quest closed. Current badge, Sutlac trade and pond scene are not verified."},
    {port=128,id=95,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms the Sergeant Major promotion quest closed. Current badge and individual trial results are not verified."},
    {port=128,id=96,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms the Chief Sergeant promotion quest closed. Current badge, bonus items, planting, harvest and polishing are not verified."},
    {port=128,id=97,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms the Second Lieutenant promotion quest closed. Current badge, tuition, equipment and quiz results are not separately verified."},
    {port=128,id=98,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms the First Lieutenant promotion quest closed. Current badge, tuition, individual trials and the graduation setup are not separately verified."},
    -- Goblin Tailor first clear only; additional armor selections do not change proof.
    {port=104,id=42,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms the first Goblin Tailor clear. The race window, chest, key spend, current armor and additional pieces are not verified."},
    -- Travel scroll quest journal only. No field checkpoints, scroll possession or spell learning.
    {port=96,id=63,accepted='accept',accepted_requires_incomplete=true,completed='reward',completed_reason='Your fresh quest journal confirms Curses, Foiled A-Golem closed. The individual scenes, Cermet Door route and current Warp II scroll or learned spell are not separately verified.'},
    -- Movalpolos quest endpoints only; not fight, victory scene, payout, gear ownership or optional sale.
    {port=88,id=77,accepted='step1',accepted_requires_incomplete=true,completed='step6',completed_reason='Your own Completed journal confirms the final Virnage handoff. The fight, talisman and exact payout are not separately verified.'},
    {port=88,id=78,accepted='step1',accepted_requires_incomplete=true,completed='step14',completed_reason='Your own Completed journal confirms Ayame historically awarded the Bowyer Ring. This does not separately verify the battlefield result, payout, current ring or optional sale.'},
    {port=88,id=49,accepted='accept',accepted_requires_incomplete=true,completed='reward',completed_reason='Your fresh quest journal confirms Altana’s Sorrow closed. Current paint, letter and Teleport-Dem scroll possession are not separately verified.'},
    {port=96,id=64,completed='reward',completed_reason='Your fresh quest journal confirms Acting in Good Faith closed. The brazier visit, current items and Teleport-Mea scroll possession are not separately verified.'},
    {port=80,id=82,completed='step3',completed_reason='Your fresh quest journal confirms Healing the Land closed. Current Seal of Banishing, placement and Teleport-Holla scroll possession are not separately verified.'},
    -- THF artifacts: own close only; acceptance rows require their bundled Key Items.
    {port=96,id=69,completed='step6',completed_reason='Your fresh quest journal confirms The Tenshodo Showdown closed. The Steal, individual handovers and current dagger are not separately verified.'},
    {port=96,id=70,completed='step8',completed_reason='Your fresh quest journal confirms As Thick as Thieves closed. The envelope branches, individual fights and current bonnet are not separately verified.'},
    {port=96,id=71,completed='step14',completed_reason='Your fresh quest journal confirms Hitting the Marquisate closed. The grenade handover, trail, individual fight and current boots are not separately verified.'},
    -- Quest journal endpoints only; no battle, material, trade, gear, or repeat evidence.
    {port=112,id=32,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms the first Waking the Beast clear. Current Key Items, trial and battlefield results, loot, and later runs are not proved by this flag."},
    {port=112,id=104,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms For the Birds closed. The trade, intermediate scenes, kill credit, and current Jaguar Mantle possession are not separately verified."},
    {port=128,id=29,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms Puppetmaster Blues closed. Key Items, battle, intermediate scenes and current Puppetry Taj possession are not separately verified."},
    -- Monk belt journal endpoints only, not current belts, individual trophy sources or trades.
    {port=104,id=41,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms Fistful of Fury closed. Current Brown Belt possession, trophy sources and preparation are not proved by this flag."},
    {port=104,id=67,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms Beat Around the Bushin closed. Current Black Belt possession, individual items, fights and intermediate handovers are not separately verified."},
    -- Tuning Out journal endpoints only, not the waterfall fight, trade, or reward possession.
    {port=96,id=91,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms Tuning Out closed. The Nasus fight, intermediate scenes, food trade and current Cache-Nez possession are not separately verified."},
    -- Normal-source own acceptance only; no completion or artifact-reset inference.
    {port=120,id=143,accepted='step1',accepted_requires_incomplete=true},
    {port=120,id=145,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=86,accepted='step1',accepted_requires_incomplete=true,completed='step6',completed_reason='Your fresh quest journal confirms Peace for the Spirit closed. Your current Chapeau, gate access and intermediate fights or trades are not separately verified.'},
    {port=80,id=89,accepted='step1',accepted_requires_incomplete=true,completed='step5',completed_reason='Your fresh quest journal confirms Pieuje’s Decision closed. The bell, fight, mask and current Bliaut are not separately verified.'},
    {port=80,id=91,accepted='step1',accepted_requires_incomplete=true,completed='step7',completed_reason='Your own completed quest journal confirms historical A Boy’s Dream reward completion only. It does not prove current leggings or Under Oath acceptance.'},
    {port=80,id=96,accepted='step1',accepted_requires_incomplete=true,completed='step6',completed_reason='Your own completed quest journal confirms historical Knight Stalker reward completion only. It does not separately verify the battle, optional dialogue, or current helmet ownership.'},

    -- Full existing WAR/SAM/SMN request scenes only; no later item or battle.
    {port=88,id=55,accepted='accept',accepted_requires_incomplete=true},
    {port=120,id=141,accepted='step1',accepted_requires_incomplete=true,completed='step8',completed_reason='Your fresh quest journal confirms Yomi Okuri closed. The individual fights, handovers, waits and current Myochin Sune-Ate are not separately verified.'},
    {port=120,id=142,accepted='step1',accepted_requires_incomplete=true,completed='step11',completed_reason='Your fresh quest journal confirms A Thief in Norg closed. The battlefield result, repair wait and current Myochin Kabuto are not separately verified.'},
    {port=96,id=81,accepted='step1',accepted_requires_incomplete=true},
    -- Perih's complete opening scene begins RNG AF3; no earring/trade inferred.
    {port=96,id=74,accepted='step1',accepted_requires_incomplete=true},
    -- Monk AF acceptance only: each full request scene finishes before begin().
    -- No earlier quest, training, battle, item, trade or reward is inferred.
    {port=88,id=51,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=52,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=53,accepted='accept',accepted_requires_incomplete=true},
    {port=104,id=86,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms historical Storms of Fate completion only; epilogue eligibility, route, battle, whisper ownership and the follow-up wait are not inferred.'},
    {port=96,id=93,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms historical Waking Dreams completion only; incense, victory, whisper, selected rewards and repeat progress are not inferred.'},
    {port=80,id=84,accepted='step1',accepted_requires_incomplete=true,completed='step4',completed_reason='Your fresh quest journal confirms The Crimson Trial closed. Your current Fencing Degen, the fight and the storage hand-in are not separately verified.'},
    {port=80,id=85,completed='step6',completed_reason='Your fresh quest journal confirms Enveloped in Darkness closed. Your current boots, key items and the burial timer are not separately verified.'},
    {port=80,id=87,accepted='step1',accepted_requires_incomplete=true,completed='step4',completed_reason='Your fresh quest journal confirms Messenger From Beyond closed. The fight, pass possession and current hammer are not separately verified.'},
    {port=80,id=88,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your fresh quest journal confirms Prelude of Black and White closed. Material possession, trade and current Duckbills are not separately verified.'},
    {port=80,id=90,accepted='step2',accepted_requires_incomplete=true,completed='step6',completed_reason='Your fresh completed quest journal confirms the original Honor Sword reward and quest closure. Battle, title, whetstone ownership and earlier actions are not separately verified.'},
    {port=80,id=95,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=105,accepted='step1',accepted_requires_incomplete=true,completed='step6',completed_reason='Your own Completed journal confirms Phillone’s successful final reward. This does not separately verify the night fight or follow-up scene.'},
    {port=80,id=108,accepted='step1',accepted_requires_incomplete=true,completed='step6',completed_reason='Your own Completed journal confirms Sobane’s final reward. It does not separately verify the tapestry, chest opening, pages, or the current earring.'},
    {port=80,id=109,accepted='step1',accepted_requires_incomplete=true,completed='step5',completed_reason='Your own completed quest journal confirms historical Tea with a Tonberry reward completion only. It does not separately verify the trades, battle, or current torque ownership.'},

    {port=112,id=68,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms historical Paradise, Salvation, and Maps completion only; chest opening, floorplans, the chosen location, the wait and map ownership are not inferred.'},
    {port=88,id=19,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=20,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=22,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=24,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=25,accepted='accept',accepted_requires_incomplete=true,completed='trade',completed_reason='Your fresh quest journal confirms Mean Machine closed. The Slime Oil source and current Warp scroll or learned spell are not separately verified.'},
    {port=88,id=26,accepted='accept',accepted_requires_incomplete=true,completed='reward',completed_reason='Your own Completed journal confirms Cid’s successful letter handoff and reward. Berry farming and Hilda’s individual steps are not inferred.'},
    {port=88,id=27,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=29,accepted='accept',accepted_requires_incomplete=true,completed='trade',completed_reason='Your own Completed journal confirms Michea’s final Silver Ingot turn-in and reward.'},
    {port=88,id=30,accepted='accept',accepted_requires_incomplete=true,completed='trade',completed_reason='Your own Completed journal confirms Gwill’s successful Cinnamon turn-in and Cotton Headband award.'},
    {port=88,id=32,accepted='accept',accepted_requires_incomplete=true},

    {port=80,id=61,accepted='accept',accepted_requires_incomplete=true},
    {port=80,id=62,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=66,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=68,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=69,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=72,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=77,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=79,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=80,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=81,accepted='step1',accepted_requires_incomplete=true},

    {port=80,id=1,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=8,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=9,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=12,accepted='accept',accepted_requires_incomplete=true},
    -- Eco-Warrior: first-checklist acceptance only. Lifetime completion is not weekly evidence.
    {port=80,id=97,accepted='step1',accepted_requires_incomplete=true},
    {port=88,id=65,accepted='step1',accepted_requires_incomplete=true},
    {port=96,id=84,accepted='step1',accepted_requires_incomplete=true},

    -- Tours and Teamwork: own accepted/closed only. Never infer the party or reuse the shared scene.
    {port=80,id=63,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your own completed quest journal confirms Introduction to Teamwork and the original Shell Ring reward. It does not separately verify the party list, each player’s nation, or current ring ownership.'},
    {port=80,id=64,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your own completed quest journal confirms Intermediate Teamwork and the original Mage’s Ballad scroll reward. It does not separately verify the party list, race match, current scroll, or learned song.'},
    {port=80,id=65,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your own completed quest journal confirms Advanced Teamwork and the original Horn Ring reward. It does not separately verify the party list, job count, or current ring ownership.'},
    {port=88,id=45,accepted='accept',accepted_requires_incomplete=true,completed='reward',completed_reason='Your own completed quest journal confirms the final Hunting Bear handoff. It does not separately verify the party size, levels, route, title display, or exact payout.'},
    {port=120,id=195,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your own completed quest journal confirms the final Datta handoff. It does not separately verify a separate entrance checkoff, the group setup, title display, or exact payout.'},

    -- Early San d'Oria first-clear endpoints only. Repeat trades and optional paths stay manual.
    {port=80,id=5,accepted='start',accepted_requires_incomplete=true,completed='turnin',completed_reason='Your own completed quest journal confirms the historical first Leather Gloves reward. Current gloves, materials, and repeat trades are not verified.'},
    {port=80,id=7,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your own completed quest journal confirms the historical Batagreens handoff and Robe reward. The tower visit, acquisition route and current items are not verified.'},
    {port=80,id=15,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your own completed quest journal confirms the historical first Lizard Gloves reward. It does not verify current gloves or repeat trades.'},
    {port=80,id=23,accepted='accept',accepted_requires_incomplete=true,completed='verify',completed_reason='Your own completed quest journal confirms the first Tigers Teeth clear. Repeat trades, the farming route and the exact gil payout are not verified.'},
    {port=80,id=31,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your own completed quest journal confirms the historical Tiger Stole reward, not the farming route, current stole or other quests.'},
    {port=104,id=27,accepted='accept',accepted_requires_incomplete=true,completed='trade',completed_reason='Your fresh quest journal confirms Gobbiebag I closed. Current Inventory or Mog Satchel capacity, trade consumption and later expansions are not separately verified.'},
    {port=104,id=28,accepted='accept',accepted_requires_incomplete=true,completed='trade',completed_reason='Your fresh quest journal confirms Gobbiebag II closed. Current Inventory or Mog Satchel capacity, trade consumption and later expansions are not separately verified.'},
    {port=104,id=29,accepted='accept',accepted_requires_incomplete=true,completed='trade',completed_reason='Your fresh quest journal confirms Gobbiebag III closed. Current Inventory or Mog Satchel capacity, trade consumption and later expansions are not separately verified.'},
    {port=104,id=30,accepted='accept',accepted_requires_incomplete=true,completed='trade',completed_reason='Your fresh quest journal confirms Gobbiebag IV closed. Current Inventory or Mog Satchel capacity, trade consumption and later expansions are not separately verified.'},

    {port=120,id=201,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms historical Indomitable Spirit completion only; materials, the current Conquest wait, repeat progress and rod ownership are not inferred.'},
    {port=96,id=3,accepted='accept',accepted_requires_incomplete=true,completed='trade',completed_reason='Your own Completed journal confirms the Animal Glue handoff and final reward.'},
    {port=96,id=8,accepted='accept',accepted_requires_incomplete=true,completed='return',completed_reason='Your own Completed journal confirms Kuroido-Moido’s final turn-in; the Mashira interaction and route are not separately verified.'},
    {port=96,id=48,accepted='accept',accepted_requires_incomplete=true,completed='trade',completed_reason='Your own Completed journal confirms the armlets quest reward. The later weapon return is not verified.'},
    {port=96,id=10,accepted='accept',accepted_requires_incomplete=true,completed='trade',completed_reason='Your fresh quest journal confirms Star Struck closed. The optional epistle exchange, Meteorite source and current Compound Eye Circlet are not verified.'},
    {port=96,id=11,accepted='accept',accepted_requires_incomplete=true,completed='trade',completed_reason='Your fresh quest journal confirms Blast from the Past closed. The Fossil Rock visit, individual battle, Burnite Shell source and current Great Club are not verified.'},
    {port=96,id=12,accepted='accept',accepted_requires_incomplete=true},
    {port=96,id=13,accepted='accept',accepted_requires_incomplete=true},
    {port=96,id=14,accepted='accept',accepted_requires_incomplete=true,completed='deliver',completed_reason='Your fresh quest journal confirms Food for Thought closed. The order conversations and current items are not separately verified.'},
    {port=96,id=15,accepted='accept',accepted_requires_incomplete=true,completed='return',completed_reason='Your fresh quest journal confirms Overnight Delivery closed. The separate pickup checkpoint and current Power Gi possession are not separately verified.'},
    {port=96,id=16,accepted='accept',accepted_requires_incomplete=true,completed='return',completed_reason='Your fresh quest journal confirms the first Water Way to Go completion. No canteen possession, spring interaction or repeat delivery is inferred.'},
    {port=96,id=17,accepted='accept',accepted_requires_incomplete=true,completed='return',completed_reason='Your fresh quest journal confirms Blue Ribbon Blues closed. The prior wait, ribbon recoveries and individual fight are not separately verified.'},
    {port=96,id=20,accepted='accept',accepted_requires_incomplete=true},

    {port=120,id=149,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms historical quest completion only; intermediate progress, item rewards and repeat trades are not inferred.'},
    {port=120,id=192,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms historical quest completion only; intermediate progress, item rewards and repeat trades are not inferred.'},
    {port=88,id=0,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=2,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=3,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=10,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=11,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=12,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=13,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=15,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=17,retired_accepted='accept',accepted_requires_incomplete=true}, -- Full row also requires obtaining Brass Hairpin.
    {port=88,id=18,accepted='accept',accepted_requires_incomplete=true},

    {port=120,id=131,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms historical Mama Mia completion only; individual token hand-ins, a current timer, ring ownership and replacement progress are not inferred.'},
    {port=128,id=40,accepted='accept',accepted_requires_incomplete=true},
    {port=128,id=41,accepted='accept',accepted_requires_incomplete=true},
    {port=120,id=196,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms a historical Immortal Lu Shang repair only; the current rod, repair-material consumption and later repeat repairs are not inferred.'},
    {port=128,id=27,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Historical own-quest journal completion only; rewards, unlocks and earlier individual actions are not inferred.'},
    {port=128,id=28,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason="Your fresh quest journal confirms Operation Teatime closed. The food trade, tea-scene choices, travel and current Puppetry Churidars possession are not separately verified."},
    {port=120,id=160,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms only this headstone sidequest completed historically; mission battles, prior actions and current fragment or reward possession are not inferred.'},
    {port=120,id=161,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms only this headstone sidequest completed historically; mission battles, prior actions and current fragment or reward possession are not inferred.'},
    {port=120,id=162,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms only this headstone sidequest completed historically; mission battles, prior actions and current fragment or reward possession are not inferred.'},
    {port=120,id=163,accepted='step1',accepted_requires_incomplete=true,completed='step7',completed_reason='Your own completed quest journal confirms the original Divine Might earring claim. It does not identify the earring, prove current possession, resolve Wardrobe credit, or complete the repeat quest.'},
    {port=96,id=73,accepted='accept',accepted_requires_incomplete=true},
    {port=128,id=48,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms historical Embers of His Past completion only; flower hand-ins, current reward ownership, later Imperial Standing and the separate Mercenary Camp Entry Slip are not inferred.'},
    {port=96,id=66,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh quest journal confirms The Three Magi closed. Earlier fights, Glowstone and current Casting Wand ownership are not separately verified.'},
    {port=80,id=101,completed='step4',completed_reason='Your fresh completed journal confirms the Exit the Gambler map and title handoff historically. It does not identify the NPC or separately prove the opening or a dice outcome.'},
    {port=80,id=11,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your fresh completed quest journal confirms Andecia closed Grave Concerns after the return. It does not independently identify the ending or prove current waterskin possession.'},
    {port=96,id=67,accepted='step1',accepted_requires_incomplete=true,completed='step6',completed_reason='Your fresh completed quest journal confirms the original Wizard’s Sabots reward and quest closure. No current boots or Foe Finder possession, earlier trade or travel is inferred.'},
    {port=80,id=3,accepted='guard',accepted_requires_incomplete=true,completed='finish',completed_reason='Your fresh completed quest journal confirms the historical Gilt Glasses hand-in and Light Axe reward. Earlier trades, item possession, or recovery are not separately verified.'},
    {port=80,id=4,accepted='boy',accepted_requires_incomplete=true,completed='return',completed_reason='Your fresh completed quest journal confirms the original Willow Fishing Rod reward. It does not prove rod return, current ownership, or Family Counselor.'},
    {port=96,id=68,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh quest journal confirms The Root of the Problem closed. Surveys, fight, current Petasos ownership and survey-device removal are not separately verified.'},
    {port=104,id=92,completed='reward',completed_reason='Your own completed quest journal confirms the historical Brutus egg reward only. It does not establish egg variant, current possession, feeding, raising, or stable visits.'},
    {port=104,id=66,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms historical Searching for the Right Words completion only; current scroll or Moondrop possession and the optional confession epilogue are not inferred.'},
    {port=104,id=31,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms only historical completion of this quest; earlier actions, current key items, rewards and repeat progress are not inferred.'},
    {port=104,id=32,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms only historical completion of this quest; earlier actions, current key items, rewards and repeat progress are not inferred.'},
    {port=104,id=68,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh completed journal confirms only historical completion of this quest; earlier actions, current key items, rewards and repeat progress are not inferred.'},
    {port=104,id=46,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Your fresh quest journal confirms Borghertz’s Healing Hands closed. Old Gauntlets or Shadow Flames cleanup, first-time talks and current Mitts are not separately verified.'},
    {port=104,id=51,accepted='accept',accepted_requires_incomplete=true},
    {port=104,id=53,accepted='accept',accepted_requires_incomplete=true},
    {port=104,id=54,accepted='accept',accepted_requires_incomplete=true},

    {port=104,id=59,accepted='accept',accepted_requires_incomplete=true,completed='complete',completed_reason='Historical own-quest journal completion only; rewards, unlocks and earlier individual actions are not inferred.'},
    {port=88,id=58,accepted='accept',accepted_requires_incomplete=true},
    {port=88,id=56,accepted='accept',accepted_requires_incomplete=true},
    {port=120,id=140,accepted='step1',accepted_requires_incomplete=true,completed='step5',completed_reason='Your fresh quest journal confirms The Sacred Katana closed. The Isonade fight, scales pickup and current Magoroku are not separately verified.'},
    {port=120,id=144,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=6,accepted='accept',accepted_requires_incomplete=true},
    {port=80,id=30,accepted='step1',accepted_requires_incomplete=true},
    {port=112,id=29,accepted='accept',accepted_requires_incomplete=true},
    -- City acceptance endpoints: fresh own active and incomplete journal only.
    {port=80,id=16,accepted='step1',accepted_requires_incomplete=true,completed='step5',completed_reason='Your fresh Completed journal confirms the historical Regine reward scene. It does not identify individual trade receipts, flyer ownership, gil actually credited or title currently equipped.'},
    {port=80,id=18,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your fresh Completed journal confirms the historical Olbergieut reward. It does not separately identify Faurbellant dialogue or prove current scripture or cape possession.'},
    -- Cough: own acceptance only. The Diary page, medicine, scroll and later gil require their own evidence.
    {port=80,id=20,accepted='step3',accepted_requires_incomplete=true},
    {port=80,id=26,accepted='step1',accepted_requires_incomplete=true,completed='step2',completed_reason='Your fresh Completed journal confirms the historical Pagisalis handoff. It does not confirm a trade seen now, current Friar’s Rope ownership or the equipped title.'},
    {port=96,id=37,accepted='accept',accepted_requires_incomplete=true},
    -- Independently qualified own accepted/incomplete endpoints; no reward inference.
    {port=80,id=83,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your fresh quest journal confirms Sorcery of the North closed. The chest route, tome pickup and current Teleport-Vahzl scroll are not separately verified.'},
    {port=80,id=92,accepted='step1',accepted_requires_incomplete=true},
    {port=80,id=93,accepted='step2',accepted_requires_incomplete=true,accepted_prior={'step1','novalmauge'},
     accepted_reason='Your fresh active Holy Crest journal confirms Morjean accepted the quest after your own Port rumor and Novalmauge conversation. It does not prove the egg, battle or reward.'},
    -- Friends: normal offered progression acceptance only; all other rows stay manual.
    {port=128,id=19,accepted='accept',accepted_requires_incomplete=true},
    -- Prince: current accepted-state endpoint only; no historical scene inference.
    {port=128,id=67,accepted='accept',accepted_requires_incomplete=true},
    -- Existing guide: fresh first-clear acceptance only; no completed backfill.
    {port=88,id=1,accepted='accept',accepted_requires_incomplete=true},
    {port=120,id=13,accepted='accept',completed='complete',completed_reason='Your fresh completed journal confirms Cloak and Dagger completion only; earlier training, trades, battle credit, key-item removal and Evisceration unlock are not inferred.'},
    {port=104,id=132,accepted='accept',completed='complete',completed_reason='Your fresh completed journal confirms Shattering Stars completion only; earlier stages and the later level-cap increase are not inferred.'},
    {port=104,id=76,completed='complete',completed_reason="Your fresh Jeuno quest journal confirms Beyond the Sun closed. Individual job victories and current Maat's Cap possession are not separately verified."},
    {port=104,id=131,accepted='accept',completed='complete',completed_reason='Your fresh completed journal confirms Riding on the Clouds completion only; stone removal and the later level-cap increase are not inferred.'},
    {port=104,id=130,accepted='accept',completed='complete',completed_reason='Your fresh completed journal confirms Whence Blows the Wind completion only; crest removal and the later level-cap increase are not inferred.'},
    {port=104,id=129,accepted='accept',completed='complete',completed_reason='Your fresh completed journal confirms Atop the Highest Mountains completion only; Frigicite removal and the later level-cap increase are not inferred.'},
    {port=104,id=128,accepted='accept',completed='complete',completed_reason='Your fresh completed journal confirms In Defiant Challenge completion only; item consumption and the later level-cap increase are not inferred.'},
    {port=88,id=66,accepted='accept',completed='complete',completed_reason='Your fresh completed journal confirms The Weight of Your Limits completion only; the later Steel Cyclone grant is not inferred.'},
    -- Rock Bottom: final journal proves only its own completion endpoint.
    {port=128,id=20,retired_accepted='accept',completed='complete',completed_reason='Your fresh completed quest journal confirms Rock Bottom completion only; current map ownership and trade consumption are not inferred.'},
    -- Historical city return only; no acceptance/NPC visits/current card/warp.
    {port=104,id=90,completed='return'},
    {port=88,id=84,completed='return'},
    -- Amutiyaal grants Red Sentinel Badge before quest:begin in the pinned
    -- start handler. Only current first-clear journal proof checks acceptance;
    -- retained key items, completed history and dialogue openings do not.
    {port=80,id=113,accepted='accept',completed='return',accepted_requires_incomplete=true},
    {port=96,id=94,completed='return'},
    {port=136,id=64,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=136,id=65,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=136,id=66,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=136,id=67,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=44,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=45,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=47,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=48,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=72,accepted='nevela',accepted_requires_incomplete=true,completed='report',completed_reason='Your own Completed journal confirms Nevela’s final reward. It does not separately verify the oils, fight, or collar receipt.'},
    {port=104,id=49,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=50,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=52,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=55,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=56,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=57,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=58,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=60,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=61,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=62,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    -- Bard unlock prequests have no accepted journal state in the published producers.
    {port=104,id=11,completed='trade',completed_reason='Your fresh quest journal confirms The Old Monument closed. The introductory scene, earlier runes scene and current Poetic Parchment are not separately verified.'},
    {port=104,id=12,completed='trade',completed_reason='Your fresh quest journal confirms A Minstrel in Despair closed. Earlier parchment preparation, replacement and gil are not separately verified.'},
    {port=104,id=20,completed='runes',completed_reason='Your fresh quest journal confirms Path of the Bard closed. Travel, current job-menu access and rewards are not separately verified.'},
    {port=104,id=63,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=64,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=65,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=128,id=21,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=128,id=22,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=128,id=23,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=128,id=24,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=128,id=25,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=128,id=26,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=128,id=90,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=128,id=91,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=69,accepted="accept",completed="complete",completed_reason="Quest appears in your completed quest journal."},
    {port=104,id=16,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=104,id=18,completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=104,id=8,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=120,id=130,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=120,id=134,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=120,id=132,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=120,id=135,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=120,id=137,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=120,id=138,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=88,id=62,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=88,id=63,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=88,id=64,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=88,id=57,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=88,id=59,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; earlier actions, current items, key items and reward possession are not inferred."},
    {port=104,id=74,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; current Inventory or Mog Satchel capacity, trade consumption and later effects are not inferred."},
    {port=104,id=75,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; current Inventory or Mog Satchel capacity, trade consumption and later effects are not inferred."},
    {port=104,id=93,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; current Inventory or Mog Satchel capacity, trade consumption and later effects are not inferred."},
    {port=104,id=94,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; current Inventory or Mog Satchel capacity, trade consumption and later effects are not inferred."},
    {port=104,id=123,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; current Inventory or Mog Satchel capacity, trade consumption and later effects are not inferred."},
    {port=104,id=124,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; current Inventory or Mog Satchel capacity, trade consumption and later effects are not inferred."},
    {port=104,id=2,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, trade consumption or later effects are inferred."},
    {port=104,id=26,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, trade consumption or later effects are inferred."},
    {port=104,id=3,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, trade consumption or later effects are inferred."},
    {port=104,id=21,completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, trade consumption or later effects are inferred."},
    {port=104,id=0,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, trade consumption or later effects are inferred."},
    {port=104,id=1,completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, trade consumption or later effects are inferred."},
    {port=104,id=7,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, trade consumption or later effects are inferred."},
    {port=104,id=23,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, trade consumption or later effects are inferred."},
    {port=104,id=9,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, trade consumption or later effects are inferred."},
    {port=104,id=14,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, trade consumption or later effects are inferred."},
    {port=104,id=13,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, trade consumption or later effects are inferred."},
    {port=104,id=15,completed='complete',completed_reason="Have completed Community Service at least once; historical first-clear only, never current-night progress, repeated rewards or membership-card possession."},
    {port=128,id=47,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, standing, trade consumption or later effects are inferred."},
    {port=104,id=6,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, standing, trade consumption or later effects are inferred."},
    {port=104,id=22,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, standing, trade consumption or later effects are inferred."},
    {port=104,id=10,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, standing, trade consumption or later effects are inferred."},
    {port=104,id=24,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, standing, trade consumption or later effects are inferred."},
    {port=104,id=25,accepted='accept',completed='complete',completed_reason="Historical own-quest journal completion only; no rewards, current possession, fame, standing, trade consumption or later effects are inferred."},
    {port=128,id=3,accepted='accept',completed="reward",completed_reason="Historical completion and item grant only; not current possession or any later effects."},
    {port=128,id=30,accepted='accept',completed="complete",completed_reason="Historical journal completion only; no item award, job selection or current possession is inferred."},
    {port=128,id=43,accepted='accept',completed="complete",completed_reason="Historical journal completion only; not later Imperial Standing, trade consumption, or current title."},
    {port=128,id=44,accepted='accept',completed="reward",completed_reason="Historical completion and item grant only; not current possession or any later effects."},
    {port=128,id=45,accepted='accept',completed="complete",completed_reason="Historical journal completion only; not later Imperial Standing, trade consumption, or current title."},
    {port=128,id=46,accepted='accept',completed="complete",completed_reason="Historical journal completion only; not later Imperial Standing, trade consumption, or current title."},
    {port=128,id=31,accepted='accept',completed='reward',completed_reason="Historical successful first-clear reward grant and journal completion: Imperial Bronze Piece x1. No current possession, prior step backfill, later KI deletion or repeat inference."},
    {port=128,id=60,accepted='accept',completed='reward',completed_reason="Historical successful first-clear reward grant and journal completion: Map of Caedarva Mire key item. No current possession, prior step backfill, later KI deletion or repeat inference."},
    {port=128,id=63,accepted='accept',completed='reward',completed_reason="Historical successful first-clear reward grant and journal completion: Imperial Bronze Piece x3. No current possession, prior step backfill, later KI deletion or repeat inference."},
    {port=128,id=64,accepted='accept',completed='reward',completed_reason="Historical successful first-clear reward grant and journal completion: Imperial Gold Piece x3. No current possession, prior step backfill, later KI deletion or repeat inference."},
    {port=128,id=65,accepted='accept',completed='reward',completed_reason="Historical successful first-clear reward grant and journal completion: Imperial Silver Piece x1. No current possession, prior step backfill, later KI deletion or repeat inference."},
    {port=128,id=66,accepted='accept',completed='reward',completed_reason="Historical successful first-clear reward grant and journal completion: Imperial Gold Piece x2; Imperial Mythril Piece x2; Imperial Silver Piece x3. No current possession, prior step backfill, later KI deletion or repeat inference."},
    {port=128,id=1,accepted='accept',completed='reward',completed_reason="Historical first-clear Imperial Bronze Piece grant and quest completion."},
    {port=128,id=9,accepted='accept',completed='reward',completed_reason="Historical first-clear Imperial Silver Piece grant and quest completion."},
    {port=128,id=13,accepted='accept',completed='reward',completed_reason="Historical first-clear Merrow No.17 Locket grant and quest completion."},
    {port=128,id=14,accepted='accept',completed='reward',completed_reason="Historical first journal completion only; not proof of the native gil adjustment, current balance, wing consumption or a repeat-cycle reward."},
    {port=128,id=15,accepted='accept',completed='complete',completed_reason="The first Cook-a-roon quest completion is recorded; no stew receipt, trade consumption, or repeat-cycle completion is inferred."},
    {port=128,id=16,accepted='accept',completed='reward',completed_reason="Historical first-clear Random Ring grant and quest completion; no later key-item deletion is inferred."},
    {port=112,id=0,accepted='step3'}, -- Acceptance only; meat consumption follows completion.
    {port=112,id=1,accepted='accept',completed='trade-items',completed_reason='Your fresh quest journal confirms Way of the Cook closed. The delivery time, ingredients, gil and fame are not separately verified.'}, -- No remaining-time inference; trade/gil follow completion.
    {port=104,id=71,accepted='accept',accepted_requires_incomplete=true,completed='return',completed_reason='Your fresh quest journal confirms Hook, Line, and Sinker closed. The Qufim catch, fight, rod possession and rewards are not separately verified.'},
    {port=112,id=6,completed='step4',completed_reason='Your fresh quest journal confirms The Basics closed. The Selbina visit, current Popoto and current Tea Set are not separately verified.'},
    {port=112,id=3,completed='step5',completed_reason='Your fresh quest journal confirms His Name is Valgeir closed. The ferry, pizza delivery and map ownership are not separately verified.'},
    {port=112,id=2,accepted='step2',completed='step3',completed_reason='Your fresh quest journal confirms Unending Chase closed. The Puffball hand-in and rewards are not separately verified.'}, -- Puffball consumption follows completion.
    {port=112,id=4,accepted='step2',completed='step6',completed_reason='Your fresh quest journal confirms Expertise closed. The ingredients, real-time wait, bisque and current Tableware Set are not separately verified.'}, -- Bisque deletion follows completion.
    {port=112,id=5,accepted='step2',completed='step3',completed_reason='Your fresh quest journal confirms The Clue closed. The egg trade and rewards are not separately verified.'}, -- Egg consumption follows completion.
    -- Selbina/Mhaura own journal endpoints only, not prerequisites, loot or interim actions.
    {port=112,id=8,accepted='step3',accepted_requires_incomplete=true,completed='step5',completed_reason='Your fresh quest journal confirms The Sand Charm closed. The ferry, drop, map ownership and optional Blandine dialogue are not separately verified.'},
    {port=112,id=17,accepted='step1',accepted_requires_incomplete=true,completed='step6',completed_reason='Your fresh quest journal confirms Under the Sea closed. The fish catches, individual trades, Etched Ring and current Amber Earring are not separately verified.'},
    {port=112,id=100,completed='step5',completed_reason='Your fresh quest journal confirms Give a Moogle a Break closed. Bed placement, handover, wait readiness, title and current Mog Safe capacities are not separately verified.'},
    {port=112,id=101,completed='step5',completed_reason='Your fresh quest journal confirms The Moogle Picnic closed. Bed placement, handover, wait readiness, title and current Mog Safe capacities are not separately verified.'},
    {port=112,id=102,completed='step5',completed_reason='Your fresh quest journal confirms Moogles in the Wild closed. Bed placement, handover, wait readiness, title and current Mog Safe capacities are not separately verified.'},
    {port=112,id=21,accepted='step1',completed='step3',completed_reason='Your fresh quest journal confirms The Gift closed. The mushroom source and current Sleep Dagger are not separately verified.'},
    {port=112,id=22,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your fresh quest journal confirms The Real Gift closed. The shell source, current fishing settings and rod ownership are not separately verified.'},
    {port=80,id=75,accepted='step1',accepted_requires_incomplete=true,completed='step4',completed_reason='Your fresh quest journal confirms The Rivalry closed. The cumulative carp count, Testimonial, current rod, gil and later trades are not separately verified.'},
    {port=80,id=76,accepted='step1',accepted_requires_incomplete=true,completed='step4',completed_reason='Your fresh quest journal confirms The Competition closed. The cumulative carp count, Testimonial, current rod, gil and later trades are not separately verified.'},
    {port=112,id=26,accepted='step1',completed='step3',completed_reason='Your fresh quest journal confirms Inside the Belly closed. This is the first quest close only; no prize, item receipt, fish consumption, repeat trade or payout is inferred.'},
    {port=112,id=30,accepted='step1'}, -- No fishing/readiness inference; rod consumption follows completion.
    -- Exact-gift completion, not item consumption/message/menu observation.
    {port=104,id=43,completed='trade',completed_reason="Your fresh completed quest journal confirms Pretty Little Things' required Yellow Rock quest completion; preparation, current ownership and exit-menu verification are not inferred."},
    {port=80,id=58,completed='trade',completed_reason="Your fresh completed quest journal confirms Growing Flowers' required Marguerite quest completion; preparation, current ownership and exit-menu verification are not inferred."},
    {port=88,id=50,completed='trade',completed_reason="Your fresh completed quest journal confirms A Lady's Heart's required Amaryllis quest completion; preparation, current ownership and exit-menu verification are not inferred."},
    {port=96,id=65,completed='trade',completed_reason="Your fresh completed quest journal confirms Flower Child's required Lilac quest completion; preparation, current ownership and exit-menu verification are not inferred."},
    {port=128,id=0,accepted='accept',completed='trade',completed_reason="Your fresh completed quest journal confirms Keeping Notes' required Parchment-and-Black-Ink quest completion; unobserved acceptance, current ownership and exit-menu verification are not inferred."},
    {port=112,id=64,accepted='step1',completed='step4'},
    {port=112,id=66,accepted='step1',completed='step6'},
    {port=112,id=69,accepted='step1',completed='step5'},
    {port=112,id=65,accepted='step1'}, -- Optional closing scene excluded.
    {port=112,id=72,accepted='step1',completed='step4',completed_reason='Your own Completed journal confirms the historical Unforgiven map reward. It does not verify current map ownership, hairpin pickup or the optional closing scenes.'},
    {port=112,id=73,accepted='step2',accepted_requires_incomplete=true,completed='step4',completed_reason='Your own Completed journal confirms the first Secrets of Ovens Lost reward. It does not verify the cookbook route, current item ownership, wait or repeat rewards.'},
    {port=80,id=110,accepted='step1',accepted_requires_incomplete=true,completed='step3',completed_reason='Your own Completed journal confirms the first Spice Gals reward. It does not verify the Rivernewort route, current item ownership, wait or repeat rewards.'},
    {port=112,id=67,completed='step6'}, -- Begin precedes fight-stage mutation.
    {port=112,id=75,completed='step6'}, -- Begin precedes amulet grant.
    {port=112,id=74,accepted='step3',completed='step6'}, -- Fight stage set before begin; no petal inference.
    {port=112,id=77,accepted='step1',completed='step6'},
    {port=112,id=79,completed='step7'}, -- Begin precedes scroll grant; current possession excluded.
    {port=112,id=80,accepted='step1'}, -- Journal completes before cape; step8 and reward tail held.
    -- Personal first/final journal states; waits, items and fights are separate.
    {port=120,id=193,accepted='step1',accepted_requires_incomplete=true,completed='step5',completed_reason='Your completed journal confirms the final Teleport-Altep quest reward, not present scroll ownership or a learned spell.'},
    {port=120,id=147,accepted='step1',accepted_requires_incomplete=true,completed='step7',completed_reason='Your completed journal confirms the Blade: Ku trial turn-in. The point total, NM and Key Items are not separately verified.'},
    -- Shikaree first-clear endpoints. No shared scene, party, letter or repeat evidence.
    {port=112,id=82,accepted='step3',accepted_requires_incomplete=true,completed='step5',completed_reason='Your own completed quest journal confirms the first Tango winning exit. Exact payout, current title, letter, and helper entry are not verified.'},
    {port=112,id=83,accepted='step3',accepted_requires_incomplete=true,completed='step5',completed_reason='Your own completed quest journal confirms the first Requiem winning exit. It does not verify crate opener, loot, current title, letter, or repeat runs.'},
    {port=112,id=81,completed='step6'}, -- Historical first-clear reward only; repeat_run stays blocked.
}}
for _,entry in ipairs(M.endpoints)do
    entry.key=entry.port..':'..entry.id
    for _,kind in ipairs({'accepted','completed'})do
        if entry[kind]then
            local steps={entry[kind]}
            if kind=='accepted' then
                for _,prior in ipairs(entry.accepted_prior or {})do steps[#steps+1]=prior end
            end
            local rule={id='bounded-journal-'..entry.port..'-'..entry.id..'-'..kind,
                key=entry.key,steps=steps,no_xp=true,journal_confirmation=kind,
                reason=kind=='accepted' and (entry.accepted_reason or 'Your fresh quest journal confirms acceptance only.') or entry.completed_reason or
                    'Your fresh completed quest journal confirms this reward endpoint only; earlier steps and later side effects are not inferred.'}
            assert(Detection.register(rule),'Invalid/duplicate bounded journal endpoint')
            M.rules[rule.id]=rule;entry[kind..'_rule']=rule
        end
    end
end
-- Novalmauge's exact Holy Crest scenes require stage 1 or 2. Only the
-- earlier Port rumor is checked here. Incoming scene open and outgoing
-- responses are not proof that the scene itself finished.
local holy_rumor={id='holy-crest-port-rumor-prior',key='80:93',steps={'step1'},
    no_xp=true,prior_state_confirmation=true,respect_mode=true,
    reason='Novalmauge’s Holy Crest scene confirms the earlier Port rumor finished. It does not confirm this scene or Morjean’s acceptance.'}
assert(Detection.register(holy_rumor),'Invalid/duplicate Holy Crest rumor evidence')
M.rules[holy_rumor.id]=holy_rumor
-- Only a later scene requiring stage 2 can confirm Novalmauge finished.
-- Opening Morjean's acceptance scene does not accept the quest.
local holy_researcher={id='holy-crest-novalmauge-prior',key='80:93',steps={'step1','novalmauge'},
    no_xp=true,prior_state_confirmation=true,respect_mode=true,
    reason='This Holy Crest scene requires your earlier Port rumor and Novalmauge conversation to have finished. Morjean’s acceptance is not yet proved.'}
assert(Detection.register(holy_researcher),'Invalid/duplicate Holy Crest researcher evidence')
M.rules[holy_researcher.id]=holy_researcher
local function holy_prior(id,steps,reason)
    local rule={id=id,key='80:93',steps=steps,reason=reason,
        no_xp=true,prior_state_confirmation=true,respect_mode=true}
    assert(Detection.register(rule),'Invalid/duplicate Holy Crest progression evidence')
    M.rules[rule.id]=rule
    return rule
end
local holy_egg=holy_prior('holy-crest-egg-prior',{'step3'},
    'Morjean’s egg scene confirms you obtained the egg earlier. This does not finish the scene or prove you showed or placed it.')
local holy_show=holy_prior('holy-crest-egg-shown-prior',{'step3','show-egg'},
    'The exact placement offer requires Morjean’s earlier egg scene to have finished. The offer does not place or consume the egg.')
local holy_place=holy_prior('holy-crest-egg-placed-prior',{'step3','show-egg','step4'},
    'Rahal’s remedy offer requires finished egg placement. It does not confirm this remedy scene finished or the remedy was granted.')
local holy_remedy=holy_prior('holy-crest-remedy-owned-prior',{'step3','show-egg','step4','step5'},
    'Rahal’s Holy Crest reminder requires prior egg placement and your own Dragon Curse Remedy. It does not prove the battlefield or reward.')
local holy_scenes={
    [119]={npc=17265243, [56]=holy_show},
    [167]={npc=17461511, [6]=holy_rumor,[7]=holy_researcher},
    [231]={npc=17723419, [65]=holy_researcher,[62]=holy_egg},
    [233]={npc=17731592, [60]=holy_place,[122]=holy_remedy},
}
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function u16(s,o)local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o)local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
function M.reset()M.config=nil;M.owner=nil;M.zone=nil;M.last_time=nil;M.journal={};M.receipts={} end
M.reset()
-- These four keys were previously unscoped: old manual removals did not
-- necessarily create generic override markers. Retain only represented intent:
-- currently unchecked trade + a saved checked-trade snapshot. Empty history is
-- ambiguous, not permission to invent either a correction or a prior action.
local mog_legacy_keys={'104:43','80:58','88:50','96:65'}
local function mog_legacy_capture(c)
    local q=Detection.ensure(c);local saved=q.mog_exit_trade_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local prior=type(c.mog_rank)=='table' and c.mog_rank.owner
    saved={version=1,owner=type(prior)=='string' and prior~='' and prior or false,corrections={},previous=saved}
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,key in ipairs(mog_legacy_keys)do
        local r=type(progress)=='table' and progress[key]
        if type(r)=='table' and type(r.done)=='table' and r.done.trade~=true and type(r.history)=='table'then
            for _,snapshot in ipairs(r.history)do
                if type(snapshot)=='table' and type(snapshot.done)=='table' and snapshot.done.trade==true then
                    saved.corrections[key]=true;break
                end
            end
        end
    end
    -- Snapshot the saved owner once, before the host can rebind rank ownership.
    -- Foreign/unknown provenance can never be reattributed on a later poll.
    q.mog_exit_trade_legacy=saved;return saved
end
local function mog_legacy_apply(c,owner,saved)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or
        Detection.ensure(c).evidence_owner~=owner then return false end
    local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,key in ipairs(mog_legacy_keys)do
        local r=type(progress)=='table' and progress[key]
        if type(saved.corrections)=='table' and saved.corrections[key]==true and
            type(r)=='table' and type(r.done)=='table' and r.done.trade~=true then
            local overrides=type(Detection.ensure(c).manual_overrides)=='table' and Detection.ensure(c).manual_overrides[key]
            if type(overrides)~='table' or overrides.trade~=true then
                changed=Detection.suppress(c,key,'trade') or changed
            end
        end
    end
    -- A same-config owner roundtrip may clear generic overrides. Restore only
    -- the captured original owner's correction, without rescanning old history.
    saved.applied=true;return changed
end
local bastok_accept_legacy_keys={'88:0', '88:2', '88:3', '88:10', '88:11', '88:12', '88:13', '88:15', '88:17', '88:18'}
local function bastok_accept_legacy_capture(c)
    local q=Detection.ensure(c);local saved=q.bastok_accept_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local prior=type(c.mog_rank)=='table' and c.mog_rank.owner
    saved={version=1,owner=type(prior)=='string' and prior~='' and prior or false,corrections={},previous=saved}
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,key in ipairs(bastok_accept_legacy_keys)do
        local r=type(progress)=='table' and progress[key]
        if type(r)=='table' and type(r.done)=='table' and r.done.accept~=true and type(r.history)=='table'then
            for _,snapshot in ipairs(r.history)do
                if type(snapshot)=='table' and type(snapshot.done)=='table' and snapshot.done.accept==true then
                    saved.corrections[key]=true;break
                end
            end
        end
    end
    -- Snapshot the saved owner once, before the host can rebind rank ownership.
    -- Foreign/unknown provenance can never be reattributed on a later poll.
    q.bastok_accept_legacy=saved;return saved
end
local function bastok_accept_legacy_apply(c,owner,saved)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or
        Detection.ensure(c).evidence_owner~=owner then return false end
    local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,key in ipairs(bastok_accept_legacy_keys)do
        local r=type(progress)=='table' and progress[key]
        if type(saved.corrections)=='table' and saved.corrections[key]==true and
            type(r)=='table' and type(r.done)=='table' and r.done.accept~=true then
            local overrides=type(Detection.ensure(c).manual_overrides)=='table' and Detection.ensure(c).manual_overrides[key]
            if type(overrides)~='table' or overrides.accept~=true then
                changed=Detection.suppress(c,key,'accept') or changed
            end
        end
    end
    -- A same-config owner roundtrip may clear generic overrides. Restore only
    -- the captured original owner's correction, without rescanning old history.
    saved.applied=true;return changed
end
local windurst_accept_legacy_keys={'96:3', '96:10', '96:11', '96:12', '96:13', '96:14', '96:15', '96:20'}
local function windurst_accept_legacy_capture(c)
    local q=Detection.ensure(c);local saved=q.windurst_accept_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local prior=type(c.mog_rank)=='table' and c.mog_rank.owner
    saved={version=1,owner=type(prior)=='string' and prior~='' and prior or false,corrections={},previous=saved}
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,key in ipairs(windurst_accept_legacy_keys)do
        local r=type(progress)=='table' and progress[key]
        if type(r)=='table' and type(r.done)=='table' and r.done.accept~=true and type(r.history)=='table'then
            for _,snapshot in ipairs(r.history)do
                if type(snapshot)=='table' and type(snapshot.done)=='table' and snapshot.done.accept==true then
                    saved.corrections[key]=true;break
                end
            end
        end
    end
    -- Snapshot the saved owner once, before the host can rebind rank ownership.
    -- Foreign/unknown provenance can never be reattributed on a later poll.
    q.windurst_accept_legacy=saved;return saved
end
local function windurst_accept_legacy_apply(c,owner,saved)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or
        Detection.ensure(c).evidence_owner~=owner then return false end
    local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,key in ipairs(windurst_accept_legacy_keys)do
        local r=type(progress)=='table' and progress[key]
        if type(saved.corrections)=='table' and saved.corrections[key]==true and
            type(r)=='table' and type(r.done)=='table' and r.done.accept~=true then
            local overrides=type(Detection.ensure(c).manual_overrides)=='table' and Detection.ensure(c).manual_overrides[key]
            if type(overrides)~='table' or overrides.accept~=true then
                changed=Detection.suppress(c,key,'accept') or changed
            end
        end
    end
    -- A same-config owner roundtrip may clear generic overrides. Restore only
    -- the captured original owner's correction, without rescanning old history.
    saved.applied=true;return changed
end
local sandy_jeuno_accept_legacy_keys={{key='80:1',step='step1'},{key='80:8',step='step1'},{key='80:9',step='step1'},{key='80:12',step='accept'},{key='80:15',step='step1'},{key='80:31',step='step1'},{key='104:27',step='accept'},{key='104:28',step='accept'},{key='104:29',step='accept'},{key='104:30',step='accept'}}
local function sandy_jeuno_accept_legacy_capture(c)
    local q=Detection.ensure(c);local saved=q.sandy_jeuno_accept_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local prior=type(c.mog_rank)=='table' and c.mog_rank.owner
    saved={version=1,owner=type(prior)=='string' and prior~='' and prior or false,corrections={},previous=saved}
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,entry in ipairs(sandy_jeuno_accept_legacy_keys)do
        local key,id=entry.key,entry.step
        local r=type(progress)=='table' and progress[key]
        if type(r)=='table' and type(r.done)=='table' and r.done[id]~=true and type(r.history)=='table'then
            for _,snapshot in ipairs(r.history)do
                if type(snapshot)=='table' and type(snapshot.done)=='table' and snapshot.done[id]==true then
                    saved.corrections[key]=true;break
                end
            end
        end
    end
    -- Snapshot the saved owner once, before the host can rebind rank ownership.
    -- Foreign/unknown provenance can never be reattributed on a later poll.
    q.sandy_jeuno_accept_legacy=saved;return saved
end
local function sandy_jeuno_accept_legacy_apply(c,owner,saved)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or
        Detection.ensure(c).evidence_owner~=owner then return false end
    local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,entry in ipairs(sandy_jeuno_accept_legacy_keys)do
        local key,id=entry.key,entry.step
        local r=type(progress)=='table' and progress[key]
        if type(saved.corrections)=='table' and saved.corrections[key]==true and
            type(r)=='table' and type(r.done)=='table' and r.done[id]~=true then
            local overrides=type(Detection.ensure(c).manual_overrides)=='table' and Detection.ensure(c).manual_overrides[key]
            if type(overrides)~='table' or overrides[id]~=true then
                changed=Detection.suppress(c,key,id) or changed
            end
        end
    end
    -- A same-config owner roundtrip may clear generic overrides. Restore only
    -- the captured original owner's correction, without rescanning old history.
    saved.applied=true;return changed
end
local sandy_second_accept_legacy_keys={{key='80:61',step='accept'},{key='80:62',step='step1'},{key='80:66',step='step1'},{key='80:68',step='step1'},{key='80:69',step='step1'},{key='80:72',step='step1'},{key='80:77',step='step1'},{key='80:79',step='step1'},{key='80:80',step='step1'},{key='80:81',step='step1'}}
local function sandy_second_accept_legacy_capture(c)
    local q=Detection.ensure(c);local saved=q.sandy_second_accept_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local prior=type(c.mog_rank)=='table' and c.mog_rank.owner
    saved={version=1,owner=type(prior)=='string' and prior~='' and prior or false,corrections={},previous=saved}
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,entry in ipairs(sandy_second_accept_legacy_keys)do
        local key,id=entry.key,entry.step
        local r=type(progress)=='table' and progress[key]
        if type(r)=='table' and type(r.done)=='table' and r.done[id]~=true and type(r.history)=='table'then
            for _,snapshot in ipairs(r.history)do
                if type(snapshot)=='table' and type(snapshot.done)=='table' and snapshot.done[id]==true then
                    saved.corrections[key]=true;break
                end
            end
        end
    end
    -- Snapshot the saved owner once, before the host can rebind rank ownership.
    -- Foreign/unknown provenance can never be reattributed on a later poll.
    q.sandy_second_accept_legacy=saved;return saved
end
local function sandy_second_accept_legacy_apply(c,owner,saved)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or
        Detection.ensure(c).evidence_owner~=owner then return false end
    local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,entry in ipairs(sandy_second_accept_legacy_keys)do
        local key,id=entry.key,entry.step
        local r=type(progress)=='table' and progress[key]
        if type(saved.corrections)=='table' and saved.corrections[key]==true and
            type(r)=='table' and type(r.done)=='table' and r.done[id]~=true then
            local overrides=type(Detection.ensure(c).manual_overrides)=='table' and Detection.ensure(c).manual_overrides[key]
            if type(overrides)~='table' or overrides[id]~=true then
                changed=Detection.suppress(c,key,id) or changed
            end
        end
    end
    -- A same-config owner roundtrip may clear generic overrides. Restore only
    -- the captured original owner's correction, without rescanning old history.
    saved.applied=true;return changed
end
local bastok_second_accept_legacy_keys={'88:19', '88:20', '88:22', '88:24', '88:25', '88:26', '88:27', '88:29', '88:30', '88:32'}
local function bastok_second_accept_legacy_capture(c)
    local q=Detection.ensure(c);local saved=q.bastok_second_accept_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local prior=type(c.mog_rank)=='table' and c.mog_rank.owner
    saved={version=1,owner=type(prior)=='string' and prior~='' and prior or false,corrections={},previous=saved}
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,key in ipairs(bastok_second_accept_legacy_keys)do
        local r=type(progress)=='table' and progress[key]
        if type(r)=='table' and type(r.done)=='table' and r.done.accept~=true and type(r.history)=='table'then
            for _,snapshot in ipairs(r.history)do
                if type(snapshot)=='table' and type(snapshot.done)=='table' and snapshot.done.accept==true then
                    saved.corrections[key]=true;break
                end
            end
        end
    end
    -- Snapshot the saved owner once, before the host can rebind rank ownership.
    -- Foreign/unknown provenance can never be reattributed on a later poll.
    q.bastok_second_accept_legacy=saved;return saved
end
local function bastok_second_accept_legacy_apply(c,owner,saved)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or
        Detection.ensure(c).evidence_owner~=owner then return false end
    local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,key in ipairs(bastok_second_accept_legacy_keys)do
        local r=type(progress)=='table' and progress[key]
        if type(saved.corrections)=='table' and saved.corrections[key]==true and
            type(r)=='table' and type(r.done)=='table' and r.done.accept~=true then
            local overrides=type(Detection.ensure(c).manual_overrides)=='table' and Detection.ensure(c).manual_overrides[key]
            if type(overrides)~='table' or overrides.accept~=true then
                changed=Detection.suppress(c,key,'accept') or changed
            end
        end
    end
    -- A same-config owner roundtrip may clear generic overrides. Restore only
    -- the captured original owner's correction, without rescanning old history.
    saved.applied=true;return changed
end
local monk_af_accept_legacy_keys={'88:51', '88:52', '88:53'}
local function monk_af_accept_legacy_capture(c)
    local q=Detection.ensure(c);local saved=q.monk_af_accept_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local prior=type(c.mog_rank)=='table' and c.mog_rank.owner
    saved={version=1,owner=type(prior)=='string' and prior~='' and prior or false,corrections={},previous=saved}
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,key in ipairs(monk_af_accept_legacy_keys)do
        local r=type(progress)=='table' and progress[key]
        -- An old manual check followed by Undo can remove the only history
        -- snapshot. Preserve every pre-existing unchecked record on upgrade,
        -- including indistinguishable empty/viewed records. Never-seen guides
        -- have no record and remain eligible for the new automatic endpoint.
        if type(r)=='table' and not (type(r.done)=='table' and r.done.accept==true) then
            saved.corrections[key]=true
        end
    end
    -- Snapshot the saved owner once, before the host can rebind rank ownership.
    -- Foreign/unknown provenance can never be reattributed on a later poll.
    q.monk_af_accept_legacy=saved;return saved
end
local function monk_af_accept_legacy_apply(c,owner,saved)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or
        Detection.ensure(c).evidence_owner~=owner then return false end
    local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,key in ipairs(monk_af_accept_legacy_keys)do
        local r=type(progress)=='table' and progress[key]
        if type(saved.corrections)=='table' and saved.corrections[key]==true and
            type(r)=='table' and not (type(r.done)=='table' and r.done.accept==true) then
            local overrides=type(Detection.ensure(c).manual_overrides)=='table' and Detection.ensure(c).manual_overrides[key]
            if type(overrides)~='table' or overrides.accept~=true then
                changed=Detection.suppress(c,key,'accept') or changed
            end
        end
    end
    -- A same-config owner roundtrip may clear generic overrides. Restore only
    -- the captured original owner's correction, without rescanning old history.
    saved.applied=true;return changed
end
local mixed_af_accept_legacy_keys={{key='88:55',step='accept'},{key='120:141',step='step1'},{key='120:142',step='step1'},{key='96:81',step='step1'}}
local function mixed_af_accept_legacy_capture(c)
    local q=Detection.ensure(c);local saved=q.mixed_af_accept_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local prior=type(c.mog_rank)=='table' and c.mog_rank.owner
    saved={version=1,owner=type(prior)=='string' and prior~='' and prior or false,corrections={},previous=saved}
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,entry in ipairs(mixed_af_accept_legacy_keys)do
        local key,id=entry.key,entry.step
        local r=type(progress)=='table' and progress[key]
        -- An old manual check followed by Undo can remove the only history
        -- snapshot. Preserve every pre-existing unchecked record on upgrade,
        -- including indistinguishable empty/viewed records. Never-seen guides
        -- have no record and remain eligible for the new automatic endpoint.
        if type(r)=='table' and not (type(r.done)=='table' and r.done[id]==true) then
            saved.corrections[key]=true
        end
    end
    -- Snapshot the saved owner once, before the host can rebind rank ownership.
    -- Foreign/unknown provenance can never be reattributed on a later poll.
    q.mixed_af_accept_legacy=saved;return saved
end
local function mixed_af_accept_legacy_apply(c,owner,saved)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or
        Detection.ensure(c).evidence_owner~=owner then return false end
    local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,entry in ipairs(mixed_af_accept_legacy_keys)do
        local key,id=entry.key,entry.step
        local r=type(progress)=='table' and progress[key]
        if type(saved.corrections)=='table' and saved.corrections[key]==true and
            type(r)=='table' and not (type(r.done)=='table' and r.done[id]==true) then
            local overrides=type(Detection.ensure(c).manual_overrides)=='table' and Detection.ensure(c).manual_overrides[key]
            if type(overrides)~='table' or overrides[id]~=true then
                changed=Detection.suppress(c,key,id) or changed
            end
        end
    end
    -- A same-config owner roundtrip may clear generic overrides. Restore only
    -- the captured original owner's correction, without rescanning old history.
    saved.applied=true;return changed
end
local rng_af_accept_legacy_keys={{key='96:74',step='step1'}}
local function rng_af_accept_legacy_capture(c)
    local q=Detection.ensure(c);local saved=q.rng_af_accept_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local prior=type(c.mog_rank)=='table' and c.mog_rank.owner
    saved={version=1,owner=type(prior)=='string' and prior~='' and prior or false,corrections={},previous=saved}
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,entry in ipairs(rng_af_accept_legacy_keys)do
        local key,id=entry.key,entry.step
        local r=type(progress)=='table' and progress[key]
        -- An old manual check followed by Undo can remove the only history
        -- snapshot. Preserve every pre-existing unchecked record on upgrade,
        -- including indistinguishable empty/viewed records. Never-seen guides
        -- have no record and remain eligible for the new automatic endpoint.
        if type(r)=='table' and not (type(r.done)=='table' and r.done[id]==true) then
            saved.corrections[key]=true
        end
    end
    -- Snapshot the saved owner once, before the host can rebind rank ownership.
    -- Foreign/unknown provenance can never be reattributed on a later poll.
    q.rng_af_accept_legacy=saved;return saved
end
local function rng_af_accept_legacy_apply(c,owner,saved)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or
        Detection.ensure(c).evidence_owner~=owner then return false end
    local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,entry in ipairs(rng_af_accept_legacy_keys)do
        local key,id=entry.key,entry.step
        local r=type(progress)=='table' and progress[key]
        if type(saved.corrections)=='table' and saved.corrections[key]==true and
            type(r)=='table' and not (type(r.done)=='table' and r.done[id]==true) then
            local overrides=type(Detection.ensure(c).manual_overrides)=='table' and Detection.ensure(c).manual_overrides[key]
            if type(overrides)~='table' or overrides[id]~=true then
                changed=Detection.suppress(c,key,id) or changed
            end
        end
    end
    -- A same-config owner roundtrip may clear generic overrides. Restore only
    -- the captured original owner's correction, without rescanning old history.
    saved.applied=true;return changed
end
local sandy_job_accept_legacy_keys={{key='80:84',step='step1'},{key='80:87',step='step1'},{key='80:88',step='step1'},{key='80:90',step='step2'},{key='80:95',step='step1'},{key='80:105',step='step1'},{key='80:108',step='step1'},{key='80:109',step='step1'}}
local function sandy_job_accept_legacy_capture(c)
    local q=Detection.ensure(c);local saved=q.sandy_job_accept_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local prior=type(c.mog_rank)=='table' and c.mog_rank.owner
    saved={version=1,owner=type(prior)=='string' and prior~='' and prior or false,corrections={},previous=saved}
    local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,entry in ipairs(sandy_job_accept_legacy_keys)do
        local key,id=entry.key,entry.step
        local r=type(progress)=='table' and progress[key]
        if type(r)=='table' and type(r.done)=='table' and r.done[id]~=true and type(r.history)=='table'then
            for _,snapshot in ipairs(r.history)do
                if type(snapshot)=='table' and type(snapshot.done)=='table' and snapshot.done[id]==true then
                    saved.corrections[key]=true;break
                end
            end
        end
    end
    -- Snapshot the saved owner once, before the host can rebind rank ownership.
    -- Foreign/unknown provenance can never be reattributed on a later poll.
    q.sandy_job_accept_legacy=saved;return saved
end
local function sandy_job_accept_legacy_apply(c,owner,saved)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or
        Detection.ensure(c).evidence_owner~=owner then return false end
    local changed=false;local progress=type(c.quest_steps)=='table' and c.quest_steps.progress
    for _,entry in ipairs(sandy_job_accept_legacy_keys)do
        local key,id=entry.key,entry.step
        local r=type(progress)=='table' and progress[key]
        if type(saved.corrections)=='table' and saved.corrections[key]==true and
            type(r)=='table' and type(r.done)=='table' and r.done[id]~=true then
            local overrides=type(Detection.ensure(c).manual_overrides)=='table' and Detection.ensure(c).manual_overrides[key]
            if type(overrides)~='table' or overrides[id]~=true then
                changed=Detection.suppress(c,key,id) or changed
            end
        end
    end
    -- A same-config owner roundtrip may clear generic overrides. Restore only
    -- the captured original owner's correction, without rescanning old history.
    saved.applied=true;return changed
end
-- Preserve only represented, explicit pre-mapping Prince unchecks. Empty/viewed
-- records and history removed by Undo are not evidence of a prior correction.
local function prince_explicit_uncheck(c)
    local outer=type(c.quest_steps)=='table' and c.quest_steps.progress
    local r=type(outer)=='table' and outer['128:67']
    if type(r)~='table' or type(r.done)~='table' or r.done.accept~=nil and r.done.accept~=false or type(r.history)~='table' then return false end
    for _,h in ipairs(r.history)do
        if type(h)=='table' and type(h.done)=='table' and h.done.accept==true then return true end
    end
    return false
end
local function prince_legacy_capture(c,owner)
    local q=type(c.step_detection)=='table' and c.step_detection
    local saved=q and q.prince_accept_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local rank=type(c.mog_rank)=='table' and c.mog_rank.owner
    local evidence=q and q.evidence_owner
    saved={version=1,owner=type(rank)=='string' and rank~='' and rank or false,
        evidence_owner=evidence,explicit_uncheck=prince_explicit_uncheck(c),previous=saved}
    -- Unknown or conflicting provenance is never repaired into permission.
    saved.rejected=saved.owner~=owner or evidence~=nil and evidence~=saved.owner or
        c.step_detection~=nil and type(c.step_detection)~='table'
    Detection.ensure(c).prince_accept_legacy=saved
    return saved
end
local function prince_legacy_apply(c,owner,saved)
    if saved.applied or saved.rejected or not saved.explicit_uncheck then return false end
    local q=Detection.ensure(c)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or q.evidence_owner~=owner then
        saved.rejected=true;return false
    end
    -- Recheck current state after binding; never reassert a captured correction
    -- after a user recheck, erased history, or a replaced unrelated record.
    if not prince_explicit_uncheck(c)then saved.applied=true;return false end
    local changed=Detection.suppress(c,'128:67','accept')
    if changed then saved.applied=true end
    return changed
end
-- Preserve only represented, explicit pre-mapping Friends unchecks. Empty/viewed
-- records and history removed by Undo are not evidence of a prior correction.
local function friends_explicit_uncheck(c)
    local outer=type(c.quest_steps)=='table' and c.quest_steps.progress
    local r=type(outer)=='table' and outer['128:19']
    if type(r)~='table' or type(r.done)~='table' or r.done.accept~=nil and r.done.accept~=false or type(r.history)~='table' then return false end
    for _,h in ipairs(r.history)do
        if type(h)=='table' and type(h.done)=='table' and h.done.accept==true then return true end
    end
    return false
end
local function friends_legacy_capture(c,owner)
    local q=type(c.step_detection)=='table' and c.step_detection
    local saved=q and q.friends_accept_legacy
    if type(saved)=='table' and saved.version==1 then return saved end
    local rank=type(c.mog_rank)=='table' and c.mog_rank.owner
    local evidence=q and q.evidence_owner
    saved={version=1,owner=type(rank)=='string' and rank~='' and rank or false,
        evidence_owner=evidence,explicit_uncheck=friends_explicit_uncheck(c),previous=saved}
    -- Unknown or conflicting provenance is never repaired into permission.
    saved.rejected=saved.owner~=owner or evidence~=nil and evidence~=saved.owner or
        c.step_detection~=nil and type(c.step_detection)~='table'
    Detection.ensure(c).friends_accept_legacy=saved
    return saved
end
local function friends_legacy_apply(c,owner,saved)
    if saved.applied or saved.rejected or not saved.explicit_uncheck then return false end
    local q=Detection.ensure(c)
    if type(owner)~='string' or owner=='' or saved.owner~=owner or
        type(c.mog_rank)~='table' or c.mog_rank.owner~=owner or q.evidence_owner~=owner then
        saved.rejected=true;return false
    end
    -- Recheck current state after binding; never reassert a captured correction
    -- after a user recheck, erased history, or a replaced unrelated record.
    if not friends_explicit_uncheck(c)then saved.applied=true;return false end
    local changed=Detection.suppress(c,'128:19','accept')
    if changed then saved.applied=true end
    return changed
end
function M.bind(c,owner,city_capture,qualified_capture,...)
    local artifact_ticket,literal_ticket=...
    if type(c)~='table'then M.reset();return false end
    if select('#',...)==0 then artifact_ticket=artifact_context(c,owner)end
    if select('#',...)<2 then literal_ticket=literal_context(c,owner)end
    LiteralHistory.before_bind(c,owner)
    ArtifactHistory.before_bind(c,owner)
    if city_capture==nil then local flames,headlines;flames,headlines,city_capture=require('city_acceptance_history').capture(c,owner) end
    if qualified_capture==nil then qualified_capture=require('qualified_checkpoint_history').capture(c,owner) end
    local friends_saved=friends_legacy_capture(c,owner)
    local prince_saved=prince_legacy_capture(c,owner)
    local saved=mog_legacy_capture(c)
    local monk_af_saved=monk_af_accept_legacy_capture(c)
    local mixed_af_saved=mixed_af_accept_legacy_capture(c)
    local rng_af_saved=rng_af_accept_legacy_capture(c)
    local bastok_saved=bastok_accept_legacy_capture(c)
    local windurst_saved=windurst_accept_legacy_capture(c)
    local sandy_job_saved=sandy_job_accept_legacy_capture(c)
    local bastok_second_saved=bastok_second_accept_legacy_capture(c)
    local sandy_jeuno_saved=sandy_jeuno_accept_legacy_capture(c)
    local sandy_second_saved=sandy_second_accept_legacy_capture(c)
    local zinc_saved=Zinc.capture(c)
    local possession_saved=Possession.capture(c)
    local norg_saved=NorgPossession.capture(c)
    if M.config~=c or M.owner~=owner then M.reset();M.config=c;M.owner=owner end
    local artifact_bound,changed=artifact_pcall(Detection.bind,c,owner)
    if not artifact_bound then artifact_reject_host(c);literal_reject_host(c);artifact_error(changed,0)end
    local artifact_valid=artifact_context_valid(artifact_ticket,c,owner)
    if artifact_equal(artifact_get(M,'config'),c) and artifact_type(artifact_get(M,'owner'))=='string' and artifact_type(owner)=='string' and artifact_get(M,'owner')==owner and artifact_valid then
        changed=artifact_commit(c,owner) or changed
    end
    changed=Detection.preserve_city_acceptance(c,owner,city_capture) or changed
    changed=Detection.preserve_qualified_checkpoint(c,owner,qualified_capture) or changed
    local literal_valid=literal_context_valid(literal_ticket,c,owner)
    if literal_equal(literal_get(M,'config'),c) and literal_type(literal_get(M,'owner'))=='string' and literal_type(owner)=='string' and literal_get(M,'owner')==owner and literal_valid then
        changed=literal_commit(c,owner) or changed
    end
    changed=friends_legacy_apply(c,owner,friends_saved) or changed
    changed=prince_legacy_apply(c,owner,prince_saved) or changed
    changed=monk_af_accept_legacy_apply(c,owner,monk_af_saved) or changed
    changed=mixed_af_accept_legacy_apply(c,owner,mixed_af_saved) or changed
    changed=rng_af_accept_legacy_apply(c,owner,rng_af_saved) or changed
    changed=sandy_job_accept_legacy_apply(c,owner,sandy_job_saved) or changed
    changed=bastok_second_accept_legacy_apply(c,owner,bastok_second_saved) or changed
    changed=sandy_second_accept_legacy_apply(c,owner,sandy_second_saved) or changed
    changed=sandy_jeuno_accept_legacy_apply(c,owner,sandy_jeuno_saved) or changed
    changed=windurst_accept_legacy_apply(c,owner,windurst_saved) or changed
    changed=bastok_accept_legacy_apply(c,owner,bastok_saved) or changed
    changed=Zinc.restore(c,owner,zinc_saved) or changed
    changed=Possession.restore(c,owner,possession_saved) or changed
    changed=NorgPossession.restore(c,owner,norg_saved) or changed
    return mog_legacy_apply(c,owner,saved) or changed
end
local function ready(c,state,ctx,now)
    if type(c)~='table' or type(state)~='table' or type(state.active)~='table' or type(state.completed)~='table' or type(state.saved)~='table' or
        type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or not integer(ctx.zone,1,511) or
        state.owner~=ctx.owner or state.bound_config~=c or not integer(now,0,4102444800)then M.reset();return false end
    M.bind(c,ctx.owner)
    if M.zone~=ctx.zone or M.last_time and now<M.last_time then M.reset();M.config=c;M.owner=ctx.owner;M.zone=ctx.zone end
    M.last_time=now
    if Detection.ensure(c).mode[1]==0 then M.journal={};M.receipts={};return false end
    return true
end
local function self_identity(core,ctx,early)
    local ok,result=pcall(function()
        local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(name)~='string' or not integer(id,1,4294967295) or tostring(id)..':'..name~=ctx.owner or zone~=ctx.zone or
            not early and (p:GetIsZoning()~=0 or not integer(p:GetMainJobLevel(),1,99))then return nil end
        return p
    end)
    return ok and result or nil
end
function M.journal_context(core,settings)
    local ok,ctx=pcall(function()
        local party=core:GetMemoryManager():GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(settings)~='table' or name~=settings.name or id~=settings.server_id or type(name)~='string' or name=='' or
            not integer(id,1,4294967295) or not integer(zone,1,511)then return nil end
        return {owner=tostring(id)..':'..name,zone=zone}
    end)
    return ok and ctx or nil
end
function M.suspend(c,state,core,settings,now)
    local ctx=M.journal_context(core,settings)
    if not ready(c,state,ctx,now) or not self_identity(core,ctx,true)then M.reset();return false end
    return true
end
function M.invalid(event)
    local id=require('quest_ingress_guard').identity(event)
    if id==nil or id==0x056 or id==0x00A or id==0x00B then M.reset();return true end
    return false
end
local function fresh(state,port,kind,id,value)
    local r=M.receipts[port] and M.receipts[port][kind]
    local j=M.journal[port] and M.journal[port][kind]
    return r and r.owner==M.owner and r.config==M.config and r.zone==M.zone and
        r.seen_at<=M.last_time and j and j[id]==value and Journal.flag(state,kind,port,id)==value
end
local function journal_steps(c,state,now,owner,player)
    local changed=false
    for _,entry in ipairs(M.endpoints)do
        local port,id=entry.port,entry.id
        if entry.accepted_rule and fresh(state,port,'active',id,true) and
            (not entry.accepted_requires_incomplete or fresh(state,port,'completed',id,false)) and
            not fresh(state,port,'completed',id,true) and Journal.flag(state,'completed',port,id)~=true then
            if Detection.observe(c,entry.accepted_rule,now,owner)then changed=true end
        end
        if entry.completed_rule and fresh(state,port,'completed',id,true)then
            if Detection.observe(c,entry.completed_rule,now,owner)then changed=true end
        end
    end
    if player and fresh(state,88,'active',1,true) and fresh(state,88,'completed',1,false) then
        changed=Zinc.observe(c,player,now,owner) or changed
    end
    if player then
        for _,entry in ipairs(Possession.quests)do
            if fresh(state,entry.port,'active',entry.id,true) and fresh(state,entry.port,'completed',entry.id,false)then
                changed=Possession.observe(c,entry,player,now,owner) or changed
            end
        end
    end
    if player then
        for _,entry in ipairs(NorgPossession.quests)do
            if fresh(state,entry.port,'active',entry.id,true) and fresh(state,entry.port,'completed',entry.id,false)then
                changed=NorgPossession.observe(c,entry,player,now,owner) or changed
            end
        end
    end
    return changed
end
local function holy_scene(c,state,e,core,ctx,now)
    if type(ctx)~='table' then return false end
    local zone=ctx.zone
    local scenes=holy_scenes[zone]
    if not scenes then return false end
    local npc=scenes.npc
    local plain=e.id==0x032
    if e.size~=(plain and 20 or 52) then return false end
    local data=e.data;local o=plain and 8 or 40
    local scene=u16(data,o+4)
    local rule=scenes[scene]
    if not rule then return false end
    local opening=rule==holy_rumor or rule==holy_researcher
    if u32(data,4)~=npc or u16(data,o)~=npc%4096 or
        u16(data,o+2)~=zone or u16(data,o+6)~=(plain and 0 or 8) or
        u16(data,o+8)~=zone or u16(data,o+10)~=0 or
        not plain and data:sub(9,40)~=string.rep('\0',32) then return false end
    if not ready(c,state,ctx,now) then return false end
    local owner=ctx.owner
    if not self_identity(core,ctx) or state.owner~=owner or state.bound_config~=c or
        ctx.owner~=owner or ctx.zone~=zone or M.config~=c or M.owner~=owner or M.zone~=zone or M.last_time~=now or
        Journal.flag(state,'completed',80,93)==true then return false end
    local active=Journal.flag(state,'active',80,93)
    if (opening and active==true) or (not opening and (active~=true or state.saved[80])) then return false end
    -- A personal, quest-specific later choice is itself positive proof of the
    -- earlier scene. It does not require a new negative journal from zoning.
    return Detection.observe(c,rule,now,owner)
end
function M.incoming(c,state,event,core,ctx,now)
    local e=Packet.read(event);if not e then M.invalid(event);return false end
    if e.id==0x00A or e.id==0x00B then M.reset();return false end
    if e.id==0x032 or e.id==0x034 then return holy_scene(c,state,e,core,ctx,now)end
    if e.id~=0x056 then return false end
    if not ready(c,state,ctx,now)then return false end
    if not self_identity(core,ctx,true)then M.reset();return false end
    if e.size~=40 then M.reset();return false end
    local section=u16(e.data,36)
    local port,kind
    if section==80 or section==88 or section==96 or section==104 or section==112 or section==120 or section==128 or section==136 then port=section;kind='active'
    elseif section==144 or section==152 or section==160 or section==168 or section==176 or section==184 or section==192 or section==200 then port=section-64;kind='completed'
    else return false end
    local snapshot=Journal.new();if not Journal.ingest(snapshot,e)then M.reset();return false end
    M.journal[port]=M.journal[port] or {};M.journal[port][kind]={}
    for _,entry in ipairs(M.endpoints)do
        if entry.port==port then M.journal[port][kind][entry.id]=Journal.flag(snapshot,kind,port,entry.id)end
    end
    M.receipts[port]=M.receipts[port] or {}
    M.receipts[port][kind]={owner=ctx.owner,config=c,zone=ctx.zone,seen_at=now}
    local player=self_identity(core,ctx)
    return player and journal_steps(c,state,now,ctx.owner,player) or false
end
function M.refresh(c,state,core,ctx,now)
    if not ready(c,state,ctx,now)then return false end
    local player=self_identity(core,ctx)
    if not player then if not self_identity(core,ctx,true)then M.reset()end;return false end
    return journal_steps(c,state,now,ctx.owner,player)
end
return M
