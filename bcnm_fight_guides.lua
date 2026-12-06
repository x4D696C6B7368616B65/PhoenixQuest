-- Read-only fight plans. No character state, packets, timers, saves or completion flags.
local M = {}
M.commit = '21dff3a01128c1905fd794ae667429beeae30cb4'
M.guides = {
 {
  name = 'Under Observation', cap = 40, players = 3, minutes = 15, seals = 40, orb = 'Star Orb',
  zone = 'Horlais Peak', entry = 'Burning Circle',
  source = 'Horlais_Peak/under_observation', mobs = {'Horlais_Peak/Sobbing_Eyes', 'Horlais_Peak/Compound_Eyes'},
  roles = 'Suggested: two NIN damage/holding roles plus a healer/kiter (RDM or WHM). Assign one player to keep Sobbing Eyes away while the other two remove the Compound Eyes. Bring medicines, food and enough tools for every planned orb. This is a suggested plan, not a Phoenix-tested guarantee.',
  opening = 'Agree on the first Compound Eyes and the Sobbing holder before engaging. Buff and restore resources first. Keep the boss separated; focus one Compound Eyes, then the remaining Compound Eyes, then Sobbing Eyes. Avoid splitting damage across adds.',
  threats = 'Pinned scripts: both eye types resist dark sleep outright; Sobbing also resists light sleep outright. Do not build the plan around Sleep/Soporific. Silence resistance is high, not blanket immunity. Sobbing can choose Bindga/Breakga when its target is beyond 4 yalms, or Firaga/Stun nearby. Kiting does not make its spells harmless. Both use Hex Eye, Death Ray and Petro Gaze; Catharsis becomes an option at half HP or lower.',
  recovery = 'If the holder is disabled, call for help immediately and have the other holder take pressure while healing catches up. Stop damage briefly to stabilize instead of letting the healer acquire everything. Do not repeatedly waste MP trying dark sleep. If the party wipes or the timer runs out, record the actual result; restarting the guide is not a new orb or run.',
  loot = 'Peacock Charm appears in the pinned loot table, but a clear does not guarantee it. Verify the actual chest/pool and final recipients. Do not mark a win merely because a PCC appeared in inventory.',
 },
 {
  name = 'Petrifying Pair', cap = 30, seals = 30, orb = 'Sky Orb',
  zone = 'Ghelsba Outpost', entry = 'Hut Door (G-10, near F-10, on the large Orc hut)',
  source = 'Ghelsba_Outpost/petrifying_pair', mobs = {'Ghelsba_Outpost/Kalamainu', 'Ghelsba_Outpost/Kilioa'},
  extra_sources = {'scripts/actions/mobskills/baleful_gaze_lizard.lua', 'scripts/globals/mobskills.lua', 'sql/spell_list.sql'},
  roles = 'Suggested: two durable melee/holding roles (for example NIN/WAR) plus WHM support. One holds the spare lizard while the party focuses the first. Plan around level-30 abilities, not your uncapped kit. Bring healing supplies and tools; do not assume a higher-level status-removal spell will be available.',
  opening = 'Assign Kalamainu as the first target and a separate holder for Kilioa before engaging. Buff, restore MP, separate the lizards and keep the healer away from their facing. Finish Kalamainu, then bring both damage dealers onto Kilioa. The order is a simple party convention, not a scripted weakness.',
  threats = 'Pinned scripts: both lizards are immune to dark and light sleep. Baleful Gaze can petrify if you face it when it resolves; shadows do not stop it. Both use Secretion when engaged. Their move selection includes Baleful Gaze with a higher weight than each individual other entry, plus Tail Blow, Fireball, Brain Crush, Plague Breath and Infrasonics. Treat gaze positioning as a priority, not a sleep-control fight.',
  recovery = 'Suggested: turn away at the gaze tell and stay turned until it resolves. If a holder is disabled, the other must be ready to take over while the healer stays clear. Do not assume status removal is available under this cap. Avoid feeding both lizards damage while the party is unstable. A wipe or timeout is not a successful clear.',
  loot = 'Leaping Boots is a possible pinned-table reward, not guaranteed. Confirm the armoury crate and actual distribution before ending capture; a catalogue listing is not a received drop.',
 },
 {
  name = 'Shooting Fish', cap = 20, seals = 20, orb = 'Cloudy Orb',
  zone = 'Horlais Peak', entry = 'Burning Circle',
  source = 'Horlais_Peak/shooting_fish', mobs = {'Horlais_Peak/Sniper_Pugil', 'Horlais_Peak/Archer_Pugil'},
  extra_sources = {'scripts/globals/job_utils/summoner.lua', 'scripts/actions/abilities/pets/searing_light.lua', 'scripts/actions/mobskills/counterspore.lua', 'src/map/lua/lua_base_entity.cpp', 'sql/mob_skill_lists.sql', 'sql/mob_skills.sql'},
  roles = 'Suggested burst plan: three prepared SMNs, with Carbuncle and an agreed Astral Flow / Searing Light sequence. It normally takes at least 40 MP at Lv 20 and empties your MP when used. Plan MP recovery and check cooldowns before spending the orb. This is a suggested tactic, not a tested Phoenix clear.',
  opening = 'Agree who engages and where the avatar will hold the fish. Keep players back and group the enemies around the avatar for coordinated area damage. Target the Sniper for the opening, then finish survivors together; do not have three players attacking different fish. If you cannot execute the burst setup, stop before entry and choose another party plan.',
  threats = 'Pinned scripts configure stand-back behavior and Counterspore for both fish types. Counterspore is a ranged water attack that ignores shadows and can knock back. When the Sniper uses it, it adds temporary hate for its target to both living Archers. Keep players back while avatars engage; do not assume the fish will stay on separate targets.',
  recovery = 'If an avatar falls, coordinate replacement and healing rather than sending players into the pack separately. Reassess remaining MP, pact timers and battlefield time before another burst. Never treat a failed attempt as a free reset of the orb or cooldowns.',
  loot = 'The pinned table includes Mannequin Head, a possible Mannequin Body and a scroll/pact reward group. Check the actual pool, not the expected table, and wait for recipient assignment. No item in this guide is evidence of a clear or acquisition.',
 },
 {
  name = 'Charming Trio', cap = 20, seals = 20, orb = 'Cloudy Orb',
  zone = "Balga's Dais", entry = 'Burning Circle',
  source = 'Balgas_Dais/charming_trio', mobs = {'Balgas_Dais/Prune', 'Balgas_Dais/Pepper', 'Balgas_Dais/Phoedme'},
  roles = 'Suggested: a durable main holder, a second holder who can also deal damage, and a healer; WAR/MNK, another WAR/MNK or PLD/WAR, and WHM is a starting point. Bring cap-appropriate gear and backup healing. Assign the spare targets before entering.',
  opening = 'Buff before moving into sound range. Mark Prune first, Pepper second and Phoedme last as a simple call order, not a scripted weakness. Have one holder pick up the spare leeches while the group burns the first target; transfer one at a time until all three are down.',
  threats = 'Pinned scripts: all three leeches are immune to light and dark sleep. Each selects Drain or Aspir and is configured for sound detection. Do not plan on Sleep or Lullaby for crowd control. Make the approach together rather than letting the healer reach the pack first.',
  recovery = 'If the spare holder is overwhelmed, call for a pickup early. Keep damage on the most nearly defeated leech when safe so the party rapidly takes one enemy out of the fight. If the healer is getting targeted, reclaim the loose leech and restore MP before pushing.',
  loot = 'Examples from the pinned loot table include Platoon weapons and Fiend Blood. A table entry is not proof of a drop; verify the actual pool and recipients.',
 },
 {
  name = 'Royal Jelly', cap = 40, seals = 40, orb = 'Star Orb',
  zone = 'Waughroon Shrine', entry = 'Burning Circle',
  source = 'Waughroon_Shrine/royal_jelly', mobs = {'Waughroon_Shrine/Princess_Jelly', 'Waughroon_Shrine/Queen_Jelly'},
  roles = 'Suggested: two geared damage dealers, such as WAR and DRG, plus a healer/support. Take cap-appropriate weapons and food. One damage dealer should be ready to hold the Queen if she appears; do not build around Sleep.',
  opening = 'Buff and restore resources before triggering the pack. Agree to focus the nearest-to-center Princess that is still vulnerable, then switch quickly as each dies. Use reliable damage; do not blindly favor one elemental spell across the whole pack. The goal is to kill all eight Princesses before they merge.',
  threats = 'Pinned scripts: the Princesses walk toward the center, regenerate, absorb their assigned elements and become invulnerable there. When all surviving Princesses reach center, they merge into a Queen with their combined remaining HP. Both forms are immune to light and dark sleep. The Queen can cast Bindga.',
  recovery = 'Do not keep attacking a Princess that already reached center. Finish remaining vulnerable Princesses or focus the Queen once she spawns. Reassign the main holder immediately, keep enough MP to heal through the fallback fight and avoid bunching up for Bindga.',
  loot = 'The pinned table includes Utsusemi: Ni and Erase as possibilities, not guaranteed. Verify the actual chest and wait for final distribution.',
 },
 {
  name = 'Steamed Sprouts', cap = 40, players = 6, minutes = 30, seals = 40, orb = 'Star Orb',
  zone = "Balga's Dais", entry = 'Burning Circle',
  source = 'Balgas_Dais/steamed_sprouts', mobs = {'Balgas_Dais/Dvorovoi', 'Balgas_Dais/Domovoi'},
  roles = 'Suggested six: PLD/WAR to pull and hold, BRD for area sleep, WHM for healing/status removal, and three damage dealers. Brief a backup holder and backup crowd control before entry. Treat the control plan as a suggested tactic, not a promise that every Lullaby lands.',
  opening = 'Buff, assign the puller and position the BRD before engaging. Group the linked pack for area control, then pull the active target away from sleepers. Suggested: burn Dvorovoi first to remove spell pressure, then kill Domovoi one at a time. Avoid area damage around sleepers.',
  threats = 'Pinned scripts: Dvorovoi is in a linked group with seven Domovoi; it can choose Paralyga, Blindga or Flood. The battlefield needs the whole group defeated, not just Dvorovoi. Domovoi are flagged charmable in the pinned script, but that is not a guarantee of a successful Charm.',
  recovery = 'Call early if the group wakes or the first song misses; refresh control and let the backup holder pick up loose mobs. Prioritize Paralyna on the player restoring control. If Dvorovoi is already down, keep one Domovoi active at a time until the pack is gone.',
  loot = 'Enhancing Earring is a possible pinned reward. Confirm actual victory and the armoury crate, and wait for reward distribution before ending capture.',
 },
 {
  name = "The Worm's Turn", cap = 40, players = 6, minutes = 30, seals = 40, orb = 'Star Orb',
  zone = 'Waughroon Shrine', entry = 'Burning Circle',
  source = 'Waughroon_Shrine/worms_turn', mobs = {'Waughroon_Shrine/Flayer_Franz', 'Waughroon_Shrine/Flesh_Eater'},
  extra_sources = {'scripts/mixins/draw_in.lua'},
  roles = 'Suggested six: a durable holder, WHM, BRD or other add control, and three damage dealers. Ranged damage is useful for staying spread, but do not count on out-ranging the boss indefinitely. Bring cap-appropriate gear and earth resistance support such as Barstonra.',
  opening = 'Buff and assign the main assist before the pull. Spread, put the holder on Flayer Franz, and keep the healer away from the group taking Stonega. If adds are controlled, focus Franz, then pick off Flesh Eaters. If control is shaky, remove dangerous loose adds first. All sixteen worms must fall to reveal the crate.',
  threats = 'Pinned scripts: Flayer Franz and fifteen Flesh Eaters are linked. Franz uses a draw-in mixin and is immune to Silence and both sleep types. Franz and the adds can choose Stone II, Stonega, Rasp, Bind or Stoneskin. Flesh Eaters are flagged charmable, but do not make a clear depend on every control attempt landing.',
  recovery = 'Call out a lost position or group cast, spread again and stabilize the holder. Reassign control to the adds that are still hitting the party. Avoid pulling the healer into the pack while recovering; do not keep casting Sleep or Silence on Franz.',
  loot = 'Start the ledger inside before opening the Armoury Crate. Opening it rolls the loot and triggers victory; killing the worms alone is not a win. Wait for the final lot recipients before finishing the ledger. Spirit Torque and Nemesis Earring are possible, not guaranteed.',
 },
 {
  name = 'Double Dragonian', cap = 0, players = 6, minutes = 30, seals = 30, seal_type = 'Kindred seals', orb = 'Clotho Orb',
  zone = 'Horlais Peak', entry = 'Burning Circle',
  source = 'Horlais_Peak/double_dragonian', mobs = {'Horlais_Peak/Dragonian_Berzerker', 'Horlais_Peak/Dragonian_Minstrel'},
  extra_sources = {'scripts/globals/battlefield.lua', 'sql/mob_skill_lists.sql', 'sql/mob_skills.sql', 'scripts/actions/mobskills/body_slam.lua', 'scripts/actions/mobskills/heavy_stomp.lua', 'scripts/actions/mobskills/voidsong.lua', 'scripts/actions/mobskills/thornsong_powerful.lua'},
  roles = 'Suggested six for this uncapped KSNM: a primary tank, a durable off-tank, WHM, RDM or BRD support, and two strong damage dealers. Assign a separate holder for the Berzerker. Bring backup healing and do not rely on sleep as your only way to split the pair.',
  opening = 'Buff before entering combat and spread so the healer is away from both targets. Hold the Berzerker separately while the group burns the Minstrel to remove its songs and Lullaby. Then regroup on the Berzerker. This is a suggested order, not a scripted weakness.',
  threats = 'Pinned scripts: both dragons have high light/dark sleep resistance, not stated sleep immunity. Both are immune to terror and petrification. The Minstrel is also immune to Silence and can use Horde Lullaby, Voidsong, Lodesong and Thornsong. After Soul Voice, Thornsong can apply stronger damage spikes. Both dragons have built-in TP gain and Double Attack. The Berzerker uses radial Body Slam and Heavy Stomp; Heavy Stomp can paralyze.',
  recovery = 'If the split fails or support is slept, call for help and have the backup holder separate the loose dragon. Keep support out of the Berzerker\'s area attacks. Clear paralysis and restore key buffs after Voidsong. Pause melee hits into the stronger Thornsong spikes rather than making the healer cover preventable damage.',
  loot = 'The pinned loot table includes weapon possibilities such as Subduer and Destroyers. Confirm the actual armoury crate and then who received each item. The ledger records only the number of seals and the orb name, not a separate seal-type field.',
 },
 {
  name = 'Up in Arms', cap = 60, seals = 60, orb = 'Moon Orb',
  zone = 'Waughroon Shrine', entry = 'Burning Circle',
  source = 'Waughroon_Shrine/up_in_arms', mobs = {'Waughroon_Shrine/Fee'},
  extra_sources = {'scripts/actions/mobskills/maelstrom.lua', 'sql/mob_skill_lists.sql'},
  roles = 'Suggested trio: a dependable tank, a healer and a strong damage dealer. For example, PLD/WAR, WHM and a geared melee damage dealer. Bring cap-appropriate gear; ask the healer to keep enough MP and a response ready for the final phase, rather than planning around shadows alone.',
  opening = "Buff before engaging, let the tank establish hate, and focus the only target, Fe'e. Keep the healer away from the melee cluster. Have everyone ready to finish decisively before pushing below 33% rather than starting the last phase while the tank is low or the healer is recovering MP.",
  threats = "Phoenix source: Fe'e loses tentacles as HP falls. Below 33%, after the last tentacle phase transition, it switches to Ink Jet as the special auto-attack and can select Maelstrom as a TP move. Maelstrom deals water damage, wipes shadows and can inflict STR Down. At 12 yalms or more from its target, Hard Membrane and Regeneration enter the TP move choices; that is not a safe-distance threshold.",
  recovery = 'If the tank loses shadows or takes a late spike, stabilize its HP and reposition before committing more damage. Do not turn a short disengage into a prolonged ranged stall and give the boss more chances to use its defensive moves. Record Loss only if failed, Unknown if uncertain.',
  loot = 'Kraken Club: 1 in 10,000 (0.01%) per victory crate in the checked Phoenix live-branch and pinned tables. This is the script rate, not a live drop sample, and not per party member or attempt. Confirm the actual chest and recipients; a Club listing is not acquisition or proof of victory.',
 },
 {
  name = 'Undying Promise', cap = 40, seals = 40, orb = 'Star Orb',
  zone = "Qu'Bia Arena", entry = 'Burning Circle',
  source = 'QuBia_Arena/undying_promise', mobs = {'QuBia_Arena/Ghul-I-Beaban_DRK', 'QuBia_Arena/Ghul-I-Beaban_BLM'},
  roles = 'Suggested trio: PLD/WAR, WHM and one strong damage dealer with an interrupt if available. Bring healing and MP recovery for multiple rounds, not one burst. Assign who picks up the next spawn and who can wake the healer.',
  opening = 'Keep Ghul-I-Beaban in a predictable spot and the healer away from melee. Defeat three Dark Knight forms, then two Black Mage forms. Stay ready between kills: the add-on guide does not count revivals or know whether the battlefield has ended.',
  threats = 'Pinned Phoenix scripts: both forms are immune to light and dark sleep. Each revival starts with less HP but higher base damage. Dark Knight chooses Absorb spells; Black Mage can use Sleepga, Thundaga, Stonega II, Drain, Aspir and Ice Spikes, and has high Silence resistance. The revived mob can immediately put a living party member on its hate list.',
  recovery = 'Grab each revival quickly and keep support apart for the Black Mage rounds. Save interrupts and MP for those rounds. If Sleepga catches someone, wake the healer or holder first; do not assume Silence will land. Wait for the real victory after the fifth defeat.',
  loot = 'The pinned table includes possible Utsusemi: Ni, Refresh and Phalanx scrolls. Verify the actual crate and recipient assignments; neither an intermediate defeat nor a possible reward is a win.',
 },
 {
  name = 'Hostile Herbivores', cap = 50, players = 6, minutes = 30, seals = 50, orb = 'Comet Orb',
  zone = 'Horlais Peak', entry = 'Burning Circle',
  source = 'Horlais_Peak/hostile_herbivores', mobs = {'Horlais_Peak/Fighting_Sheep'},
  extra_sources = {'sql/mob_skill_lists.sql', 'sql/mob_skills.sql', 'scripts/actions/mobskills/sheep_charge_melee.lua'},
  roles = 'Suggested six: main tank, durable backup holder, WHM, support and two damage dealers. Assign a single target caller. Bring healing and recovery for sustained pressure; do not plan to park the spare sheep with Sleep or Lullaby.',
  opening = 'Buff before engaging and set up with stable terrain behind the holder if available. Keep the healer out of the pack but within healing range. Assign the spare sheep to the backup holder and burn one marked target at a time. Keep the group out of the path of a displaced tank.',
  threats = 'Pinned Phoenix scripts: the Fighting Sheep are immune to light and dark sleep and have high Bind resistance, not blanket Bind immunity. Their melee attack is replaced by single-target Sheep Charge with knockback. Plan for displacement rather than assuming the tank stays planted.',
  recovery = 'If knockback breaks your formation, stop chasing in different directions: re-anchor the holder and bring the current damage target back into a predictable area. Pick up loose sheep before the healer gets swarmed. Keep the party on one target when it is safe to resume.',
  loot = 'The pinned crate table includes race belts or stones and job rings such as Shinobi Ring. Confirm the actual crate and distribution. Finishing one sheep is not the battlefield result.',
 },
 {
  name = 'Crustacean Conundrum', cap = 20, seals = 20, orb = 'Cloudy Orb',
  zone = 'Waughroon Shrine', entry = 'Burning Circle',
  source = 'Waughroon_Shrine/crustacean_conundrum', mobs = {'Waughroon_Shrine/Heavy_Metal_Crab', 'Waughroon_Shrine/Metal_Crab'},
  extra_sources = {'src/map/utils/battleutils.cpp'},
  roles = 'Suggested trio: a durable holder, a second attacker who can pick up a loose crab, and a healer. Bring accurate, fast attacks and support that can sustain the fight. Do not build around one big nuke, a damage-over-time spell, or a promised multi-hit bypass.',
  opening = 'Buff before the pull and agree who takes loose crabs. Keep the healer spaced away from the pack. Focus one Metal Crab at a time while the holder controls the Heavy Metal Crab, then finish the Heavy. This is a suggested order to trim incoming pressure, not a scripted weakness.',
  threats = 'Phoenix source: both crab types set received-damage cap and variance to 1, so affected damage resolves to 0 or 1. Their scripts clear the damage-over-time modifier; a status landing is not proof it is ticking. Both can drain HP on hits and choose Bubble Shower or Big Scissors; the Heavy can also choose Waterga, Bio or Blind.',
  recovery = 'If the tank starts losing ground to HP drain or too many crabs, stabilize and regain one-target focus. Restore accuracy if Blind lands and keep the healer out of splash range. Do not spend recovery MP repeating damage-over-time or expecting a large damage spike to catch up.',
  loot = 'The pinned table includes Mannequin Body and possible Mannequin Hands. Verify the actual chest and final recipients. Finishing a single crab or seeing a possible reward does not establish victory.',
 },
 {
  name = 'Tails of Woe', cap = 40, players = 6, minutes = 30, seals = 40, orb = 'Star Orb',
  zone = 'Horlais Peak', entry = 'Burning Circle',
  source = 'Horlais_Peak/tails_of_woe', mobs = {'Horlais_Peak/Helltail_Harry', 'Horlais_Peak/Cottontail'},
  roles = 'Suggested six: a Harry holder, a separate add controller, WHM and three damage dealers. Bring a backup holder. Do not ask the same player to hold Harry and handle the whole pack.',
  opening = 'Buff and call assignments before the pull. Harry and the Cottontails come as one linked pack. Keep Harry off the healer and focus one loose Cottontail at a time. One suggested order is to remove the adds first, then finish Harry.',
  threats = 'Pinned Phoenix scripts: the group has eight linked slots and the clear requires all eight defeats. Harry is immune to dark sleep and resists light sleep and Silence. He can cast Blizzard II, Slowga or Hastega. Cottontails are flagged charmable, not guaranteed Charm targets.',
  recovery = 'If control breaks, call a new target, take loose adds off the healer and return to one-target focus. Do not count on a second Charm or sleep attempt to save a bad pull. Finish the full pack, then open the Armoury Crate and verify victory.',
  loot = "Druid's Rope is a possible pinned-table reward. An open crate or a listed treasure item does not establish who received it. Wait for the actual allocation before closing the run.",
 },
 {
  name = 'Wild Wild Whiskers', cap = 60, seals = 60, orb = 'Moon Orb',
  zone = "Balga's Dais", entry = 'Burning Circle',
  source = 'Balgas_Dais/wild_wild_whiskers', mobs = {'Balgas_Dais/Macan_Gadangan'},
  extra_sources = {'scripts/actions/mobskills/charged_whisker.lua', 'scripts/actions/mobskills/petrifactive_breath.lua'},
  roles = 'Suggested trio: a tank, healer and damage dealer. Give one player the job of calling whisker warnings. Start with spacing and healing rather than trying to silence-lock the boss.',
  opening = 'Buff first and spread support away from melee. Focus Macan Gadangan, the only required enemy. The whisker message precedes the start of a scheduled cast by about three seconds. Use that window to prepare for damage; save deliberate interrupts for emergencies.',
  threats = 'Pinned Phoenix scripts: Macan is immune to both sleep types. Spell interruptions can worsen later magic and provoke Frenzied Rage before phase 5. Landing Silence switches Macan to the Burst-only spell phase after it wears off and increases resistance to subsequent Silence and interrupts. Interrupting phase 5 can provoke Charged Whisker if its target is within 10 yalms, not a universal safe-distance rule. Charged Whisker can wipe shadows; Petrifactive Breath enters the normal move choices in phase 4 or later.',
  recovery = 'If a cast is interrupted or Silence lands, call the change and stabilize before pushing damage. Have healing ready for stronger casts and keep support spread. Defeat Macan, open the Armoury Crate, then verify the actual victory.',
  loot = 'High-quality coeurl hides and Adaman Ore appear in the pinned crate table. Check the actual pool and final recipients; table entries are not awards and loot does not independently prove the run result.',
 },
 {
  name = 'Wings of Fury', cap = 20, seals = 20, orb = 'Cloudy Orb',
  zone = 'Ghelsba Outpost', entry = 'Hut Door (G-10, near F-10, on the large Orc hut)',
  source = 'Ghelsba_Outpost/wings_of_fury', mobs = {'Ghelsba_Outpost/Colo-colo', 'Ghelsba_Outpost/Furies'},
  roles = 'Suggested trio: a durable holder, a second attacker or BST to handle a spare Furies, and WHM or other dependable healing. Bring Antidotes as backup. Set a fallback holder before using Charm.',
  opening = 'Buff before walking into sound detection. Put the main holder on Colo-colo and focus one Furies at a time, then finish Colo-colo. If the BST tries Charm, have the backup ready to grab the target if Charm fails or wears off.',
  threats = 'Pinned Phoenix scripts: Colo-colo can cast Drain or Poisonga. Furies can cast Drain and are flagged charmable, which does not guarantee a successful Charm. The battlefield requires Colo-colo and the Furies, not just the named bat.',
  recovery = 'If a loose bat heads for the healer, pick it up and switch the group to that target rather than splitting damage. Keep the healer away from the melee cluster and remove Poison promptly when healing is under pressure. Clear the remaining bats and verify victory.',
  loot = 'Astral Ring is a possible reward in the pinned crate table, not a promise. Open the actual crate and check the final recipients before closing the run.',
 },
 {
  name = 'Operation Desert Swarm', cap = 0, players = 6, minutes = 30, seals = 30, seal_type = 'Kindred seals', orb = 'Lachesis Orb',
  zone = 'Waughroon Shrine', entry = 'Burning Circle',
  source = 'Waughroon_Shrine/operation_desert_swarm', mobs = {'Waughroon_Shrine/Platoon_Scorpion'},
  extra_sources = {'scripts/globals/battlefield.lua', 'scripts/actions/mobskills/earth_pounder.lua', 'scripts/actions/mobskills/wild_rage.lua'},
  roles = 'Suggested six for this uncapped KSNM: main holder, backup holder, WHM, support with crowd control, and two damage dealers. Assign a single target caller and leave room to spread. Bring healing and earth resistance support such as Barstonra.',
  opening = 'Buff before engaging. Put the main holder on one marked scorpion while support and the backup cover the others. Pull the kill target away from the pack when practical. Kill one at a time and keep healers out of overlapping area attacks; budget defense for the last few, not only the initial rush.',
  threats = 'Pinned Phoenix scripts: other living scorpions can copy a TP move if they have enough TP and are not busy. Wild Rage deals area physical damage. Earth Pounder deals area earth damage and wipes shadows. Both gain damage scaling as more scorpions die. Wild Rage temporarily stops its own auto-attacks; Earth Pounder briefly locks its movement.',
  recovery = 'If several moves overlap, spread out, stabilize the holder and reclaim loose scorpions before adding damage. Use the movement pause to reposition, not as proof that the scorpion is harmless. Save healing and defensive tools for the harder final moves. Confirm victory only after the whole pack is defeated and the crate is opened.',
  loot = 'Examples in the pinned table include Venomous Claw and Damascus Ingot. The ledger records the seal count and orb name, not a separate seal type. Confirm actual loot and final allocation separately from the run result.',
 },
 {
  name = 'Let Sleeping Dogs Die', cap = 30, players = 6, minutes = 30, seals = 30, orb = 'Sky Orb',
  zone = "Qu'Bia Arena", entry = 'Burning Circle',
  source = 'QuBia_Arena/let_sleeping_dogs_die', mobs = {'QuBia_Arena/Capelthwaite', 'QuBia_Arena/Freybug', 'QuBia_Arena/Rongeur_Dos', 'QuBia_Arena/Guytrash'},
  roles = 'Suggested six: two sturdy holders who can share the dogs, WHM, and three damage dealers. Pick a caller to track low-HP targets and announce the coordinated finish. Do not count on Sleep or Lullaby to hold spares.',
  opening = 'Assign the dogs to holders and bring all four down to low HP without killing any early. Call health and stop damage on a low target if another dog is still healthy. Once everyone is ready, finish the pack together; there is no required kill order.',
  threats = 'Pinned Phoenix scripts: all four dogs are immune to light and dark sleep. A defeated dog is queued to respawn after 30 seconds, and the clear checks that all four are down together. Killing the first dog while the others are healthy starts a window the party may not be able to meet.',
  recovery = 'If a dog comes back, have the assigned holder pick it up and rebalance the pack before attempting another coordinated finish. Do not keep trading isolated kills for respawns. After all four are down, open the Armoury Crate and confirm victory.',
  loot = 'The pinned table includes Wolf Hide and possible shields or mantles. Check actual treasure and recipients; neither an individual defeat nor a loot table entry establishes a win.',
 },
 {
  name = 'Factory Rejects', cap = 40, players = 6, minutes = 30, seals = 40, orb = 'Star Orb',
  zone = "Qu'Bia Arena", entry = 'Burning Circle',
  source = 'QuBia_Arena/factory_rejects', mobs = {'QuBia_Arena/Doll_Factory', 'QuBia_Arena/Generic_Doll'},
  roles = 'Suggested six: main tank, backup holder, WHM, support and two damage dealers. Assign the tank to pick up each new doll immediately and a backup to reclaim it if the main holder loses hate.',
  opening = 'Engage the Doll Factory to begin production, then take damage off the factory and fight one spawned Generic Doll at a time. Let the factory survive to spawn all five. Do not use area attacks near the factory if they could destroy it early.',
  threats = 'Pinned Phoenix scripts: the factory ends the battle if it despawns before producing five dolls. It drops its own HP to zero after producing the fifth; victory still requires all five dolls defeated. Dolls are immune to light and dark sleep and can use Thundaga, Stun, Paralyga or Shock Spikes. The fourth can use Kartstrahl, which resets enmity on its target in the pinned code.',
  recovery = 'Keep support spaced and pick up the next doll before it reaches the healer. Reclaim hate after Kartstrahl and clear paralysis when it blocks healing or pickup. If the factory disappears early, do not count it as a clear. After the fifth doll, open the Armoury Crate and verify victory.',
  loot = 'The pinned table includes possible Utsusemi: Ni, Refresh, Erase and Phalanx scrolls. Verify actual crate contents and final recipients; possible loot is not acquisition or proof of victory.',
 },
 {
  name = 'Treasure and Tribulations', cap = 50, players = 6, minutes = 30, seals = 50, orb = 'Comet Orb',
  zone = "Balga's Dais", entry = 'Burning Circle',
  source = 'Balgas_Dais/treasure_and_tribulations', mobs = {'Balgas_Dais/Small_Box', 'Balgas_Dais/Medium_Box', 'Balgas_Dais/Large_Box'},
  extra_sources = {'scripts/mixins/families/mimic.lua', 'scripts/actions/mobskills/death_trap.lua', 'data/zones/balgas_dais/mobs.yaml', 'sql/mob_skill_lists.sql'},
  roles = 'Suggested group: a designated box opener and tank, a healer and damage dealers ready for a mimic. The player limit is six, not a minimum. Buff and agree on the pick before anybody engages.',
  opening = 'Have one person engage exactly one of the Small, Medium or Large Boxes. This removes the other two. If your box collapses, find and open the real Armoury Crate. If it turns into a mimic, stay and defeat it, then find and open the real Armoury Crate.',
  threats = 'Pinned Phoenix scripts: no box size is guaranteed safe. The mimic can pull its target into melee range, has built-in TP gain and is immune to both light and dark sleep. Death Trap can stun and poison and resets enmity on affected targets. Choosing a mimic does not prevent a clear. Leaving or looking for a second box wastes the opportunity.',
  recovery = 'If the opener is pulled in before the group is set, have the tank take over rather than trying to sleep the mimic. Keep support spaced, clear Poison and have the backup regain control after Death Trap. The reward crate can appear where a different box had been. Look there after the mimic dies before deciding there is no reward.',
  loot = 'The pinned crate includes possible Astral Ring and job rings. The first box is not the loot crate. Verify victory in game, then wait for actual allocation before ending the manual run.',
 },
 {
  name = 'Eye of the Tiger', cap = 50, seals = 50, orb = 'Comet Orb',
  zone = 'Horlais Peak', entry = 'Burning Circle',
  source = 'Horlais_Peak/eye_of_the_tiger', mobs = {'Horlais_Peak/Gerjis'},
  extra_sources = {'scripts/actions/mobskills/gerjis_grip.lua', 'scripts/actions/mobskills/crossthrash.lua', 'scripts/actions/mobskills/roar.lua', 'scripts/actions/mobskills/razor_fang.lua', 'sql/mob_skills.sql'},
  roles = 'Suggested trio: a sturdy tank, a healer with Paralyna, and a damage dealer who can help stabilize if the tank is disabled. Plan for frequent TP moves even if you slow your attacks.',
  opening = 'Buff, let the tank establish hate and face Gerjis away from the group. Melee can work from the side or rear; keep the healer apart from the tank. Focus Gerjis, the only required enemy.',
  threats = 'Pinned Phoenix scripts: Gerjis has built-in TP gain and high resistance to both sleep types, Slow, Paralyze and Blind; that is not stated immunity. Its move list has no HP phase gate: Gerjis Grip is a conal gaze Stun, Roar is area Paralysis that ignores shadows, Crossthrash hits in a fan and can dispel, and Razor Fang hits one target.',
  recovery = 'Do not stack in front or treat shadows as protection against Roar. Turn away from the gaze if possible. Clear Paralysis and restore key buffs. If the tank is stunned or low, have the backup control pressure until healing catches up. After Gerjis dies, open the Armoury Crate and verify the clear.',
  loot = 'Examples from the pinned table include Black Tiger Fangs and a possible Nue Fang. Verify actual crate contents and final recipients; possible loot is not acquisition or proof of victory.',
 },
}
function M.draw(i,supported,start)
 if not i.CollapsingHeader('Fight plans##bcnm_guides') then return end
 i.TextWrapped('Opening a guide never starts a run, records an orb, or marks a win. Script-confirmed means pinned public source, not proof of the current live server deployment.')
 for _,g in ipairs(M.guides) do
  if i.CollapsingHeader(g.name..'##bcnm_guide') then
   local cap = g.cap == 0 and 'Uncapped' or string.format('Lv %d cap',g.cap)
   i.TextWrapped(string.format('Entry: %s | up to %d players | %d minutes | %s (%d %s at Shami, Port Jeuno) | %s, %s.',cap,g.players or 3,g.minutes or 15,g.orb,g.seals,g.seal_type or 'Beastmen seals',g.zone,g.entry))
   i.TextWrapped('Party / preparation: '..g.roles)
   i.TextWrapped('Opening / kill order (suggested): '..g.opening)
   i.TextWrapped('Dangerous mechanics: '..g.threats)
   i.TextWrapped('Recovery (suggested): '..g.recovery)
   i.TextWrapped('Loot / confirmation: '..g.loot)
   i.TextWrapped('Manual clear criterion: personally confirm the battlefield victory and reward chest, then let all loot distribute before Finish: Win. Use Loss for a confirmed failed attempt, Unknown if uncertain. Entering the zone, seeing a mob, or receiving an item alone does not establish victory.')
   if supported and supported(g.name)then
    i.TextWrapped('Ledger: Starts automatically on recognized entry and records the result and verified crate drops. Use manual Start inside only if entry was missed.')
   else
    i.TextWrapped('Ledger: Result and orb use for this fight are manual. Start inside, before loot appears, then finish after items are awarded.')
   end
   i.TextWrapped('Manual fallback: use the button or /pq bcnm start '..g.name..'. Use /pq bcnm orb '..g.seals..' '..g.orb..' only for a completed purchase that is not already listed.')
   if start then start(g.name)end
   if i.CollapsingHeader('Pinned sources##bcnm_sources:'..g.name) then
    local repo='https://github.com/phoenixffxi/Phoenix/blob/'..M.commit..'/'
    local root=repo..'scripts/'
    i.TextWrapped(root..'battlefields/'..g.source..'.lua')
    for _,p in ipairs(g.mobs)do local zone,mob=p:match('([^/]+)/(.+)');i.TextWrapped(root..'zones/'..zone..'/mobs/'..mob..'.lua')end
    i.TextWrapped(root..'zones/Port_Jeuno/npcs/Shami.lua')
    for _,p in ipairs(g.extra_sources or {})do i.TextWrapped(repo..p)end
   end
  end
 end
end
return M
