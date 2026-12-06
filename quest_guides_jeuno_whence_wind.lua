-- Prepared-access route; the three crest objectives do not imply gate or kill proofs.
return {
    ['104:130']={
        name='Whence Blows the Wind',category='Jeuno',repeatable=false,minimum_level=56,
        reward_summary='Raise your level cap from 60 to 65',
        prerequisites={
            'Level 56+ main job with your current level cap still 60.',
            'Davoi: a Crimson Orb holder to open the Wall of Banishing.',
            'Qulun Dome: an opener holding Silver Bell, Coruscant Rosary and Black Matinee Necklace. Keep that opener outside the crest door to reopen it, or arrange a confirmed way out.',
            'Oztroja: all three current-day password words, or a Yagudo Torch holder to open their statue rooms. Bring a helper for the timed gates.',
        },
        warnings={'Collect the crests in any order. This route assumes prepared gate access; crest ownership does not prove how you reached each ???.'},
        source={
            url='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/jeuno/LB03_Whence_Blows_the_wind.lua',
            revision='21dff3a01128c1905fd794ae667429beeae30cb4',checked='2026-10-26',
            confidence='Pinned quest, normal actors, published modules and gate handlers reviewed; route grids are secondary geography, not live traversal verification.',
            note='Crests come from the named ??? handlers while accepted; no kill is required by those handlers. Prepared openers avoid promising unverified Beadeaux prerequisite-item farming. The Qulun door rejects opening from its far side. Earlier password-room torches require Yagudo Torch, but the final top-floor torches do not. Passwords and lever patterns change each Vana day. Maat87 proves all three crests only; journal completion precedes their removal and cap65.',
            additional_urls={
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Davoi/npcs/_45d.lua',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Qulun_Dome/npcs/_441.lua',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Castle_Oztroja/npcs/_47j.lua',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Castle_Oztroja/npcs/_m72.lua',
                'https://wiki.phoenix-xi.com/Whence_Blows_the_Wind',
            },
        },
        steps={
            {id='accept',title='Accept Maat’s crest challenge',zone='Ru’Lude Gardens',zone_id=243,where='H-5, Maat; x10.877, y3.101, z119.468',
             text='Speak to Maat on a level 56 or higher main job while your level cap is 60. Agree to the challenge and finish the conversation. Confirm Whence Blows the Wind is accepted.',complete_when='Whence Blows the Wind is accepted.'},
            {id='orcish',title='Obtain the Orcish Crest',zone='Monastic Cavern',zone_id=150,where='J-6, ???; x167.836, y-2.066, z-21.34',
             text='Enter Monastic Cavern from Davoi H-11, then leave at southwest I-8 onto raised Davoi. Have a Crimson Orb holder open the Wall of Banishing at J-9. Pass through to Monastic Cavern; follow the left wall without dropping down. Examine the ??? and confirm Orcish Crest in Key Items.',complete_when='Orcish Crest is in Key Items.'},
            {id='quadav',title='Obtain the Quadav Crest',zone='Qulun Dome',zone_id=148,where='I-6/I-7, far-room ???; x259.918, y39.802, z79.468',
             text='In Beadeaux, go down at H-7, up at F-8, climb the E-10 ramp and enter the northeast K-6 tunnel. Take underground M-8 into Qulun Dome. Have your three-key-item opener operate the crest door from outside; keep them there for your return. Examine the far-room ??? and confirm Quadav Crest. The door cannot be opened from inside.',complete_when='Quadav Crest is in Key Items.'},
            {id='yagudo',title='Obtain the Yagudo Crest',zone='Castle Oztroja',zone_id=151,where='Central platform, ???; x-100.536, y-63.197, z60.287',
             text='Use the first, second and third current-day words; if needed, read the H-8, H-9 and I-8 statues with a Yagudo Torch holder opening those rooms. The first two-lever door changes daily; a wrong lever opens its floor trap. Match the I-10 hint at the G-8 four-handle door, then climb via G-9 and H-11. Light any final top-floor torch (no Torch key item needed here), pass the H-7 door and enter the three words in order with exact spelling. Drop through the opened trap and examine the ???. Recheck words and lever hints if the game day changes.',complete_when='Yagudo Crest is in Key Items.'},
            {id='return',title='Return to Maat with all three crests',zone='Ru’Lude Gardens',zone_id=243,where='H-5, Maat',
             text='Speak to Maat with all three crest key items and finish the scene. This is a conversation, not an Inventory trade. Confirm all three crests have been removed.',complete_when='Maat’s final scene has finished and all three crest key items have been removed.'},
            {id='cap',title='Confirm your new level cap',zone='Ru’Lude Gardens',zone_id=243,where='After Maat’s final scene',
             text='Confirm your level cap has risen to 65. Your current job level does not jump to 65; you can now continue levelling beyond 60.',complete_when='Your level cap is now 65.'},
            {id='complete',title='Confirm quest completion',zone='Ru’Lude Gardens',zone_id=243,where='In-game quest journal',
             text='Confirm Whence Blows the Wind appears in completed quests. Keep the final conversation and level-cap checks separate from this journal entry.',complete_when='Whence Blows the Wind appears in completed quests.'},
        },
    },
}
