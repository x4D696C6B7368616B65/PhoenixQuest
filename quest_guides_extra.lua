-- Independently written walkthroughs from reviewed Phoenix public quest scripts.
-- Stable checkpoint IDs are saved per character. No script variables are read.
local revision='ee129a9062320d9fc5069d0249e975fb943c5fae'
local base=''..revision..'/'
local guides={}
local function step(id,title,zone,zone_id,where,text,complete_when,warnings)
    return {id=id,title=title,zone=zone,zone_id=zone_id,where=where,text=text,complete_when=complete_when,warnings=warnings}
end
local function item(id,name,until_step)
    return {id=id,name=name,count=1,required_until=until_step}
end
local function link(key,name,relation,note)
    return {key=key,name=name,relation=relation,note=note}
end
local function guide(key,name,path,category,reward,steps,extra)
    local g={name=name,category=category,reward_summary=reward,steps=steps,requirements={},prerequisites={},warnings={},
        source={url=base..'scripts/quests/'..path,revision=revision,checked='2026-10-18',
            confidence='Public-code reference; 2008-era / live checks pending',
            note='Actions checked against the pinned public repository. Its name does not establish live Phoenix deployment or 2008-era correctness. Specific uncertainties are recorded in review notes; checkoffs are manual.'},
        target_era=2008,
        level_note='Minimum unlock is not a solo recommendation. Unknown levels remain unknown.'}
    for k,v in pairs(extra or {}) do g[k]=v end
    guides[key]=g
    return g
end

guide('104:92','Chocobo on the Loose!','jeuno/Chocobo_on_the_Loose.lua','Travel and chocobos','Chocobo Egg; reference fame rewards',{
    step('accept','Hear Brutus\'s request','Upper Jeuno',244,'Brutus, Chocobo Stables (G-7)',
        'Speak to Brutus and finish the runaway-chocobo cutscene. Follow the dialogue to let the bird leave, then confirm this quest is accepted.',
        'Chocobo on the Loose! is in your active quest log.'),
    step('tracks','Examine the Chocobo Tracks','La Theine Plateau',102,'Chocobo Tracks near the E-4/E-5 boundary',
        'Find and examine the tracks for the reunion cutscene. The source places the target at x -556, z 523; external maps label the boundary differently.',
        'You have watched the tracks cutscene; simply visiting La Theine is insufficient.'),
    step('report-tracks','Report back to Brutus','Upper Jeuno',244,'Brutus, Chocobo Stables (G-7)',
        'Speak to Brutus after the tracks scene. Finish the discussion involving Hantileon before travelling to San d\'Oria.',
        'Brutus has given the follow-up dialogue directing you toward Hantileon.'),
    step('hantileon','Speak to Hantileon','Southern San d\'Oria',230,'Hantileon, Chocobo Stables',
        'Speak to Hantileon and finish the quest conversation about the chocobos. Continue the dialogue until the scene ends.',
        'The Hantileon quest cutscene has finished.'),
    step('report-hantileon','Return to Brutus again','Upper Jeuno',244,'Brutus, Chocobo Stables (G-7)',
        'Return to Brutus and finish the next scene. This interaction starts the reward wait; the earlier La Theine report does not.',
        'Brutus has finished the post-Hantileon scene.'),
    step('day-and-zone','Wait for the next Vana\'diel day and zone','Upper Jeuno',244,'Leave Upper Jeuno and return',
        'After the previous scene, let the Vana\'diel date advance and leave/re-enter Upper Jeuno. Both conditions are required by the reviewed source. This is a day boundary, not a mandatory full real-world hour.',
        'A later Vana\'diel date has begun and you have zoned since that scene.'),
    step('reward','Collect the egg','Upper Jeuno',244,'Brutus, Chocobo Stables (G-7)',
        'Free one Inventory slot and speak to Brutus. If your bag was full and the quest is still active, make room and speak to him again. Confirm the completed quest log: owning an egg from elsewhere does not finish this quest.',
        'Brutus has awarded the egg and the quest log shows completion.')
},{minimum_level=20,prerequisites={'Public source requires main-job level 20 and ToAU enabled; confirm Brutus offers the quest.'},
    warnings={'This is the egg quest. Chocobo\'s Wounds is a separate chocobo-license quest.', 'The source still marks the exact egg variant as needing verification. No live wait countdown is inferred.'},
    related_quests={link('104:4',"Chocobo's Wounds",'Separate unlock','Not a prerequisite imposed by this guide.')},
    cross_checks={{url='',note='NPC/grid reference only; E-4/E-5 track descriptions differ. Conditions come from the pinned Phoenix script.'}}})

guide('112:1','Way of the Cook','otherAreas/RQ2_Way_of_the_Cook.lua','Mhaura deliveries','1,500 gil on time; 1,000 gil late; 20 Windurst fame',{
    step('accept','Accept Rycharde\'s order','Mhaura',249,'Rycharde, upstairs in Sailors\' Stay (I-8)',
        'After Rycharde the Chef, wait for eight Vana\'diel date changes and reach Windurst fame 3. Speak to Rycharde and accept his order. Bring the ingredients beforehand if possible: acceptance starts the three-day delivery deadline.',
        'Way of the Cook appears in your active quest log.'),
    step('ingredients','Prepare both ingredients','Mhaura',249,'Inventory before returning to Rycharde (I-8)',
        'Put 1 Dhalmel Meat and 1 Beehive Chip in Inventory. Dhalmels supply the meat; Killer Bees in Tahrongi Canyon supply chips. Both items are required for the same trade.',
        'One of each ingredient is ready in Inventory.'),
    step('trade-items','Deliver both items together','Mhaura',249,'Rycharde, upstairs in Sailors\' Stay (I-8)',
        'Trade exactly 1 Dhalmel Meat + 1 Beehive Chip to Rycharde together. Finish the conversation and check the completed quest log. Deliver before three Vana\'diel days elapse for 1,500 gil; a late trade still completes the quest for 1,000 gil.',
        'Rycharde accepted both items, paid the reward and the quest is completed.')
},{repeatable=false,requirements={item(4359,'Dhalmel Meat','trade-items'),item(912,'Beehive Chip','trade-items')},
    prerequisites={'Rycharde the Chef complete; Windurst fame 3; eight Vana\'diel date changes after the previous quest.'},
    warnings={'Deliver within three Vana\'diel days of accepting for full gil.'},
    related_quests={link('112:0','Rycharde the Chef','Prerequisite','Complete before the eight-day wait.'),link('112:2','Unending Chase','Next quest','Continues Rycharde\'s deliveries.')},
    source={url='https://wiki.phoenix-xi.com/Way_of_the_Cook',revision='21dff3a01128c1905fd794ae667429beeae30cb4',checked='2026-10-20',
        confidence='Phoenix public script and wiki checked; live client verification pending',
        note='Actions and timers checked against scripts/quests/otherAreas/RQ2_Way_of_the_Cook.lua. The script awards One Star Purveyor on either delivery outcome; wiki prose differs on the late title.'}})

guide('112:29',"It's Raining Mannequins!",'otherAreas/Its_Raining_Mannequins.lua','Housing','A mannequin matching your character race',{
    step('accept','Start the mannequin request','Mhaura',249,'Fyi Chalmwoh, Goldsmithing shop (G-8)',
        'Speak to Fyi Chalmwoh and accept the mannequin request before visiting the other specialists.',
        'The mannequin quest is active.'),
    step('catalogue','Obtain the mannequin catalogue','Selbina',248,'Ramona, Weaver\'s shop (H-9)',
        'Speak to Ramona after starting the quest. Check Key Items for Ye Olde Mannequin Catalogue.',
        'Ye Olde Mannequin Catalogue is in Key Items.'),
    step('diagrams','Obtain the joint diagrams','Northern San d\'Oria',231,'Cheupirudaux, Woodworking Guild (F-3)',
        'Speak to Cheupirudaux after receiving the catalogue. Check Key Items for Mannequin Joint Diagrams.',
        'Mannequin Joint Diagrams is in Key Items.'),
    step('collect-parts','Gather all five mannequin parts','Mhaura',249,'Prepare your Inventory before the trade',
        'Collect one each of Mannequin Head, Body, Hands, Legs and Feet. Move all five into Inventory. Acquiring the parts does not replace the catalogue and diagrams.',
        'All five distinct parts are in Inventory and both earlier dialogue steps are finished.'),
    step('trade-parts','Trade the complete set together','Mhaura',249,'Fyi Chalmwoh (G-8)',
        'Trade exactly one of each of the five parts in one trade. Finish her assembly dialogue.',
        'Fyi Chalmwoh has accepted the five-part trade.'),
    step('assembly-wait','Allow assembly time','Mhaura',249,'Fyi Chalmwoh (G-8)',
        'Assembly timing needs confirmation for Phoenix. The era reference says to return after midnight JST; the public-code delay conflicts with that. Plan around the era reset and check Fyi Chalmwoh again. Mark this step only when she is ready to hand over the mannequin.',
        'Fyi Chalmwoh confirms assembly is finished; reward collection is the next separate step.',
        {'Unresolved timing conflict: midnight JST is an era reference, not a verified Phoenix reset. Do not use the shortened public-code timer as the gameplay instruction.'}),
    step('reward','Collect your mannequin','Mhaura',249,'Fyi Chalmwoh (G-8)',
        'Make at least one Inventory slot available and speak to Fyi Chalmwoh. The source also rejects collection if you already own the same race mannequin. Confirm receipt and quest completion.',
        'The mannequin is received and the quest is completed.')
},{requirements={item(1601,'Mannequin Head','trade-parts'),item(1602,'Mannequin Body','trade-parts'),item(1603,'Mannequin Hands','trade-parts'),item(1604,'Mannequin Legs','trade-parts'),item(1605,'Mannequin Feet','trade-parts')},
    warnings={'Five distinct parts are required; a full item set alone does not mean the NPC will accept it.'}})

local exits={
    {'80:58','Growing Flowers','sandoria/Growing_Flowers.lua','Northern San d\'Oria',231,'Kuu Mohzolhi',958,'Marguerite','San d\'Oria'},
    {'88:50',"A Lady's Heart",'bastok/A_Ladys_Heart.lua','Port Bastok',236,'Valah Molkot',957,'Amaryllis','Bastok'},
    {'96:65','Flower Child','windurst/Flower_Child.lua','Windurst Walls',239,'Ojha Rhawash',956,'Lilac','Windurst'},
    {'104:43','Pretty Little Things','jeuno/Pretty_Little_Things.lua','Port Jeuno',246,'Zona Shodhun',771,'Yellow Rock','Jeuno'},
}
for _,r in ipairs(exits) do
    guide(r[1],r[2],r[3],'Mog House exits','Choose other '..r[9]..' districts when leaving the Mog House',{
        step('prepare','Bring the correct gift',r[4],r[5],r[6],
            'Put one '..r[8]..' in Inventory. Use the named gift; other accepted gifts can be consumed without finishing the unlock.',
            'You have one '..r[8]..' ready for this NPC.'),
        step('trade','Complete the required gift trade',r[4],r[5],r[6],
            'Trade exactly one '..r[8]..' to '..r[6]..' > finish the conversation > confirm '..r[2]..' in completed quests. Check the exit menu next.',
            r[2]..' is recorded in the completed quest journal after its required-gift route.'),
        step('verify','Check the Mog House exit choice',r[4],r[5],'Mog House in '..r[9],
            'Enter the Mog House in this city and check the exit destination options. Confirm this quest is completed in the journal.',
            'You have checked this city\'s Mog House exit menu and confirmed the new destination choices.')
    },{requirements={item(r[7],r[8],'trade')},warnings={'This guide only promises the city exit unlock. It does not establish Mog Safe 2 or a second-floor unlock on Phoenix.'},
        source={url='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/'..r[3],
            revision='21dff3a01128c1905fd794ae667429beeae30cb4',checked='2026-10-24',
            confidence='Pinned public source and offline host checks; live validation pending',
            note='Fresh completed-journal evidence confirms only the required-gift quest completion. Preparation and the separate exit-menu check remain personal checkpoints; current ownership, consumption or message viewing is not inferred.'}})
end

guide('80:10',"A Squire's Test",'sandoria/A_Squires_Test.lua','Paladin unlock','Spatha; first Paladin-chain quest',{
    step('accept','Accept Balasiel\'s first test','Southern San d\'Oria',230,'Balasiel',
        'Speak to Balasiel and agree to his test. Confirm the request for a Revival Tree Root.',
        'A Squire\'s Test is accepted.'),
    step('root','Obtain a Revival Tree Root','Southern San d\'Oria',230,'Return to Balasiel with the item',
        'Obtain one Revival Tree Root and move it into Inventory. The trade check requires the item; it does not require you to personally obtain a monster drop.',
        'One Revival Tree Root is ready in Inventory.'),
    step('trade','Deliver the root','Southern San d\'Oria',230,'Balasiel',
        'Trade exactly one Revival Tree Root and finish the reward dialogue. Confirm the completed quest before moving to the second test.',
        'The root is accepted and the first test is completed.')
},{requirements={item(940,'Revival Tree Root','trade')},related_quests={link('80:19',"A Squire's Test II",'Next quest','The next quest also checks main-job level 10.')}})

guide('80:19',"A Squire's Test II",'sandoria/A_Squires_Test_II.lua','Paladin unlock','Squire Certificate; second Paladin-chain quest',{
    step('accept','Accept the second test','Southern San d\'Oria',230,'Balasiel',
        'After completing the first test, speak to Balasiel on a main job of at least level 10. Accept the cave challenge.',
        'A Squire\'s Test II is active.'),
    step('reach-pool','Locate both cave targets','Ordelle\'s Caves',193,'Pool ??? and nearby stalactite ???',
        'Reach the pool target and locate the nearby second ??? before starting the timed interaction. Source coordinates: pool x -94, z 273; second target x -139, z 264. Arrange safe travel and movement between them.',
        'You can reach both targets safely.',{'Enemies on the route can be dangerous; level 10 is an acceptance requirement, not a safe solo level.'}),
    step('dew','Collect Stalactite Dew within the window','Ordelle\'s Caves',193,'Pool ??? followed by the second ???',
        'The Phoenix wiki advises removing your weapon, shield and gloves before this sequence; the public script does not explain that equipment condition. Examine the pool, then examine the nearby second ??? within the source\'s 30-second window. Check Key Items for Stalactite Dew. If it slips through your fingers, return to the pool and try again.',
        'Stalactite Dew is in Key Items.'),
    step('return','Return the dew to Balasiel','Southern San d\'Oria',230,'Balasiel',
        'Speak to Balasiel with Stalactite Dew. Confirm the Squire Certificate and completed quest.',
        'The second test is completed and you have the Squire Certificate.')
},{minimum_level=10,prerequisites={"Complete A Squire's Test."},
    related_quests={link('80:10',"A Squire's Test",'Required quest'),link('80:29',"A Knight's Test",'Next quest')}})

guide('80:29',"A Knight's Test",'sandoria/A_Knights_Test.lua','Paladin unlock','Paladin access and Kite Shield',{
    step('accept','Receive the Book of Tasks','Southern San d\'Oria',230,'Balasiel',
        'After the second test, meet the advanced-job level requirement and accept Balasiel\'s final test. Confirm Book of Tasks in Key Items.',
        'The quest is active and Book of Tasks is held.'),
    step('east-book','Receive the Book of the East','Southern San d\'Oria',230,'Cahaurme',
        'Speak to Cahaurme while the test is active. Check for Book of the East. You may obtain the two guards\' books in either order.',
        'Book of the East is in Key Items.'),
    step('west-book','Receive the Book of the West','Southern San d\'Oria',230,'Baunise',
        'Speak to Baunise and confirm Book of the West. Obtain both guards\' books before the well.',
        'Book of the West is in Key Items.'),
    step('well','Examine the Disused Well','Davoi',149,'Disused Well, source coordinates x -221, z -293',
        'Plan a protected route into Davoi. With both guards\' books, examine the Disused Well to receive Knight\'s Soul.',
        'Knight\'s Soul is in Key Items.',{'Davoi travel can expose you to dangerous enemies. A minimum unlock level is not a solo-safety guarantee.'}),
    step('return','Complete Balasiel\'s final test','Southern San d\'Oria',230,'Balasiel',
        'Return to Balasiel with Knight\'s Soul. Finish the reward scene, then confirm the Paladin unlock message and job-menu availability.',
        'The quest is complete and Paladin is available.')
},{prerequisites={"Complete A Squire's Test II.",'Meet the server\'s advanced-job level requirement; the public default is 30.'},
    related_quests={link('80:19',"A Squire's Test II",'Required quest')},
    cross_checks={{url=base..'settings/default/main.lua',note='Public default ADVANCED_JOB_LEVEL=30; live overrides are unknown.'}}})

guide('104:5','Save My Son','jeuno/Save_My_Son.lua','Beastmaster unlock','Beast Whistle and reference 2,100 gil; precedes Beastmaster unlock',{
    step('accept','Accept Dietmund\'s request','Lower Jeuno',245,'Door: Merchant\'s House, second floor (G-11)',
        'After Chocobo\'s Wounds is completed, meet the advanced-job level requirement and examine Dietmund\'s door. Accept his request and confirm Save My Son in the log.',
        'Save My Son is accepted.'),
    step('nightflowers','Visit the Nightflowers at night','Qufim Island',126,'Nightflowers, source coordinates x -264.775, z 28.767',
        'Reach the Nightflowers safely and examine them during the supported night window. The pinned public script permits times strictly after 21:30 or through 05:40 Vana\'diel time. If there is no quest scene, check acceptance and wait for a supported time.',
        'The Nightflowers quest cutscene has finished.',{'Other walkthroughs use different night windows. The quoted window is source-specific and is not a live timer. Qufim travel can be dangerous.'}),
    step('return','Report to Dietmund','Lower Jeuno',245,'Door: Merchant\'s House (G-11)',
        'Examine Dietmund\'s door again after the Nightflowers scene. Leave room for the reward and confirm completion.',
        'Save My Son is completed; the separate Brutus quest is next.')
},{prerequisites={"Complete Chocobo's Wounds.",'Meet the advanced-job level setting; public default 30, live override unknown.'},
    related_quests={link('104:4',"Chocobo's Wounds",'Required quest','License quest; walkthrough included.'),link('104:19','Path of the Beastmaster','Next quest')},
    cross_checks={{url=base..'settings/default/main.lua',note='Default level setting only.'}}})

guide('104:19','Path of the Beastmaster','jeuno/Path_of_the_Beastmaster.lua','Beastmaster unlock','Beastmaster access',{
    step('prerequisite','Finish Save My Son','Lower Jeuno',245,'Dietmund\'s door',
        'Confirm Save My Son has actually completed. Its Nightflowers scene by itself does not satisfy this prerequisite.',
        'Save My Son is completed in the journal.'),
    step('brutus','Speak to Brutus about Beastmaster','Upper Jeuno',244,'Brutus, Chocobo Stables (G-7)',
        'With Save My Son completed and the required main-job level, speak to Brutus. Finish the Beastmaster scene; another quest involving the same NPC may require separate dialogue.',
        'The Beastmaster unlock message appears.'),
    step('verify','Confirm Beastmaster access','Upper Jeuno',244,'Quest log and job selection',
        'Confirm Path of the Beastmaster is completed and Beastmaster is available when changing jobs.',
        'The quest and job unlock are confirmed.')
},{prerequisites={'Complete Save My Son.','Meet the advanced-job level setting; public default 30.'},
    related_quests={link('104:5','Save My Son','Required quest'),link('104:92','Chocobo on the Loose!','Same NPC, separate quest')},
    cross_checks={{url=base..'settings/default/main.lua',note='Default level setting only.'}}})

local support={
    {'112:24','Elder Memories','otherAreas/Elder_Memories.lua','Selbina',248,'Isacio','112:10','The Old Lady',
        {{538,'Magicked Skull'},{537,'Damselfly Worm'},{539,'Crab Apron'}}},
    {'112:10','The Old Lady','otherAreas/The_Old_Lady.lua','Mhaura',249,'Vera','112:24','Elder Memories',
        {{542,'Wild Rabbit Tail'},{541,'Dhalmel Saliva'},{540,'Bloody Robe'}}},
}
for _,r in ipairs(support) do
    local steps={step('accept','Choose and accept this support-job route',r[4],r[5],r[6],
        'Speak to '..r[6]..' and accept this route only if '..r[8]..' has not been accepted or completed. Both routes give the same unlock; you do not need both.',
        r[2]..' is active and this is the route you chose.')}
    local requirements={}
    for i,v in ipairs(r[9]) do
        local id='trade-'..i
        requirements[#requirements+1]=item(v[1],v[2],id)
        steps[#steps+1]=step(id,'Deliver '..v[2],r[4],r[5],r[6],
            'Follow '..r[6]..'\'s current request. The reviewed order calls for one '..v[2]..' at this point. Trade it individually and finish the dialogue before the next hand-in.',
            'The '..v[2]..' trade has been accepted.',{'The public-source order is shown. If the live NPC requests a different item, follow the NPC; do not infer a hand-in from an inventory change.'})
    end
    steps[#steps+1]=step('verify','Confirm Support Job access',r[4],r[5],'Quest log and job selection',
        'After the final hand-in, confirm the Support Job unlock message and completed quest entry. The other route does not need to be completed.',
        'Support Job access is unlocked.')
    guide(r[1],r[2],r[3],'Support Job unlock','Support Job access',steps,{requirements=requirements,
        prerequisites={'Main-job level must meet SUBJOB_QUEST_LEVEL; public default 18, live setting unverified.',r[8]..' must not be accepted or completed.'},
        related_quests={link(r[7],r[8],'Alternative route','Mutually exclusive; not a prerequisite or an additional required quest.')},
        warnings={'Later-era shortcuts in the upstream helper are outside this classic item-route guide.'},
        cross_checks={{url=base..'settings/default/main.lua',note='Public SUBJOB_QUEST_LEVEL=18 is a default, not a verified live minimum.'}}})
end

local scrolls={
    {'88:25','Mean Machine','bastok/Mean_Machine.lua','Metalworks',237,'Unlucky Rat',637,'Slime Oil','Warp','Bastok fame 2'},
    {'80:61','The Rumor','sandoria/The_Rumor.lua','Bostaunieux Oubliette',167,'Novalmauge',930,'Beastman Blood','Drain','San d\'Oria fame 3'},
}
for _,r in ipairs(scrolls) do
    local g=guide(r[1],r[2],r[3],'Spell scrolls',r[9]..' scroll; reference fame reward',{
        step('accept','Accept the scroll quest',r[4],r[5],r[6],
            'Speak to '..r[6]..' and accept the request. The public script checks '..r[10]..'; confirm actual eligibility with the NPC.',
            r[2]..' is active.'),
        step('obtain','Obtain '..r[8],r[4],r[5],'Prepare the requested trade',
            'Obtain one '..r[8]..' and put it in Inventory. The trade requirement does not insist on a personally farmed drop.',
            'One '..r[8]..' is ready in Inventory.'),
        step('trade','Trade for '..r[9],r[4],r[5],r[6],
            'Trade one '..r[8]..' to '..r[6]..'. Finish the dialogue and confirm the '..r[9]..' scroll and completed log entry.',
            'The scroll has been received and the quest is completed.')
    },{requirements={item(r[7],r[8],'trade')},prerequisites={r[10]..' in the public script; no fame estimate is inferred from prior trades.'}})
    if r[1]=='80:61' then
        g.minimum_level=5
        g.warnings={'Reach Novalmauge safely. Do not descend into dangerous prison areas just because the quest accepts a level-5 character.'}
    end
end

guide('96:4','Making the Grade','windurst/Making_the_Grade.lua','Spell scrolls','Aspir scroll; reference fame reward',{
    step('accept','Accept Fuepepe\'s request','Windurst Waters',238,'Fuepepe, School of Magic',
        'Complete Teacher\'s Pet, meet Windurst fame 3 and main-job level 10, and check that Let Sleeping Dogs Lie is not active. Speak to Fuepepe and accept the request.',
        'Making the Grade is active.'),
    step('answer-sheets','Obtain the Answer Sheets','Windurst Waters',238,'Prepare for Fuepepe',
        'Obtain one pile of Answer Sheets and put it in Inventory. The collection/drop route is not mapped in this guide.',
        'Answer Sheets are ready in Inventory.'),
    step('show-fuepepe','Present the sheets to Fuepepe','Windurst Waters',238,'Fuepepe',
        'Trade the Answer Sheets to Fuepepe first and finish the discussion. In the reviewed source this advances the quest without consuming the sheets; keep them for Koru-Moru.',
        'Fuepepe has examined the sheets and directed the next stage.'),
    step('koru-moru','Deliver the sheets to Koru-Moru','Windurst Walls',239,'Koru-Moru',
        'Trade the same Answer Sheets to Koru-Moru after Fuepepe\'s scene. This trade consumes them and gives the Tattered Test Sheet key item.',
        'Tattered Test Sheet is in Key Items.'),
    step('student','Speak to Chomoro-Kyotoro','Windurst Waters',238,'Chomoro-Kyotoro, School of Magic',
        'Speak to Chomoro-Kyotoro about the Tattered Test Sheet for the student scene. The reviewed script also permits final completion directly with Fuepepe after Koru-Moru; this is an optional story step.',
        'You have watched the student scene, or deliberately skipped this optional conversation.'),
    step('reward','Return to Fuepepe for Aspir','Windurst Waters',238,'Fuepepe',
        'Speak to Fuepepe after the Koru-Moru stage and finish the reward dialogue. Confirm Aspir and the completed quest.',
        'Aspir is received and the quest is completed.')
},{minimum_level=10,requirements={item(544,'Answer Sheets','koru-moru')},
    prerequisites={"Complete Teacher's Pet.",'Windurst fame 3 and main-job level 10.','Let Sleeping Dogs Lie must not be active.'},
    related_quests={link('96:28',"Teacher's Pet",'Required quest','Its repeat trades are separate from this one-time scroll quest.')},
    warnings={'Do not buy a second set just for Koru-Moru: Fuepepe\'s first stage retains the original Answer Sheets in the reviewed source.'}})

local bags={
    {'104:27','I',30,{{848,'Dhalmel Leather'},{652,'Steel Ingot'},{826,'Linen Cloth'},{788,'Peridot'}}},
    {'104:28','II',35,{{851,'Ram Leather'},{653,'Mythril Ingot'},{827,'Wool Cloth'},{798,'Turquoise'}}},
    {'104:29','III',40,{{855,'Black Tiger Leather'},{745,'Gold Ingot'},{828,'Velvet Cloth'},{797,'Painite'}}},
    {'104:30','IV',45,{{931,'Cermet Chunk'},{654,'Darksteel Ingot'},{829,'Silk Cloth'},{808,'Goshenite'}}},
}
for n,r in ipairs(bags) do
    local names,requirements={},{}
    for _,v in ipairs(r[4]) do names[#names+1]=v[2];requirements[#requirements+1]=item(v[1],v[2],'trade') end
    local previous=bags[n-1];local nextbag=bags[n+1];local links={}
    -- PhoenixXI player report, 2026-11-09: Part II requires Jeuno reputation 4.
    -- Part I uses the Phoenix Wiki listing and a report of refusal below rank 3.
    local fame_note=n==1 and 'Phoenix Wiki lists Jeuno reputation 3.' or n==2 and 'Jeuno reputation 4 on PhoenixXI (player-reported).' or ('Jeuno fame: conditional pre-SoA '..({3,4,5,5})[n]..' / base 1.')
    if previous then links[#links+1]=link(previous[1],'The Gobbiebag Part '..previous[2],'Required quest') end
    if nextbag then links[#links+1]=link(nextbag[1],'The Gobbiebag Part '..nextbag[2],'Next quest') end
    guide(r[1],'The Gobbiebag Part '..r[2],'jeuno/The_Gobbiebag_Part_'..r[2]..'.lua','Inventory expansion',
        'Inventory capacity '..r[3]..' -> '..(r[3]+5),{
        step('accept','Accept Gobbiebag '..r[2],'Lower Jeuno',245,'Bluffnix',
            'Speak to Bluffnix with '..r[3]..' Inventory capacity'..(previous and (' and Gobbiebag '..previous[2]..' completed') or '')..'. '..fame_note..' Confirm he offers this specific expansion before buying the materials.',
            'The Gobbiebag Part '..r[2]..' is active.'),
        step('materials','Collect this expansion\'s four materials','Lower Jeuno',245,'Prepare your Inventory',
            'Bring one each: '..table.concat(names,', ')..'. Put all four in Inventory; these are one complete trade set.',
            'All four named materials are ready in Inventory.'),
        step('trade','Trade the four-item set','Lower Jeuno',245,'Bluffnix',
            'Trade exactly one of all four requested materials together. Finish the expansion dialogue.',
            'Bluffnix has accepted the set and announced the Inventory increase.'),
        step('verify','Verify '..(r[3]+5)..' Inventory capacity','Lower Jeuno',245,'Inventory and quest log',
            'Confirm maximum Inventory capacity is '..(r[3]+5)..' and this quest is completed. A later expansion is a separate quest.',
            'The new capacity and completed entry are confirmed.')
    },{requirements=requirements,related_quests=links,
        prerequisites={'Required starting Inventory capacity: '..r[3]..'.',previous and ('Complete The Gobbiebag Part '..previous[2]..'.') or 'This is the first Gobbiebag expansion.',n<=2 and fame_note or nil},
        warnings={'This guide covers the classic four-material route. Later-era Goblin Stew alternatives in the public helper are not assumed available on Phoenix.',n==1 and 'A PhoenixXI player reported refusal below rank 3; acceptance at rank 3 has not been independently verified. Confirm the offer before buying.' or n==2 and 'Part II reputation requirement is player-reported on PhoenixXI; later expansions remain separately unverified. Confirm the offer before buying.' or 'Higher fame thresholds come from the conditional pre-SoA module; live activation is unverified. Check Phoenix fame directly and confirm the offer before buying.'},
        cross_checks={{url=base..'scripts/quests/jeuno/helpers.lua',note='Shared acceptance, exact trade, prerequisite and +5 capacity behavior.'},
            n==1 and {url='https://wiki.phoenix-xi.com/The_Gobbiebag_Part_I',note='Phoenix Wiki lists Jeuno reputation 3 for Part I.'} or nil}})
end

return guides
