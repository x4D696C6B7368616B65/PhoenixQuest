-- Source-qualified dagger trial: possession never substitutes for trade or kill provenance.
return {
    ['120:13']={
        name='Cloak and Dagger',category='Outlands',repeatable=false,minimum_level=71,
        reward_summary='Evisceration weapon skill',
        prerequisites={'Level 71+ on a job that can equip Dagger of Trials; unmodified Dagger skill 230+.','No Weapon Training Guide from another weapon trial when starting.'},
        warnings={'Leave one Inventory slot before the first offer. If the initial dagger grant fails, do not assume freeing a slot immediately restores that offer.','After qualifying Baronial Bat credit, examine the same ??? again before leaving; the defeat alone is not Annals of Truth.'},
        source={
            url='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/outlands/Cloak_and_Dagger.lua',
            revision='21dff3a01128c1905fd794ae667429beeae30cb4',checked='2026-10-26',
            confidence='Pinned quest, actual interaction dispatch/pop helper, normal actors, equipment and trial-point code reviewed; native APIs use doubles and live deployment is unverified.',
            note='The traded dagger must hold 300 points. Points per weaponskill/skillchain are configured, so no fixed attack count is promised. Map and Annals are shared by other weapon trials: scene283 does not prove this dagger was trained or consumed, and scene284 proves Annals possession only, not a particular kill or re-examination. Parameterized282 remains manual. Completion precedes key-item removal and learning Evisceration. A failed first279 grant leaves its same-local-state suppression active; an explicit reset double restores the offer, but player rezone/relog linkage is not established. No transition-recovery or credit-persistence promise is made.',
            additional_urls={
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/sql/item_equipment.sql',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/sql/item_weapon.sql',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/src/map/entities/char_entity.cpp',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/kazham/npcs.yaml',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/gustav_tunnel/npcs.yaml',
            },
        },
        steps={
            {id='accept',title='Accept Jakoh’s dagger trial',zone='Kazham',zone_id=250,where='Jakoh Wahcondalo; x101.702, y-15.023, z-115.841',
             text='With a free Inventory slot, speak to Jakoh Wahcondalo on an eligible job with Dagger skill 230 or higher. Finish the opening conversation and check the Dagger of Trials, Weapon Training Guide and accepted quest.',complete_when='Cloak and Dagger is accepted.'},
            {id='train',title='Build 300 dagger trial points',zone='Training area',where='Dagger of Trials in your main hand; enemies above Too Weak',
             text='Use dagger weaponskills and close skillchains on qualifying enemies with Dagger of Trials in your main hand. Build 300 points on that dagger. Trade it to Jakoh to check; an unfinished-weapon response means keep training. If it is lost before the hand-in, ask her for a replacement with a free Inventory slot.',complete_when='The Dagger of Trials has reached 300 trial points.'},
            {id='trade',title='Hand in the trained dagger',zone='Kazham',zone_id=250,where='Jakoh Wahcondalo; x101.702, y-15.023, z-115.841',
             text='Trade only the trained Dagger of Trials to Jakoh and finish the success conversation. Check that the dagger has been taken and Map to the Annals of Truth is in Key Items; the opening scene alone does not consume it.',complete_when='The trained dagger has been taken and Map to the Annals of Truth is in Key Items.'},
            {id='battle',title='Defeat Baronial Bat',zone='Gustav Tunnel',zone_id=212,where='???; x52.761, y-0.999, z19.852',
             text='With Map to the Annals of Truth and no Annals yet, examine this ??? to spawn Baronial Bat. Bring help as needed and obtain qualifying defeat credit while holding the map. If the bat is already active, wait rather than assuming another spawn succeeded.',complete_when='You have qualifying Baronial Bat defeat credit for the next examination.'},
            {id='annals',title='Examine the ??? again',zone='Gustav Tunnel',zone_id=212,where='Same ???; x52.761, y-0.999, z19.852',
             text='After the qualifying defeat, examine the same ??? again to obtain Annals of Truth. Confirm the key item before leaving for Kazham.',complete_when='Annals of Truth is in Key Items.'},
            {id='unlock',title='Learn Evisceration',zone='Kazham',zone_id=250,where='Jakoh Wahcondalo; x101.702, y-15.023, z-115.841',
             text='Return to Jakoh with Annals of Truth and finish the final conversation. The three trial key items are removed and Evisceration is learned. Verify the weapon-skill unlock rather than relying on the scene opening or journal entry.',complete_when='Evisceration has been learned.'},
            {id='complete',title='Confirm quest completion',zone='Kazham',zone_id=250,where='In-game quest journal',
             text='Confirm Cloak and Dagger appears in completed quests. This historical checkpoint does not fill the earlier stages or replace checking Evisceration.',complete_when='Cloak and Dagger appears in completed quests.'},
        },
    },
}
