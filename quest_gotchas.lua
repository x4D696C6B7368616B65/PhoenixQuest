-- Short instructions surfaced beside the current objective, not just in the
-- full guide. Existing checkpoint IDs/order remain stable for saved progress.
-- Source review and blank-menu references: QUEST_CONVERSATIONS.md.
return function(guides)
    local function patch(key,id,fields)
        local guide=assert(guides[key],key)
        for _,step in ipairs(guide.steps) do if step.id==id then
            for k,v in pairs(fields) do step[k]=v end
            return
        end end
        error('Missing gotcha checkpoint '..key..' / '..id)
    end
    local function hint(key,id,text) patch(key,id,{hint=text}) end
    hint('112:1','accept','Windurst fame 3; eight Vana\'diel dates after Rycharde the Chef.')
    hint('112:1','ingredients','1 Dhalmel Meat + 1 Beehive Chip, both in INV.')
    hint('112:1','trade-items','Trade both together; within three Vana\'diel days for full gil.')
    patch('104:17','route',{title='Ghebi Damomohe: blank 3rd option, or trade an invite',where="Ghebi Damomohe, I-7, Neptune's Spire counter",
        hint='Invite: one free Inventory slot. Application only: Jeuno fame 3.',
        text="Invite route: free one Inventory slot, then trade one Tenshodo Invite to Ghebi. This skips the fame check and Bastok trip in the reviewed source. On success, you get a fresh Invite to pass to the next player. If a full bag prevents membership, free a slot and retry. Application route: with Jeuno fame 3, talk to Ghebi at Neptune's Spire and select the blank third menu entry. Neither route appears active in the journal before completion."})
    patch('104:17','application',{title='Get the application from Jabbar or Silver Owl',where='Jabbar / Silver Owl, Warehouse #2, opposite the Airship Agency',hint='Application route only. Speak to the NPC; receive the key item.'})
    patch('104:17','membership',{where="Ghebi Damomohe, I-7, Neptune's Spire counter",hint='With the application: talk, not trade. Leave one inventory slot.'})
    patch('104:91','tenshodo',{where="Ghebi Damomohe, I-7, Neptune's Spire counter",hint='Membership: blank 3rd menu option, or trade a Tenshodo Invite.'})
    patch('104:91','accept',{title='Faursel: hidden menu option, then speak again',where="Faursel, J-8, inside the Tenshodo / Neptune's Spire",
        hint='Select the blank 3rd option. Finish the introduction, then talk again.',
        text="Choose the blank third entry in Faursel's menu and hear his explanation. Talk to him again; the hidden entry/first conversation choice leads back to the permit discussion. Review an item route and finish with the option to think about it to start the item request. Opening an item list alone does not accept the quest. Check the quest log before leaving. The separate payment route costs 500,000 gil and sends you through a different teleport/return sequence."})
    patch('104:91','items',{where="Faursel, J-8, inside the Tenshodo / Neptune's Spire",hint='Trade a complete eligible set together. Use ONE route.'})
    patch('104:91','wait',{where='Faursel, J-8; leave and re-enter Lower Jeuno',hint="Item route: Vana'diel midnight AND zoning, after the item hand-in."})
    patch('104:91','permit',{where="Faursel, J-8, inside the Tenshodo / Neptune's Spire",hint='Finish the conversation; confirm Boarding Permit in Key Items.'})
    hint('104:91','ferry','Board the Aht Urhgan ship at Mhaura; check the destination.')
    hint('104:92','report-hantileon','This second report to Brutus starts the reward wait.')
    hint('104:92','day-and-zone',"Next Vana'diel date AND leave/re-enter Upper Jeuno.")
    hint('104:92','reward','Free an inventory slot before speaking to Brutus.')
    hint('120:129','forger','Trade Oriental Steel from very close to ???; collect Bomb Steel.')
    hint('120:129','treant','Carry Sacred Sprig; trade a Hatchet. Stay for the follow-up trade.')
    hint('120:129','branch','After the kill, trade Sacred Sprig to the SAME ???.')
    hint('120:129','materials','Trade Bomb Steel + Sacred Branch TOGETHER.')
    hint('120:129','wait','The wait starts at the material hand-in; ask Jaucribaix if ready.')
    hint('128:5','requested-item','Only the item Waoud named. Siren\'s Tear needs Main/Sub unequipped.')
    hint('128:5','day-and-zone',"After accepting: leave/re-enter Whitegate + wait until the next game day. Then talk to Waoud again (J-10).")
    hint('128:5','show-item','Trade the requested item to SHOW it; keep it for Aydeewa.')
    hint('128:5','pool','Carry the same offering and walk into the pool center.')
    hint('128:5','accept-yasfel','Accept the offer. Refusing can reset this quest.')
    hint('128:6','irongates','The Lamian Fang Key is consumed. Gather your party before opening.')
    hint('128:6','ship',"COR: SECOND ship. PUP's target is under the first ship's stairs.")
    hint('128:6','hexagun','Collect this key item BEFORE examining the Rock Slab.')
    hint('128:6','unlock','Free one inventory slot for Corsair Die before the final scene.')
    hint('128:7','automaton','PUP: FIRST boat, under the stairs; before the locked gate.')
    hint('128:7','repair','Talk with Antique Automaton held. This delivery starts the wait.')
    hint('128:7','day-change',"After Vana'diel midnight, talk to Ghatsad AGAIN before Iruki-Waraki.")
    hint('128:7','reward','Free one inventory slot; choose your automaton name.')
    hint('88:60','leeches','Defeat all three; stay in the zone for the coral pickup.')
    hint('88:60','coral','Examine the SAME ??? again before zoning. The kill alone is not enough.')
    guides['88:60'].travel_requirements={{unlock='kazham',until_step='ryoma',finished_step='return',destination=252,arrived_zones={250,123,124,176,252},
        label='Norg travel',reason='The usual first trip to Norg needs Airship pass for Kazham. Open the Kazham guide for all three key farms or the 148,000-gil alternative. This is travel access, not a requirement to start the Ninja quest; use another route only if already available.'}}
    patch('88:60','report',{hint='Report the coral first; arrange Kazham access before the Norg trip.'})
    patch('88:60','ryoma',{where='Ryoma, H-8, Norg docks',
        hint='Port Jeuno > Kazham > Yuhtunga Jungle > Sea Serpent Grotto > Norg.',
        text='After reporting to Ensetsu, travel to Norg and speak to Ryoma at H-8 on the docks for Sealed Dagger. The usual first trip uses Airship pass for Kazham; the Rank 5/nation pass does not grant it. Open the linked Kazham guide for keys, mobs and farming grids. Bring Sneak or Silent Oils for the grotto, keep HP safe around undead, and follow the right-hand route to the Cracked Wall at H-6 and Norg. You still need to return to Ensetsu afterward to unlock Ninja.'})
    hint('120:136','silver-door','Examine until the silver clue appears; then trade the coin.')
    hint('120:136','open-silver-door','Trade one Silver Beastcoin; the coin is retained.')
    hint('120:136','collect-statue','Confirm Sea Serpent Statue in Key Items before leaving.')
    for key,gift in pairs({['80:58']='Marguerite',['88:50']='Amaryllis',['96:65']='Lilac',['104:43']='Yellow Rock'}) do
        hint(key,'trade','Trade exactly one '..gift..'. Other gifts may be consumed without unlocking exits.')
        hint(key,'verify','Enter this city\'s Mog House and check the exit destinations.')
    end
    patch('128:0','trade',{
        text='Place one Sheet of Parchment and one Jar of Black Ink in Inventory. Trade both together to Ahkk Jharcham and finish the conversation. Confirm Keeping Notes in completed quests; check the exit menu separately afterward.',
        complete_when='Keeping Notes is recorded in the completed quest journal after its required Parchment-and-Black-Ink hand-in.'})
    patch('128:0','exit',{complete_when='You have checked the Mog House exit menu and confirmed the Whitegate / Al Zahbi choices.'})
    guides['128:0'].source={url='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/ahtUrhgan/Keeping_Notes.lua',
        revision='21dff3a01128c1905fd794ae667429beeae30cb4',checked='2026-10-24',
        confidence='Pinned public source and offline host checks; live validation pending',
        note='Fresh completed-journal evidence confirms the required-pair quest completion, not current ownership, consumption or a performed exit-menu check. Unobserved acceptance is not backfilled.'}
    for i=1,2 do hint('104:4','feed-'..i,'An expected refusal counts as an attempt; the grass is retained.') end
    for i=3,6 do hint('104:4','feed-'..i,'Trade ONE Gausebit Wildgrass after the wait; Gysahl Greens do not count.') end
    -- Field targets need map positions too. Sources and map-number caveats are
    -- recorded in QUEST_LOCATIONS.md; no conversion from world coordinates.
    local function where(key,id,text) patch(key,id,{where=text}) end
    where('120:129','supplies','Aeka, I-8; Ranemaud, I-7; both below the long stairs')
    where('120:129','forger','??? inside the cave, D-8')
    where('120:129','treant','??? at the great tree, L-10; east path from K-10')
    where('120:129','branch','Same tree ???, L-10; east path from K-10')
    where('80:29','well','Disused Well, E-10; approach via the waterways')
    where('80:19','reach-pool','Pool ??? and nearby second ???, G-7; Map 2 on FFXIclopedia')
    where('80:19','dew','Pool ??? then the nearby second ???, G-7; Map 2 on FFXIclopedia')
    where('88:47','trade','??? at the standing water, J-7, first map')
    where('96:31','bones','Tiger Bones in the cave, L-10')
    where('96:31','observe','Old Sabertooth at the L-10 cave')
    where('96:31','fang','Tiger Bones in the same L-10 cave')
    where('104:11','runes','Song Runes, G-9, hidden beach; approach through G-10 shallows')
    where('104:11','trade','Same Song Runes, G-9, hidden beach')
    where('104:20','runes','Song Runes, B-7, Secret Beach; enter via C-6')
    where('104:5','nightflowers','Nightflowers, F-8, below the cliff; near the Kraken')
    where('128:2','excavate','Excavation Site, G-9; room beside the H-9 pool')
    where('128:5','accept-yasfel','Yasfel, H-9 pool cutscene; entered from Bhaflau I-7')
    where('88:60','leeches','??? at K-8 / L-8, Map 5; Western Altepa exit level')
    where('88:60','coral','Same ??? at K-8 / L-8, Map 5; collect before zoning')
    for i=1,6 do where('104:4','feed-'..i,'Chocobo beside Osker, G-7, Upper Jeuno stables') end
    where('104:92','day-and-zone','Leave/re-enter Upper Jeuno, then Brutus at G-7')
    guides['88:25'].fame_requirement={area='bastok',level=2}
    patch('88:25','accept',{
        title='Start Mean Machine',
        hint='Requires Bastok fame 2. Check Flaco, Port Bastok (E-6).',
        text='Talk to Unlucky Rat at Metalworks (G-7) after reaching Bastok fame 2. He mentions oiling the machine without naming the item. Confirm Mean Machine appears in your active Bastok quests before marking this step done. Ordinary dialogue, owning Slime Oil, or opening this guide does not confirm acceptance.',
        complete_when='Mean Machine appears in your active Bastok quest log.'})
    where('88:25','obtain','Return to Unlucky Rat with Slime Oil')
    where('80:61','obtain','Return to Novalmauge with Beastman Blood')
    -- The following object grids remain unresolved in the reviewed references.
    -- Keep their precise landmarks/world positions visible rather than inventing a square.
    for _,v in ipairs({{'80:6','document'}}) do
        for _,step in ipairs(guides[v[1]].steps) do if step.id==v[2] then step.where=step.where..' | map grid unverified' end end
    end

end
