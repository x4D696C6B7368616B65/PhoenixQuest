return {
    ["80:20"] = {
        ["required_reward_tail"] = {
            steps = {"step7"}, pending_key_item = 155,
            pending_note = "Redeem your Scroll of Treasure, then confirm the gil result in Options.",
            unknown_note = "Confirm the reward result in Options. A missing scroll does not prove payment.",
            blocked_note = "Reward delivery blocked. No verified retry; review the route notes in Help."
        },
        ["name"] = "To Cure a Cough",
        ["category"] = "San d'Oria",
        ["repeatable"] = false,
        ["reward_summary"] = "A Moss Kind Person title, 30 San d’Oria fame, then 3,000 base gil via the treasure signpost (server GIL_RATE applies)",
        ["prerequisites"] = {
            "If both The Medicine Woman and A Squire’s Test II are still available, read and finish Diary pages 1–3 before starting either. Then complete The Medicine Woman for Nenne’s opening.",
            "To start Cough with Amaura, finish Diary page 3 first. If Cough is already accepted, skip the Diary gate and resume at the first unfinished checkpoint.",
            "If the quest is already completed, this guide covers only redeeming a still-held Scroll of Treasure at step 7; do not restart the quest",
            "Access to Southern San d’Oria, Davoi and East Ronfaure"
        },
        ["warnings"] = {
            "Read Diary page 3 early, while The Medicine Woman and A Squire’s Test II are both available. If the Diary repeats page 2 after either quest has started and Cough is not already accepted, the checked scripts have no unblocking route. More fame and more clicks are not proven fixes.",
            "Nenne’s introductory scene does not accept the quest and need not be repeated once seen. Verify acceptance with Amaura before traveling to Davoi.",
            "Resume according to the key item you already hold: Cough Medicine goes to Nenne at step 6; otherwise Thyme Moss goes to Amaura at step 5. If accepted with neither, continue at step 4.",
            "Quest completion and gil collection are separate. Returning medicine grants Scroll of Treasure; redeem it at the correct East Ronfaure signpost even if the journal already says completed.",
            "The signpost consumes the scroll before calling the gil helper. Check the rate-scaled credit; live-server reward limits and engine failures were not validated."
        },
        ["source"] = {
            ["url"] = "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Southern_San_dOria/npcs/Diary.lua",
            ["revision"] = "21dff3a01128c1905fd794ae667429beeae30cb4",
            ["checked"] = "2026-11-30",
            ["confidence"] = "Independently qualified bounded normal/resume route with a prevention path from published pinned and live-branch Diary code. The prerequisite-progress stall remains open; no live-server validation.",
            ["additional_urls"] = {
                "https://github.com/phoenixffxi/Phoenix/blob/live/scripts/zones/Southern_San_dOria/npcs/Diary.lua",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Southern_San_dOria/npcs/Nenne.lua",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Southern_San_dOria/npcs/Amaura.lua",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Davoi/npcs/qm1.lua",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/East_Ronfaure/npcs/Signpost.lua",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/sandoria/The_Medicine_Woman.lua",
                "https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/globals/npc_util.lua"
            },
            ["module_audit_status"] = "229 init-eligible Lua modules plus 3 loader/init support files rehashed against the pinned tree and rescanned. Actual gil-audit wrapper and interaction dispatcher tested. Davoi zone overlay changes miscellaneous zone flags; no relevant quest NPC overlay found. This does not prove deployed settings or native-engine behavior."
        },
        ["steps"] = {
            {
                ["id"] = "step1",
                ["title"] = "Read page 3 early or resume",
                ["zone"] = "Southern San d'Oria",
                ["where"] = "Before proceeding; Diary reference: x -73.342, y -12.800, z 65.732",
                ["text"] = "New character: if The Medicine Woman and A Squire’s Test II are both available, examine the Diary and finish the reading scene for each of pages 1, 2 and 3 before accepting either quest. After page 3 is saved, complete The Medicine Woman if needed for Nenne’s opening. There is no need to complete A Squire’s Test II on this early route.\nAlready read page 3? Continue to Nenne and Amaura. If page 2 keeps repeating and Cough still is not accepted, stop: even finishing both prerequisite quests does not unlock page 3 on that branch.\nAlready accepted? Skip to step 6 with Cough Medicine, step 5 with Thyme Moss, or step 4 with neither. Already completed? Go straight to step 7 only if you still have Scroll of Treasure. A missing scroll does not prove the payout.",
                ["complete_when"] = "Diary page 3 finished for a new start, or resume point identified from your accepted quest or unredeemed Scroll of Treasure."
            },
            {
                ["id"] = "step2",
                ["title"] = "Hear Nenne’s request",
                ["zone"] = "Southern San d'Oria",
                ["where"] = "Nenne; x -114.575, y -6.949, z 105.181",
                ["text"] = "For a quest not yet accepted, speak to Nenne and hear her request if you have not already done so. This introduction does not accept the quest. If you already heard it and she now gives ordinary dialogue, continue to Amaura rather than waiting for the introduction to repeat. Already accepted quests resume at the checkpoint identified in step 1.",
                ["complete_when"] = "Nenne introduction finished, or Cough already accepted."
            },
            {
                ["id"] = "step3",
                ["title"] = "Accept with Amaura",
                ["zone"] = "Southern San d'Oria",
                ["where"] = "Amaura; x -84.367, y -6.949, z 91.148",
                ["text"] = "If the quest is already accepted, skip this acceptance conversation and resume at the checkpoint identified in step 1. Otherwise speak to Amaura about the thyme moss, finish the scene, and verify To Cure a Cough is accepted. Generic dialogue can appear first through the interaction dispatcher; speak again if your eligibility is already satisfied. If stuck at the page 2 gate above, extra conversations do not establish a recovery route.",
                ["complete_when"] = "To Cure a Cough accepted."
            },
            {
                ["id"] = "step4",
                ["title"] = "Collect Thyme Moss",
                ["zone"] = "Davoi",
                ["where"] = "??? (qm1); x -115.830, y -0.427, z -184.289",
                ["text"] = "Skip to step 6 if Cough Medicine is already held; otherwise skip to step 5 if Thyme Moss is already held. With Cough accepted and neither key item held, travel to the indicated ??? and examine it to receive Thyme Moss. No item trade is required. Verify the key item before returning. This guide assumes you can reach the location safely; it does not establish a combat-free travel route.",
                ["complete_when"] = "Thyme Moss held, or the later Cough Medicine stage already reached."
            },
            {
                ["id"] = "step5",
                ["title"] = "Obtain the cough medicine",
                ["zone"] = "Southern San d'Oria",
                ["where"] = "Amaura; x -84.367, y -6.949, z 91.148",
                ["text"] = "If Cough Medicine is already held, continue directly to Nenne at step 6. Otherwise speak to Amaura with Thyme Moss and finish her medicine scene. She removes the moss and grants Cough Medicine. Speak again if generic dialogue appears first, then verify the medicine.",
                ["complete_when"] = "Cough Medicine held, either previously obtained or newly prepared."
            },
            {
                ["id"] = "step6",
                ["title"] = "Deliver medicine and receive the treasure scroll",
                ["zone"] = "Southern San d'Oria",
                ["where"] = "Nenne; x -114.575, y -6.949, z 105.181",
                ["text"] = "Speak to Nenne with Cough Medicine and finish the scene. She grants the A Moss Kind Person title, removes the medicine, grants Scroll of Treasure, adds 30 San d’Oria fame, and completes Cough. If that delivery was already completed and the scroll is held, continue directly to step 7. The gil is collected separately; do not stop solely because the quest log says completed.",
                ["complete_when"] = "Cough complete and Scroll of Treasure key item received."
            },
            {
                ["id"] = "step7",
                ["title"] = "Collect the treasure reward",
                ["zone"] = "East Ronfaure",
                ["where"] = "Signpost; x 257.640, y -45.518, z 213.706",
                ["text"] = "Examine this specific signpost with Scroll of Treasure and finish the treasure scene, including when Cough already appears completed in the journal. Other signposts do not give this reward. The source removes the scroll before calling the gil helper for 3,000 base gil multiplied by the server GIL_RATE. Check the resulting credit against that rate, which can make it zero; live-server caps and engine failures are unverified. Ordinary later visits without the scroll do not pay again.",
                ["complete_when"] = "Scroll redeemed and rate-scaled gil result checked."
            }
        }
    }
}
