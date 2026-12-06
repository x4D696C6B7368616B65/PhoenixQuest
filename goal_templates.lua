-- Curated, read-only goal reference data, including every advanced era job.
-- Checked 2026-10-18. Quest keys are from the bundled catalog.lua.
-- zone/zone_id are numeric FFXI IDs; area is the human-readable zone name.
-- Schema: map[stable_goal_id] = {kind, name, target, items, zone, npc, grid,
-- source, quest_keys, steps, ...}. A chain target counts linked quests, not
-- walkthrough actions. Its manual completion must remain separate from the
-- current journal flag; never write a manual check back into journal state.
-- A missing level is unknown, not zero or a safe solo recommendation.
-- The counter has ONE absolute total for BOTH quest aliases and BOTH fish.
-- Inventory describes fish carried, never fish already handed in.
-- server_event provenance is reserved for a separately verified read-only
-- parser. This module performs no packet reads/writes or automatic syncing.
-- Every count observation needs its source and timestamp. Replacing a total
-- must preserve the previous observation/manual adjustment in history.
-- Walkthrough notes are paraphrased from Phoenix Wiki / Eden Wiki contributors
-- under CC BY-SA 4.0. Adapted guide text here is offered under CC BY-SA 4.0.

local wiki = ''
local beta = ''
local function source(page, page_revision, revision)
    return {
        url = wiki .. page,
        page_revision = page_revision,
        revision = revision,
        checked = '2026-10-18',
        confidence = 'Phoenix wiki reference; not verified in a live client',
        attribution = 'Phoenix Wiki; walkthrough adapted from Eden Wiki contributors, CC BY-SA 4.0.',
        original_url = '' .. page,
        license_url = '',
        note = 'revision identifies the Phoenix LSB fork cited by this wiki page; it is not a live-server guarantee.',
    }
end
local zone_source = beta .. 'data/enums/zone.yaml'
local item_source = beta .. 'scripts/enum/item.lua'

local templates = {
    lu_shang = {
        kind = 'counter',
        name = "Lu Shang's Fishing Rod",
        target = 10000,
        unit = 'carp handed in',
        shared_progress_key = 'lu_shang_carp',
        count_mode = 'absolute_total',
        allowed_provenance = {'user_reported', 'npc_reported', 'server_event'},
        provenance_labels = {
            user_reported = 'User-reported total',
            npc_reported = 'Ufanne total entered by you',
            server_event = 'Ufanne server-event observation',
        },
        observation_fields = {'value', 'provenance', 'source', 'timestamp'},
        quest_keys = {'80:76', '80:75'},
        quest_relation = 'alternative_routes_shared_counter',
        items = {
            {id = 4401, name = 'Moat Carp', weight = 1},
            {id = 4289, name = 'Forest Carp', weight = 1},
        },
        zone = 232, zone_id = 232, area = "Port San d'Oria",
        npc = 'Ufanne', grid = 'H-8',
        npc_role = 'personal_count_check',
        zone_source = zone_source,
        source = source('The_Competition', '20320', '6976f063d36f'),
        related_sources = {
            source('The_Rivalry', '20364', '6976f063d36f'),
            {
                url='',
                checked='2026-10-18',
                confidence='External fishing reference; Phoenix catch tables unverified',
                note='Great Blue lists both Moat Carp and Forest Carp in Yuhtunga Jungle. Use this as a catch-location cross-check, not a safe travel route or a verified Phoenix catch rate. It does not establish quest turn-in rules or timers.',
            },
        },
        routes = {
            {quest_key = '80:76', title = 'The Competition', npc = 'Joulet',
                zone = 232, zone_id = 232, area = "Port San d'Oria", grid = 'H-8'},
            {quest_key = '80:75', title = 'The Rivalry', npc = 'Gallijaux',
                zone = 232, zone_id = 232, area = "Port San d'Oria", grid = 'H-8'},
        },
        steps = {},
        notes = {
            'Choose the brother whose quest you accepted. Both fish types contribute one fish each toward one combined target of 10,000.',
            'Ask Ufanne behind the brothers for your personal total. You may need to speak to her more than once.',
            'Do not use a brother\'s reported competition total as your personal total.',
            'The Competition and The Rivalry are aliases for this goal, not two counters to add together.',
            'Enter a new absolute total when reconciling with Ufanne. Do not add an NPC total to an earlier manual total.',
            'Carp carried and carp handed in are separate quantities. Inventory changes alone cannot prove a turn-in.',
        },
        completion_note = 'Reaching the recorded target reports counter progress only. Show journal completion or user-confirmed reward receipt separately.',
        unknowns = {
            'No numeric minimum or recommended solo level is established here.',
            'A server-event observation requires the separate verified parser and source/timestamp; this template does not establish live packet compatibility.',
        },
    },

    paladin = {
        kind = 'chain',
        name = 'Unlock Paladin',
        target = 3,
        unit = 'linked quests completed',
        quest_keys = {'80:10', '80:19', '80:29'},
        completion_mode = 'journal_or_manual_separate_provenance',
        items = {{id = 940, name = 'Revival Tree Root', count = 1, quest_key = '80:10'}},
        zone = 230, zone_id = 230, area = "Southern San d'Oria",
        npc = 'Balasiel', grid = 'F-7',
        zone_source = zone_source,
        source = source('A_Knight%27s_Test', '43753', '4d8106b810b0'),
        related_sources = {
            source('A_Squire%27s_Test', '35542', '4d8106b810b0'),
            source('A_Squire%27s_Test_II', '35543', '4d8106b810b0'),
        },
        steps = {
            {
                id = 'squires_test', title = "A Squire's Test", quest_key = '80:10',
                zone = 230, zone_id = 230, area = "Southern San d'Oria",
                npc = 'Balasiel', grid = 'F-7',
                source = source('A_Squire%27s_Test', '35542', '4d8106b810b0'),
                requires = {},
                notes = 'Find Balasiel on the raised walkway and complete his Revival Tree Root request. Owning the root does not complete the quest.',
            },
            {
                id = 'squires_test_ii', title = "A Squire's Test II", quest_key = '80:19',
                zone = 230, zone_id = 230, area = "Southern San d'Oria",
                npc = 'Balasiel', grid = 'F-7',
                source = source('A_Squire%27s_Test_II', '35543', '4d8106b810b0'),
                requires = {'squires_test'},
                prerequisite_source = wiki .. 'A_Squire%27s_Test_II',
                prerequisite_note = 'The Phoenix page explicitly names A Squire\'s Test as the previous quest.',
                notes = 'Complete Balasiel\'s Ordelle\'s Caves test and return to him. Follow the linked walkthrough for equipment and travel precautions.',
            },
            {
                id = 'knights_test', title = "A Knight's Test", quest_key = '80:29',
                zone = 230, zone_id = 230, area = "Southern San d'Oria",
                npc = 'Balasiel', grid = 'F-7',
                source = source('A_Knight%27s_Test', '43753', '4d8106b810b0'),
                requires = {'squires_test_ii'},
                prerequisite_source = wiki .. 'A_Knight%27s_Test',
                prerequisite_note = 'The Phoenix page explicitly names A Squire\'s Test II as the previous quest.',
                minimum_level = 30,
                minimum_level_basis = 'main_job_start_requirement',
                level_note = 'Phoenix wiki specifies main-job level 30 to start this quest. This is not a solo recommendation.',
                notes = 'Complete the final test involving the guards\' books and the Davoi Disused Well, then return to Balasiel. Travel can require Sneak and Invisible.',
            },
        },
        completion_note = 'Track these journal flags or explicitly labelled manual confirmations. A checked reference step does not independently verify that Paladin is available in your job menu.',
        unknowns = {
            'No numeric starting level is established here for the first two quests.',
            'No recommended solo level or live eligibility check is established.',
        },
    },

    beastmaster = {
        kind = 'chain',
        name = 'Unlock Beastmaster',
        target = 2,
        unit = 'linked quests completed',
        quest_keys = {'104:5', '104:19'},
        completion_mode = 'journal_or_manual_separate_provenance',
        items = {},
        zone = 245, zone_id = 245, area = 'Lower Jeuno',
        npc = "Dietmund's door (Door: Merchant's House)", grid = 'G-11',
        location_note = 'Second floor. The generated wiki header calls this event object 6t2; use the named door and walkthrough location.',
        zone_source = zone_source,
        source = source('Path_of_the_Beastmaster', '43765', '4d8106b810b0'),
        related_sources = {
            source('Save_My_Son', '35633', '4d8106b810b0'),
            {url = beta .. 'scripts/quests/jeuno/Save_My_Son.lua', checked = '2026-10-18',
                confidence = 'Phoenix public beta source; branch is mutable, live deployment not verified'},
            {url = beta .. 'scripts/quests/jeuno/Path_of_the_Beastmaster.lua', checked = '2026-10-18',
                confidence = 'Phoenix public beta source; branch is mutable, live deployment not verified'},
        },
        prerequisites = {
            {
                quest_key = '104:4', title = "Chocobo's Wounds", relation = 'completed_quest_required',
                source = beta .. 'scripts/quests/jeuno/Save_My_Son.lua',
                notes = 'The Phoenix beta acceptance check requires Chocobo\'s Wounds completed before Save My Son. It is outside this two-quest checklist; show its journal/manual status separately.',
            },
        },
        steps = {
            {
                id = 'save_my_son', title = 'Save My Son', quest_key = '104:5',
                zone = 245, zone_id = 245, area = 'Lower Jeuno',
                npc = "Dietmund's door (Door: Merchant's House)", grid = 'G-11',
                source = source('Save_My_Son', '35633', '4d8106b810b0'),
                requires = {},
                required_quest_keys = {'104:4'},
                prerequisite_source = beta .. 'scripts/quests/jeuno/Save_My_Son.lua',
                notes = 'Use Dietmund\'s second-floor door, complete the Nightflowers request on Qufim Island, and return to the door for the reward. Take precautions around enemies.',
                level_note = 'The beta script checks the configured ADVANCED_JOB_LEVEL. Its numeric live value has not been verified for this step.',
            },
            {
                id = 'path_of_the_beastmaster', title = 'Path of the Beastmaster', quest_key = '104:19',
                zone = 244, zone_id = 244, area = 'Upper Jeuno',
                npc = 'Brutus', grid = 'G-7',
                source = source('Path_of_the_Beastmaster', '43765', '4d8106b810b0'),
                requires = {'save_my_son'},
                prerequisite_source = beta .. 'scripts/quests/jeuno/Path_of_the_Beastmaster.lua',
                prerequisite_note = 'The Phoenix beta acceptance check explicitly requires Save My Son completed.',
                minimum_level = 30,
                minimum_level_basis = 'main_job_start_requirement',
                level_note = 'Phoenix wiki specifies main-job level 30 to start this quest. This is not a solo recommendation.',
                notes = 'After Save My Son, speak to Brutus at the Upper Jeuno Chocobo Stables. The linked page warns that choosing to set the chocobo free starts a different quest.',
            },
        },
        completion_note = 'Keep journal completion, manual confirmations and the external prerequisite distinct. Do not claim the job is unlocked merely because a prerequisite or reference step is checked.',
        unknowns = {
            'Nightflowers timing conflicts between the adapted wiki prose and the public beta script. This high-level goal deliberately does not assert a harvest window.',
            'The Save My Son generated NPC header uses an event-object label; the door name/grid come from its walkthrough and beta source comment.',
            'No recommended solo level or live eligibility check is established.',
        },
    },

    support_job = {
        kind = 'chain',
        name = 'Unlock Support Job: Selbina route',
        target = 1,
        unit = 'linked quest completed',
        quest_keys = {'112:24'},
        completion_mode = 'journal_or_manual_separate_provenance',
        items = {
            {id = 537, name = 'Damselfly Worm', count = 1, quest_key = '112:24', source = item_source},
            {id = 538, name = 'Magicked Skull', count = 1, quest_key = '112:24', source = item_source},
            {id = 539, name = 'Crab Apron', count = 1, quest_key = '112:24', source = item_source},
        },
        zone = 248, zone_id = 248, area = 'Selbina',
        npc = 'Isacio', grid = 'G-10',
        zone_source = zone_source,
        source = source('Elder_Memories', '43771', '4d8106b810b0'),
        related_sources = {
            {url = item_source, checked = '2026-10-18', confidence = 'Phoenix public beta item IDs'},
            {url = wiki .. 'Isacio', checked = '2026-10-18', confidence = 'Phoenix NPC location reference'},
        },
        alternative_routes = {
            {
                quest_key = '112:10', title = 'The Old Lady',
                zone = 249, zone_id = 249, area = 'Mhaura', npc = 'Vera', grid = 'G-10',
                source = wiki .. 'Elder_Memories',
                relation = 'mutually_exclusive_same_unlock',
                notes = 'If you accepted Vera\'s route, continue that quest. It is an alternative, not a prerequisite or a second required chain step.',
            },
        },
        steps = {
            {
                id = 'elder_memories', title = 'Elder Memories', quest_key = '112:24',
                zone = 248, zone_id = 248, area = 'Selbina', npc = 'Isacio', grid = 'G-10',
                source = source('Elder_Memories', '43771', '4d8106b810b0'),
                requires = {},
                notes = 'Speak to Isacio and follow his item requests for Damselfly Worm, Magicked Skull and Crab Apron. Having all three items does not itself prove the quest or support-job unlock completed.',
            },
        },
        notes = {
            'The Phoenix walkthrough says accepting either Elder Memories or The Old Lady excludes the other route, and both unlock Support Job access.',
            'If The Old Lady is active or completed, show that alternative route status and avoid recommending that the player start Elder Memories.',
        },
        completion_note = 'Completing the alternative route can satisfy the broader support-job objective, but must not set Elder Memories completed. Label the route and evidence actually observed.',
        unknowns = {
            'The checked Phoenix quest page does not establish a numeric minimum or recommended solo level; both remain unknown.',
            'This is a high-level quest goal, not a verified live checklist for individual item hand-ins.',
        },
    },
}
-- Keep the original template IDs and richer PLD/BST chains intact.
local Jobs=require('job_data')
local Catalog=require('catalog')
local Guides=require('quest_guides')
for _,job in ipairs(Jobs.rows) do
    if not job.base and not templates[job.goal] then
        local t={kind='chain',name='Unlock '..job.name,target=#job.keys,unit='linked quests completed',
            quest_keys=job.keys,steps={},items={},zone=job.zone,zone_id=job.zone,area=job.area,npc=job.npc,
            source=job.source,completion_mode='journal_or_manual_separate_provenance',
            completion_note='Quest evidence and personal confirmations are separate from the live job menu.',
            notes={job.note},unknowns={job.review or 'Live eligibility, fame, expansion access and safe solo levels are not checked.'}}
        for i,key in ipairs(job.keys) do
            local g=Guides[key];local first=g and g.steps and g.steps[1]
            t.steps[#t.steps+1]={id='quest_'..key:gsub(':','_'),title=g and g.name or Catalog[key],quest_key=key,
                zone=first and first.zone_id or job.zone,zone_id=first and first.zone_id or job.zone,
                area=first and first.zone or job.area,npc=first and first.where or job.npc,
                source=g and g.source or job.source,notes=job.note,
                requires=i>1 and {'quest_'..job.keys[i-1]:gsub(':','_')} or {}}
        end
        templates[job.goal]=t
    end
end
return templates
