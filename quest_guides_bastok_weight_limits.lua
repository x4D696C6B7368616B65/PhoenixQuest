-- Pinned source-reviewed great-axe trial; no actions sent to the game.
return {
    ['88:66']={
        name='The Weight of Your Limits',category='Bastok',repeatable=false,minimum_level=71,
        reward_summary='Steel Cyclone weapon skill',
        prerequisites={'To begin: level 71+ on a job that can equip Axe of Trials; Great Axe skill 240+.','To begin: no Weapon Training Guide from another weapon trial.'},
        warnings={'Lost the axe? Ask Iron Eater for a replacement with a free slot. Cancelling removes the quest and its training/map key items, but does not take an axe you still hold.','After Greenman, examine the same ??? for Annals before leaving. Victory alone does not award the key item.'},
        source={
            url='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/bastok/The_Weight_of_Your_Limits.lua',
            revision='21dff3a01128c1905fd794ae667429beeae30cb4',checked='2026-10-26',
            confidence='Pinned quest, equipment, NPC/mob identities, point-threshold behavior and module applicability reviewed; live deployment unverified.',
            note='The 300-point threshold is enforced by the quest. Points per weaponskill/skillchain depend on server settings, so no fixed count of attacks is promised. Journal completion occurs before Steel Cyclone is granted; the unlock remains a separate manual checkpoint. Map grids are supplemental references, not inferred from source world coordinates.',
            additional_urls={
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/sql/item_equipment.sql',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/sql/item_weapon.sql',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/src/map/entities/char_entity.cpp',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/metalworks/npcs.yaml',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/the_sanctuary_of_zitah/npcs.yaml',
                'https://ffxiclopedia.fandom.com/wiki/The_Weight_of_Your_Limits',
            },
        },
        steps={
            {id='accept',title='Accept Iron Eater’s trial',zone='Metalworks',zone_id=237,where='J-8, Iron Eater outside the President’s Office',
             text='Leave an Inventory slot for the axe. Speak to Iron Eater on an eligible job with Great Axe skill 240 or higher. Finish the scene and receive the Axe of Trials and Weapon Training Guide. Confirm the quest is accepted.',complete_when='The Weight of Your Limits is accepted.'},
            {id='train',title='Build 300 trial points',zone='Training area',where='Enemies above Too Weak, with Axe of Trials equipped',
             text='Use the Axe of Trials to land weaponskills and close skillchains on enemies that are not Too Weak. Build 300 trial points. If unsure whether you have enough points, trade the axe to Iron Eater for his finished-weapon response. An unfinished response means keep training.',complete_when='The Axe of Trials has reached 300 trial points.'},
            {id='trade',title='Return the trained axe',zone='Metalworks',zone_id=237,where='J-8, Iron Eater',
             text='Trade only the trained Axe of Trials to Iron Eater and finish the scene. The axe is consumed and you receive the Map to the Annals of Truth. Do not leave on the strength of the opening scene alone.',complete_when='The axe has been taken and Map to the Annals of Truth is in Key Items.'},
            {id='battle',title='Defeat Greenman',zone='The Sanctuary of Zi’Tah',zone_id=121,where='Northwest corner of F-6, ???; x-324.360, y0.115, z474.307',
             text='Bring help as needed. With the Map to the Annals of Truth, examine the ??? to spawn Greenman and defeat it. The reviewed source sets this treant to level 80–81; do not treat the quest’s starting level as a solo recommendation.',complete_when='Greenman is defeated while you hold the map key item.'},
            {id='annals',title='Examine the ??? again',zone='The Sanctuary of Zi’Tah',zone_id=121,where='Same F-6 ??? used to spawn Greenman',
             text='After the battle, examine the same ??? again to obtain Annals of Truth. Confirm the key item before leaving for Bastok.',complete_when='Annals of Truth is in Key Items.'},
            {id='unlock',title='Learn Steel Cyclone',zone='Metalworks',zone_id=237,where='J-8, Iron Eater',
             text='Return to Iron Eater with Annals of Truth and finish his final scene. The three trial key items are removed and Steel Cyclone is learned. Verify the weapon skill rather than treating the scene opening as the reward.',complete_when='Steel Cyclone has been learned.'},
            {id='complete',title='Confirm quest completion',zone='Metalworks',zone_id=237,where='In-game quest journal',
             text='Confirm The Weight of Your Limits appears in completed quests. This journal checkpoint does not replace checking that Steel Cyclone was learned.',complete_when='The Weight of Your Limits appears in completed quests.'},
        },
    },
}
