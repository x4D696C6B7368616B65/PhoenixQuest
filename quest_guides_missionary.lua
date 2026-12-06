-- Isolated research proposal; changed user baseline reconciliation pending.
return {
    ["112:103"] = {
        ["name"] = "Missionary Moblin",
        ["category"] = "Other Areas",
        ["repeatable"] = false,
        ["reward_summary"] = "4,000 base gil, multiplied by the server GIL_RATE setting",
        ["prerequisites"] = {
            "Access to Oldton Movalpolos and its CoP-content NPC Koblakiq",
            "One Soiled Letter",
            "Accept Koblakiq’s request before turning in the letter",
        },
        ["warnings"] = {
            "Pinned-source/mocked-handler research only; live navigation and changed-project reconciliation remain unverified.",
            "NPC data places Koblakiq at y22.834; the quest comment says y21.834. This guide uses the actual NPC record.",
            "After completing, change zones before trying to start For the Birds. That follow-on is not certified by this standalone guide.",
            "The source reward is 4,000 gil before GIL_RATE, whose shipped default is1.000. No item-reward inventory slot is required by this gil-only completion.",
        },
        ["source"] = {
            ["url"] = "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/otherAreas/Missionary_Moblin.lua",
            ["revision"] = "21dff3a01128c1905fd794ae667429beeae30cb4",
            ["checked"] = "2026-10-22",
            ["confidence"] = "32 actual quest/helper and next-quest gate assertions with mocked engine; source data checked; independent review and changed-project reconciliation pending",
            ["additional_urls"] = {
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/oldton_movalpolos/npcs.yaml",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/davoi/mobs.yaml",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/data/zones/davoi/regions.yaml",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/globals/player.lua",
            },
            ["module_audit_status"] = "232 Lua/loader records rehashed; one related Better Demon timer override, no Missionary override. Relevant Davoi/Oldton YAML overlays checked.",
        },
        ["steps"] = {
            {
                ["id"] = "step1",
                ["title"] = "Obtain a Soiled Letter",
                ["zone"] = "Davoi",
                ["where"] = "Orcish Footsoldier example spawn region n_108: x-29 to-9, z-69 to-47",
                ["text"] = "One verified drop source is the level 44–47 Orcish Footsoldier in Davoi. A checked spawn uses the listed region bounds; these are a polygon’s bounds rather than a fixed monster point. The loot table lists Soiled Letter as uncommon, so keep farming until you actually obtain one. No specific kill count or personal drop is guaranteed.",
                ["complete_when"] = "One Soiled Letter held.",
            },
            {
                ["id"] = "step2",
                ["title"] = "Accept Koblakiq’s request",
                ["zone"] = "Oldton Movalpolos",
                ["where"] = "Koblakiq; x-64.851, y22.834, z-117.521",
                ["text"] = "Speak to Koblakiq and accept the initial request with option 1. Verify the quest is accepted before trading; the letter trade handler is available only during accepted status.",
                ["complete_when"] = "Missionary Moblin accepted.",
            },
            {
                ["id"] = "step3",
                ["title"] = "Turn in the letter",
                ["zone"] = "Oldton Movalpolos",
                ["where"] = "Koblakiq",
                ["text"] = "Trade one Soiled Letter and finish the handover scene. The handler confirms only the letter; avoid adding unrelated items. Completion awards 4,000 base gil, scaled by the server GIL_RATE setting, and consumes the confirmed letter. Because this is a gil-only reward, a full Inventory does not block the source completion helper.",
                ["complete_when"] = "Quest complete and gil reward received.",
            },
            {
                ["id"] = "step4",
                ["title"] = "Change zones before the next quest",
                ["zone"] = "Oldton Movalpolos",
                ["where"] = "Leave Oldton Movalpolos, then return to Koblakiq",
                ["text"] = "Completion sets a must-zone flag. The immediate completed dialogue does not start For the Birds. Enter a different zone, then return; the shared player zone-in logic clears the old-zone flag, satisfying that specific prerequisite. This is a boundary note only: For the Birds still requires its own qualified walkthrough.",
                ["complete_when"] = "Must-zone boundary cleared if proceeding to the next quest.",
            },
        },
    },
}
