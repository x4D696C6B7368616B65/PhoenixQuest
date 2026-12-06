-- All jobs in the 2008 target. This is reference data, not a live job roster.
local revision='ee129a9062320d9fc5069d0249e975fb943c5fae'
local root=''..revision..'/'
local function source(path)
    return {url=root..path,revision=revision,checked='2026-10-18',
        confidence='Pinned public Phoenix source; live deployment and era overrides unverified'}
end
local rows={
    {id=1,abbr='WAR',name='Warrior',base=true},
    {id=2,abbr='MNK',name='Monk',base=true},
    {id=3,abbr='WHM',name='White Mage',base=true},
    {id=4,abbr='BLM',name='Black Mage',base=true},
    {id=5,abbr='RDM',name='Red Mage',base=true},
    {id=6,abbr='THF',name='Thief',base=true},
    {id=7,abbr='PLD',name='Paladin',goal='paladin',keys={'80:10','80:19','80:29'}},
    {id=8,abbr='DRK',name='Dark Knight',goal='dark_knight',keys={'88:28'},zone=234,area='Bastok Mines',npc='Gumbah',path='scripts/quests/bastok/Blade_of_Darkness.lua',note='Follow Blade of Darkness through the Chaosbringer requirement and final Zeid conversation. Blade of Death is a follow-up reward quest, not a second job-unlock requirement.'},
    {id=9,abbr='BST',name='Beastmaster',goal='beastmaster',keys={'104:5','104:19'}},
    {id=10,abbr='BRD',name='Bard',goal='bard',keys={'104:11','104:12','104:20'},zone=245,area='Lower Jeuno',npc='Bki Tbujhja / Mertaire',path='scripts/quests/jeuno/Path_of_the_Bard.lua',note='Follow The Old Monument, A Minstrel in Despair and Path of the Bard in order. Open their detailed walkthroughs for the parchment, monuments and return conversations.'},
    {id=11,abbr='RNG',name='Ranger',goal='ranger',keys={'96:31'},zone=241,area='Windurst Woods',npc='Perih Vashai',path='scripts/quests/windurst/The_Fanged_One.lua',note='Follow the Old Sabertooth event and return the key item. The existing walkthrough flags the unresolved credit-range detail.'},
    {id=12,abbr='SAM',name='Samurai',goal='samurai',keys={'120:129'},zone=252,area='Norg',npc='Jaucribaix',path='scripts/quests/outlands/Forge_Your_Destiny.lua',note='Use the existing material, NM, forging-wait and return checkpoints. Confirm the live wait with Jaucribaix.'},
    {id=13,abbr='NIN',name='Ninja',goal='ninja',keys={'88:60'},zone=236,area='Port Bastok',npc='Kaede',path='scripts/quests/bastok/Ayame_and_Kaede.lua',note='Follow the Port Bastok conversations, Korroloka battle and Norg hand-in before returning to Ensetsu.'},
    {id=14,abbr='DRG',name='Dragoon',goal='dragoon',keys={'80:93'},zone=232,area="Port San d'Oria",npc='Arminibit (Cargo Room A)',path='scripts/zones/Port_San_dOria/npcs/Arminibit.lua',note='Begin the Holy Crest lead with Arminibit at level 30. The complete excavation, egg, remedy and battlefield route still needs a detailed Phoenix walkthrough review.',review='DRG: starter verified from the pinned NPC script; the full action checklist is not mapped yet.'},
    {id=15,abbr='SMN',name='Summoner',goal='summoner',keys={'96:75'},zone=239,area='Windurst Walls',npc="House of the Hero door",path='scripts/quests/windurst/SMN_I_Can_Hear_a_Rainbow.lua',note="Carry Carbuncle's Ruby in main Inventory and examine the House of the Hero door. Collect the seven light events by entering eligible outdoor zones in clear, fire, water, earth, wind, ice and thunder weather. Then trade the ruby to the quest ??? in La Theine Plateau. Day element alone does not replace weather.",review='SMN: light-by-light detection, exact route grids and Phoenix weather availability remain unverified.'},
    {id=16,abbr='BLU',name='Blue Mage',goal='blue_mage',keys={'128:5'},zone=50,area='Aht Urhgan Whitegate',npc='Waoud',path='scripts/quests/ahtUrhgan/An_Empty_Vessel.lua',note='Follow the existing question, requested-item, day/zone and Aydeewa checkpoints. The requested offering is a branch, not three required items.'},
    {id=17,abbr='COR',name='Corsair',goal='corsair',keys={'128:6'},zone=50,area='Aht Urhgan Whitegate',npc='Ratihb',path='scripts/quests/ahtUrhgan/Luck_of_the_Draw.lua',note='Follow Ratihb, Mafwahb, the Arrapago second ship and the Talacca Cove checkpoints. Shared travel with PUP is optional.'},
    {id=18,abbr='PUP',name='Puppetmaster',goal='puppetmaster',keys={'128:7'},zone=235,area='Bastok Markets',npc='Shamarhaan',path='scripts/quests/ahtUrhgan/No_Strings_Attached.lua',note='Start with Shamarhaan in Bastok Markets, then follow the Whitegate workshop, Arrapago first ship, repair and return checkpoints.'},
    {id=19,abbr='DNC',name='Dancer',goal='dancer',keys={'104:95'},zone=244,area='Upper Jeuno',npc='Laila',path='scripts/quests/jeuno/Lakeside_Minuet.lua',note="Speak to Laila and Rhea Myuliah, then Valderotaux in Southern San d'Oria. Return to Rhea before examining Glowing Pebbles in Jugner Forest [S]. Bring the Stardust Pebble back to Laila.",review='DNC: the public acceptance check requires Wings of the Goddess enabled. Confirm Phoenix access; inclusion in the era list does not assert live availability.'},
    {id=20,abbr='SCH',name='Scholar',goal='scholar',keys={'136:6'},zone=175,area='The Eldieme Necropolis [S]',npc='Erlene',path='scripts/quests/crystalWar/A_Little_Knowledge.lua',note='Accept from Erlene and trade 12 sheets of Vellum. Speak to her with Manafont, Chainspell, Astral Flow or Azure Lore active. Tucker in Crawlers\' Nest [S] offers an optional Rolanberry-to-Vellum route after speaking to him; buying Vellum is an alternative.',review='SCH: past-area access and live acceptance must be confirmed. Detailed route, optional Vellum exchanges and ability checks are not detected.'},
}
for _,r in ipairs(rows) do
    r.final_key=r.keys and r.keys[#r.keys] or nil
    if r.path then r.source=source(r.path) end
end
return {rows=rows,source=source,base_source=''}
