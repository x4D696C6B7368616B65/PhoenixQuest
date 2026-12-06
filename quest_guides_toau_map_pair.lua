-- Source-reviewed map quest; passive evidence, no game actions.
return {
    ['128:20'] = {
        name = 'Rock Bottom', category = 'Aht Urhgan', repeatable = false,
        reward_summary = 'Map of Mount Zhayolm if not already owned',
        prerequisites = {
            'Access to Mount Zhayolm.',
        },
        requirements = {
            {id=605, count=1, name='Pickaxe', required_until='pickaxe'},
        },
        warnings = {
            'The ordinary Pickaxe is returned. The final Mythril Pick or +1 is consumed.',
            'Already own the map? The Phoenix pre-SoA override gives no replacement gil reward.',
        },
        source = {
            url = 'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/ahtUrhgan/Rock_Bottom.lua',
            revision = '21dff3a01128c1905fd794ae667429beeae30cb4', checked = '2026-10-26',
            confidence = 'Pinned quest, NPC position and conditional Phoenix override reviewed; live deployment unverified.',
            note = 'Published init includes phoenix/lua. The no-gil override applies when content restriction is on and SoA is disabled; repository defaults do not establish live settings. L-7 is a supplemental map-grid reference; the pinned NPC position is x838.243/y-14.475/z231.871. Final journal evidence confirms completion only, not current map ownership or trade consumption.',
            additional_urls = {
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/modules/phoenix/lua/Quests/Rock_Bottom.lua',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/mount_zhayolm/npcs.yaml',
                'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/modules/init.txt',
                'https://ffxiclopedia.fandom.com/wiki/Mount_Zhayolm',
            },
        },
        steps = {
            {id='accept', title='Examine the unnamed target', zone='Mount Zhayolm', zone_id=61,
             where='L-7, unnamed target near Zurtermor’s scene; x838.243, y-14.475, z231.871',
             text='Bring one Pickaxe and one Mythril Pick or Mythril Pick +1. Examine the unnamed target and finish Zurtermor’s opening scene. Confirm Rock Bottom is accepted.',
             complete_when='Rock Bottom appears in your accepted quests.'},
            {id='pickaxe', title='Show an ordinary Pickaxe', zone='Mount Zhayolm', zone_id=61,
             where='L-7, same unnamed target',
             text='Trade exactly one ordinary Pickaxe to the unnamed target and finish the scene. You keep this Pickaxe; a Mythril Pick does not replace this first step.',
             complete_when='The ordinary Pickaxe scene has finished.'},
            {id='zone', title='Zone out and return', zone='Mount Zhayolm', zone_id=61,
             where='Leave Mount Zhayolm, then return to the L-7 unnamed target',
             text='Cross a zone boundary and return. This is a zoning requirement, not a Vana’diel-day or real-day wait. Have one Mythril Pick or Mythril Pick +1 ready in Inventory.',
             complete_when='You have left Mount Zhayolm and returned after the Pickaxe scene.'},
            {id='trade', title='Trade a Mythril Pick', zone='Mount Zhayolm', zone_id=61,
             where='L-7, same unnamed target',
             text='Trade exactly one Mythril Pick or Mythril Pick +1 and finish the scene. That weapon is consumed. Check the completed quest entry and your Mount Zhayolm map; the map is awarded only if you do not already own it.',
             complete_when='The final trade scene has finished, the Mythril Pick was consumed, and the map is owned.'},
            {id='complete', title='Confirm quest completion', zone='Mount Zhayolm', zone_id=61,
             where='In-game quest journal',
             text='Check that Rock Bottom is in your completed quests. This journal checkpoint is separate from checking the final trade and map.',
             complete_when='Rock Bottom appears in your completed quests.'},
        },
    },
}
