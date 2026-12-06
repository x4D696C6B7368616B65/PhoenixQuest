return {
    ["80:112"] = {
        ["name"] = "Over the Hills and Far Away",
        ["category"] = "San d'Oria",
        ["repeatable"] = false,
        ["reward_summary"] = "Map of the Uleguerand Range, 80 San d’Oria fame, 2,000 base gil and 2,000 base EXP (gil and EXP server rates apply)",
        ["prerequisites"] = {
            "Diary page 4 already read; known diary gate defect is not repaired by this guide",
            "A Taste for Meat and The Medicine Woman already completed",
            "San d’Oria fame level 8 or higher",
            "One Moblin Hotrok already held; acquisition excluded",
            "Physical access to the Uleguerand Range quest ???; mountain traversal excluded"
        },
        ["warnings"] = {
            "Known diary source defect can prevent reaching page 3 or 4 after prerequisite progress. Start only with page 4 already read; repeated page 2 dialogue is not a proven recovery route.",
            "A Taste for Meat can remain pending after journal completion until Antreneau successfully gives its Grilled Hare. Keep a free Inventory slot and verify the item actually arrives; failed delivery leaves the gate active.",
            "This is a materials-and-location-access-in-hand route. It does not certify Hotrok acquisition or a safe route across Uleguerand Range.",
            "Normal quest trade requires no CoP mission/title condition; those branches change scene arguments. Deployed behavior remains unverified.",
            "Before entering Uleguerand Range, note that a Belligerency flag or gladiatorial writ applies the separate level 90 cap there. The inspected quest handler itself adds no level cap.",
            "The quest ??? is tagged as Chains of Promathia content in the pinned NPC data. This route assumes it is present and reachable under your server’s content settings."
        },
        ["source"] = {
            ["url"] = "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Port_San_dOria/npcs/Antreneau.lua",
            ["revision"] = "21dff3a01128c1905fd794ae667429beeae30cb4",
            ["checked"] = "2026-10-23",
            ["confidence"] = "Independently qualified bounded eligible-state/materials-in-hand route; diary defect remains open. Replayed 449 supplied assertions plus 304 independent boundary assertions using actual Lua with mocked engine; no live-server validation.",
            ["additional_urls"] = {
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/sandoria/A_Taste_for_Meat.lua",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Uleguerand_Range/npcs/qm_moblin_hotrok.lua",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/uleguerand_range/npcs.yaml",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/globals/npc_util.lua",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Uleguerand_Range/Zone.lua",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/globals/monstrosity/belligerency.lua",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/globals/monstrosity/constants.lua"
            },
            ["module_audit_status"] = "229 init-eligible Lua modules plus 3 loader/init support files rehashed against the pinned tree and rescanned. Real wardrobe and gil-audit wrappers tested. Port NPC overlay changes only a Home Point. Mob/farming overlays remain excluded with acquisition scope; deployed settings and native-engine behavior are unverified."
        },
        ["steps"] = {
            {
                ["id"] = "step1",
                ["title"] = "Check existing diary and material eligibility",
                ["zone"] = "Port San d'Oria",
                ["where"] = "Before approaching Antreneau",
                ["text"] = "Known diary-gate defect: some prerequisite states leave the Diary repeating page 2. This bounded guide starts only with page 4 already read, The Medicine Woman and A Taste for Meat completed, San d’Oria fame level 8 or higher, one Moblin Hotrok already held, and access to the quest ??? in Uleguerand Range. It does not cover repairing the diary state, acquiring Hotrok or traversing the mountain. Do not proceed on the assumption that more prerequisite completion fixes a repeated page 2.",
                ["complete_when"] = "All stated prerequisites and route access satisfied."
            },
            {
                ["id"] = "step2",
                ["title"] = "Collect any pending Grilled Hare",
                ["zone"] = "Port San d'Oria",
                ["where"] = "Antreneau; x -71.465, y -5.497, z -41.081",
                ["text"] = "If A Taste for Meat is complete but Antreneau still owes its Grilled Hare, keep one free Inventory slot and finish that reward conversation. Its pending flag clears only after successful item delivery; a full bag leaves this gate active. Receive the item and speak again. If that handover was already completed, continue.",
                ["complete_when"] = "No pending Grilled Hare reward remains."
            },
            {
                ["id"] = "step3",
                ["title"] = "Accept the Hills request",
                ["zone"] = "Port San d'Oria",
                ["where"] = "Antreneau; x -71.465, y -5.497, z -41.081",
                ["text"] = "If the quest is already accepted, continue to step 4. Otherwise speak to Antreneau, finish the request scene, and verify Over the Hills and Far Away is accepted. Generic or prerequisite dialogue can appear first; speak again after clearing the pending reward above. The acceptance gate checks fame level 8 or higher, both prerequisite completions, Diary page 4 or later, and no pending Grilled Hare. Do not repeat the trade if the quest is already completed.",
                ["complete_when"] = "Quest accepted."
            },
            {
                ["id"] = "step4",
                ["title"] = "Trade one Hotrok at the quest question mark",
                ["zone"] = "Uleguerand Range",
                ["where"] = "??? (qm_moblin_hotrok); x -299.813, y -51.934, z -18.902",
                ["text"] = "At the indicated quest ???, trade one Moblin Hotrok by itself and finish the scene. Simply examining the ??? only gives a hint. CoP Louverance progress and companion titles change the dialogue branch, but the inspected normal trade gate requires only this accepted quest and Hotrok. This step assumes you can already reach the location; no safe climbing/sliding route is certified here.",
                ["complete_when"] = "Trade scene finished."
            },
            {
                ["id"] = "step5",
                ["title"] = "Verify map and completion rewards",
                ["zone"] = "Uleguerand Range",
                ["where"] = "At the same quest ???",
                ["text"] = "Verify Map of the Uleguerand Range, quest completion, Hotrok consumption and the gil/EXP result. The helper grants the map, adds 80 San d’Oria fame, awards 2,000 base gil multiplied by GIL_RATE and 2,000 base EXP multiplied by EXP_RATE, then completes the quest before confirming the trade. Rates may make a reward zero; live-server reward caps and engine failures are unverified. No return to Antreneau is required. No quest-specific level cap appears in this handler; the separate Belligerency system applies level 90 in this zone when its flag or gladiatorial writ condition is present.",
                ["complete_when"] = "Map and quest completion verified; Hotrok consumed and rewards checked."
            }
        }
    }
}
