-- Pinned-source level-cap quest. Physical item objectives, not inferred kills.
return {
    ['104:128']={
        name='In Defiant Challenge',category='Jeuno',repeatable=false,minimum_level=50,
        reward_summary='Raise your level cap from 50 to 55',
        prerequisites={'Begin on a level 50 main job with your current level cap still 50.'},
        warnings={'Collect the three items in any order. They are Rare/Ex; keep one of each for Maat.','Bring help for the farming routes as needed: the reviewed enemies are level 51–55.'},
        source={
            url='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/jeuno/LB01_In_Defiant_Challenge.lua',
            revision='21dff3a01128c1905fd794ae667429beeae30cb4',checked='2026-10-26',
            confidence='Pinned quest, physical drops, Maat identity and module applicability reviewed; live deployment unverified.',
            note='Uses the physical-drop route, which does not depend on the OLDSCHOOL_G1 setting. Fragment collection is configuration-dependent and is not required here. The completed journal flag is set before item consumption and the level-cap update; those remain separate checks. Map grids are supplemental Phoenix Wiki references.',
            additional_urls={
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/rulude_gardens/npcs.yaml',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/crawlers_nest/mobs.yaml',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/garlaige_citadel/mobs.yaml',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/the_eldieme_necropolis/mobs.yaml',
                'https://wiki.phoenix-xi.com/In_Defiant_Challenge',
            },
        },
        steps={
            {id='accept',title='Accept Maat’s challenge',zone='Ru’Lude Gardens',zone_id=243,where='H-5, Maat; x10.877, y3.101, z119.468',
             text='Speak to Maat as a level 50 main job with a level cap of 50. Agree to his request and finish the conversation. Confirm In Defiant Challenge is accepted.',complete_when='In Defiant Challenge is accepted.'},
            {id='mold',title='Obtain Exoray Mold',zone='Crawlers’ Nest',zone_id=197,where='Exorays: Donut Map, or North Map I-7/G-9',
             text='Defeat Exorays until you obtain one Exoray Mold, or use one you already own. The objective is the physical item, not a particular kill.',complete_when='You have one Exoray Mold ready for Maat.'},
            {id='coal',title='Obtain Bomb Coal',zone='Garlaige Citadel',zone_id=200,where='Explosures: I-8, past the first Banishing Gate',
             text='Reach the Explosures beyond the first Banishing Gate and obtain one Bomb Coal, or use one you already own. A drop is not guaranteed from every kill.',complete_when='You have one Bomb Coal ready for Maat.'},
            {id='papyrus',title='Obtain Ancient Papyrus',zone='The Eldieme Necropolis',zone_id=195,where='Enter from Batallia Downs I-10; Liches on the first level',
             text='Search the first level for Liches and obtain one Ancient Papyrus, or use one you already own. Spawns on this route are sparse; continue until the item drops.',complete_when='You have one Ancient Papyrus ready for Maat.'},
            {id='trade',title='Hand all three items to Maat',zone='Ru’Lude Gardens',zone_id=243,where='H-5, Maat',
             text='Trade exactly one Exoray Mold, one Bomb Coal and one Ancient Papyrus together to Maat. Finish the scene and confirm the three items were taken. The scene opening alone does not complete the handoff.',complete_when='Maat has consumed all three quest items after the scene.'},
            {id='cap',title='Confirm your new level cap',zone='Ru’Lude Gardens',zone_id=243,where='After Maat’s final scene',
             text='Confirm your level cap has risen to 55. Your current job level does not jump to 55; you can now continue levelling beyond 50.',complete_when='Your level cap is now 55.'},
            {id='complete',title='Confirm quest completion',zone='Ru’Lude Gardens',zone_id=243,where='In-game quest journal',
             text='Confirm In Defiant Challenge appears in completed quests. Keep the item-handoff and level-cap checks separate from this journal entry.',complete_when='In Defiant Challenge appears in completed quests.'},
        },
    },
}
