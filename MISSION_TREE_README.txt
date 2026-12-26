PhoenixQuest 0.44.312 — visual mission trees
Open Missions > Visual mission tree, or /pq missiontree [sandy|bastok|windy|zilart|cop|toau] (alias /pq mt).
All 160 existing mission catalog entries, six story tabs. WotG has no supported journal catalog.
Green: journal complete (saved history labeled); blue: current; gold: milestones; coral: fight.
Optional rank-point assignments can be skipped without pretending they were completed.
Select a node and Open walkthrough to get its existing step guide. Find current focuses the journal mission.
Promyvion, headstone, Magicite, and Ark Angel branches use positive personal key-item observations;
CoP city paths and Three Paths use journal branch flags; other checkpoints use existing checked steps.
A checked local checkpoint is labeled separately. A route completion does not imply all alternatives,
nor does an unlocked reward imply possession. The chart never writes quest or mission progress.
Only the current branch's key items are sampled once per second while the popup is open, identity checked.
Fight labels distinguish mission-required encounters from general travel aggro; caps are era references,
not a guarantee that Phoenix's deployed configuration matches them. Content entry fees/levels/key items
and separate optional quests are not automatically fulfilled by story progress.
Source: existing verified mission guides + Phoenix server source 197a6cf3092fa21bb08c41b8a24c1358b875bed0:
  scripts/missions/cop/1_3_The_Mothercrystals.lua, helpers.lua, 7_1_Chains_and_Bonds.lua,
  7_5_The_Warriors_Path.lua, 8_1_Garden_of_Antiquity.lua, 8_4_Dawn.lua;
  data/enums/key_item.yaml; scripts/zones/Xarcabard/Zone.lua;
  scripts/globals/dynamis/entry_era.lua; scripts/zones/Port_Jeuno/npcs/Sagheera.lua;
  scripts/zones/Tavnazian_Safehold/npcs/{Eliot,Ferocious_Artisan,Senvaleget}.lua;
  scripts/zones/Nashmau/npcs/Kilusha.lua; scripts/globals/einherjar/settings.lua;
  scripts/missions/toau/46_Imperial_Coronation.lua; modules/phoenix/lua/quests/assault_limits.lua.
  https://wiki.phoenix-xi.com/Assault — Phoenix PSC-only Assaults, Lv50, promotions limited to Superior Private.
  https://wiki.phoenix-xi.com/Limbus
  https://wiki.phoenix-xi.com/Promathia_Mission_8-4
  https://wiki.phoenix-xi.com/Promathia_Mission_1-3
Tested offline through the addon command callback, graph renderer draw calls and 96 responsive layout
configurations. Physical Steam Deck / live Ashita still needs field testing. Full .311 contents retained.
