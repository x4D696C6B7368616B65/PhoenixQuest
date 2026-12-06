-- Pinned source: named Boreal QMs, conditional guardian requirement, separate cap.
return {
    ['104:129']={
        name='Atop the Highest Mountains',category='Jeuno',repeatable=false,minimum_level=51,
        reward_summary='Raise your level cap from 55 to 60',
        prerequisites={'Level 51+ main job with your current level cap still 55.'},
        warnings={'Collect the three Frigicite key items in any order. If old-school rules require a guardian kill, examine its ??? immediately after the fight; the visibility window is short.','Boreals have true detection and high HP. Bring help if needed; do not rely on pulling them far away to lose aggression.'},
        source={
            url='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/jeuno/LB02_Atop_the_Highest_Mountains.lua',
            revision='21dff3a01128c1905fd794ae667429beeae30cb4',checked='2026-10-26',
            confidence='Pinned quest, named-QM routing, normal actors, Boreal callbacks, settings and Phoenix override reviewed; live deployment unverified.',
            note='OLDSCHOOL_G2 controls the guardian-dead requirement; its published default is false. When enabled, FRIGICITE_TIME controls the short collection window (published default 30 seconds). The guide therefore tracks key items, not kills. Phoenix overrides the base far-away disengage behavior. The Coeurl grid differs between references, so its exact source coordinates are used. Journal completion precedes key-item deletion and cap60; neither is inferred from that flag.',
            additional_urls={
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/xarcabard/npcs.yaml',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/xarcabard/mobs.yaml',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/modules/phoenix/lua/zones/Xarcabard/mobs/boreal_draw_in.lua',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/settings/default/main.lua',
                'https://wiki.phoenix-xi.com/Atop_the_Highest_Mountains',
            },
        },
        steps={
            {id='accept',title='Accept Maat’s next challenge',zone='Ru’Lude Gardens',zone_id=243,where='H-5, Maat; x10.877, y3.101, z119.468',
             text='Speak to Maat on a level 51 or higher main job while your level cap is 55. Agree to the challenge and finish the conversation. Confirm Atop the Highest Mountains is accepted.',complete_when='Atop the Highest Mountains is accepted.'},
            {id='round',title='Obtain Round Frigicite',zone='Xarcabard',zone_id=112,where='I-6, Boreal Tiger’s ???; x338.797, y-28.185, z381.323',
             text='Travel to Xarcabard and examine the ??? in the Boreal Tiger cave. If old-school rules make it unavailable while the Tiger is alive, defeat the Tiger and examine the ??? immediately afterwards. Confirm Round Frigicite in Key Items.',complete_when='Round Frigicite is in Key Items.'},
            {id='square',title='Obtain Square Frigicite',zone='Xarcabard',zone_id=112,where='Boreal Coeurl’s ???; x578.489, y-8.228, z300.138',
             text='Examine the ??? in the Boreal Coeurl cave. If its guardian must be defeated under your server’s rules, defeat the Coeurl and examine the ??? immediately afterwards. Confirm Square Frigicite in Key Items.',complete_when='Square Frigicite is in Key Items.'},
            {id='triangle',title='Obtain Triangular Frigicite',zone='Xarcabard',zone_id=112,where='G-10, Boreal Hound’s ???; x-18.827, y-24.172, z-501.646',
             text='Examine the ??? in the Boreal Hound cave. If its guardian must be defeated under your server’s rules, defeat the Hound and examine the ??? immediately afterwards. Confirm Triangular Frigicite in Key Items.',complete_when='Triangular Frigicite is in Key Items.'},
            {id='return',title='Return to Maat with all three key items',zone='Ru’Lude Gardens',zone_id=243,where='H-5, Maat',
             text='Speak to Maat with all three Frigicite key items and finish the scene. This is a conversation, not an Inventory trade. Confirm the three Frigicite key items have been removed.',complete_when='Maat’s final scene has finished and all three Frigicite key items have been removed.'},
            {id='cap',title='Confirm your new level cap',zone='Ru’Lude Gardens',zone_id=243,where='After Maat’s final scene',
             text='Confirm your level cap has risen to 60. Your current job level does not jump to 60; you can now continue levelling beyond 55.',complete_when='Your level cap is now 60.'},
            {id='complete',title='Confirm quest completion',zone='Ru’Lude Gardens',zone_id=243,where='In-game quest journal',
             text='Confirm Atop the Highest Mountains appears in completed quests. Keep the final conversation and level-cap checks separate from this journal entry.',complete_when='Atop the Highest Mountains appears in completed quests.'},
        },
    },
}
