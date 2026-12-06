-- Sourced manual/reference walkthrough. No automatic evidence rules are added.
-- Adapted walkthrough text is offered under CC BY-SA 4.0.
local function step(id,title,zone,where,text,complete_when,warnings)
    return {id=id,title=title,zone=zone,where=where,text=text,
        complete_when=complete_when,
        warnings=warnings}
end
return {
    ['112:78']={
        name='Knocking on Forbidden Doors',
        category='Other Areas',
        source={
            url='https://wiki.phoenix-xi.com/Knocking_on_Forbidden_Doors',
            original_url='https://wiki.phoenix-xi.com/index.php?title=Knocking_on_Forbidden_Doors&oldid=66625',
            revision='21dff3a01128',
            page_revision='66625',
            checked='2026-11-08',
            confidence='Sourced manual/reference walkthrough; Phoenix availability, access, timing, battle rules and deployment are unverified',
            attribution='Phoenix Wiki; walkthrough adapted from Eden Wiki contributors, CC BY-SA 4.0. Original concise manual objectives.',
            license_url='https://creativecommons.org/licenses/by-sa/4.0/',
            note='The page distinguishes generated metadata from adapted walkthrough prose. Fork revision is not live-server proof. No Phoenix implementation source was verified for this guide. This adapted guide text is offered under CC BY-SA 4.0.',
        },
        minimum_level=nil,
        recommended_solo_level=nil,
        level_note='No verified Phoenix minimum or solo recommendation is available.',
        prerequisites={'Complete Behind the Smile.','Sourced manual/reference route: verify that the follow-up is offered and you can access its areas before travelling.'},
        warnings={
            'All waypoints and sequence details below are reference guidance. Phoenix quest availability, area access and current deployment have not been verified.',
            'The published walkthrough describes a Japanese-midnight wait. Phoenix timing has not been verified; no automatic timer is inferred.',
            'All nine checkpoints are manual. Checking a box does not confirm server progress or update the game quest journal.',
            'Source: Phoenix Wiki, page revision 66625; adapted from Eden Wiki contributors under CC BY-SA 4.0. Exact reference and license links are in Sources / route research.',
        },
        steps={
            step('prepare','Confirm the prerequisite','Tavnazian Safehold','Before starting','Check that you have completed Behind the Smile.','Behind the Smile appears in your completed quest log.'),
            step('enaremand','Hear Enaremand’s request','Tavnazian Safehold','Upper floor, J-7','Speak with Enaremand and watch the quest scene.','Enaremand’s scene for this follow-up has finished.'),
            step('chemioue','Question Chemioue','Tavnazian Safehold','Upper floor, J-6','Speak with Chemioue until the relevant scene occurs.','Chemioue’s quest-specific scene has finished.'),
            step('ladder','Inspect the Wooden Ladder','Phomiuna Aqueducts','Second map, C-9','Examine the ladder for the scene.','The scene from examining the C-9 Wooden Ladder has finished.'),
            step('incense','Collect Mire Incense','Misareaux Coast','River end, I-6','Examine the quest ??? and check Key Items.','Mire Incense is listed in your Key Items.'),
            step('waterfall','Watch the waterfall scene','Misareaux Coast','Waterfall base, F-4','Examine the quest ??? before spawning the enemy.','You and every participating party member have finished the site’s scene.'),
            step('battle','Defeat Alsha','Misareaux Coast','Waterfall base, F-4','Re-examine the site to spawn Alsha and win the encounter.','Your party has defeated Alsha with a player-party final blow.',{'The reference requires a player-party final blow rather than Alsha’s self-damage. Phoenix handling is unverified.'}),
            step('after','Receive the follow-up key item','Misareaux Coast','Waterfall base, F-4','Re-examine the site after victory and check Key Items.','Better Humes and Mannequins is listed in your Key Items.'),
            step('finish','Report to Fyi Chalmwoh','Mhaura','G-8','Speak with Fyi Chalmwoh and verify completion.','The concluding scene has finished and this quest appears in your completed quest log.'),
        },
    },
}
