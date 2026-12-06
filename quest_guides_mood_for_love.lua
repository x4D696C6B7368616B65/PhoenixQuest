-- Source-qualified route; preparation and reward checks remain manual.
return {
    ["104:69"]={
        ["name"]="In the Mood for Love",
        ["category"]="Jeuno",
        ["repeatable"]=false,
        ["prerequisites"]={
            "Progress Chains of Promathia beyond A Vessel Without a Captain.",
        },
        ["reward_summary"]="Base 4,800 gil (server rate applies); Pick-up Artist title; starting-nation fame.",
        ["requirements"]={
            {
                ["id"]=1666,
                ["name"]="Chameleon Diamond",
                ["count"]=1,
                ["required_until"]="complete",
            },
        },
        ["warnings"]={
            "Journal confirmation does not confirm payment, your current title, or the diamond exchange.",
        },
        ["source"]={
            ["url"]="https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/jeuno/In_the_Mood_for_Love.lua",
            ["revision"]="21dff3a01128c1905fd794ae667429beeae30cb4",
            ["checked"]="2026-10-23",
            ["confidence"]="Pinned quest callbacks and acquisition sources; not live verified",
            ["note"]="Optional: after completion, speak to Matoaka in Lower Jeuno for an additional scene.",
        },
        ["steps"]={
            {
                ["id"]="prerequisite",
                ["title"]="Progress Chains of Promathia",
                ["text"]="Progress Chains of Promathia beyond A Vessel Without a Captain before asking Odasel for this errand.",
                ["where"]="Odasel",
                ["zone"]="Lower Jeuno",
                ["zone_id"]=245,
                ["complete_when"]="Mission progress checked manually.",
            },
            {
                ["id"]="accept",
                ["title"]="Speak to Odasel",
                ["text"]="Speak to Odasel in Lower Jeuno and finish his offer.",
                ["where"]="Odasel",
                ["zone"]="Lower Jeuno",
                ["zone_id"]=245,
                ["complete_when"]="Quest appears in your accepted quest journal.",
            },
            {
                ["id"]="collect_diamond",
                ["title"]="Obtain one Chameleon Diamond",
                ["text"]="Obtain one Chameleon Diamond. Gigas Bravers in Lufaise Meadows can drop it; the drop is uncommon and not guaranteed.",
                ["where"]="Gigas Braver",
                ["zone"]="Lufaise Meadows",
                ["zone_id"]=24,
                ["complete_when"]="One Chameleon Diamond prepared for Odasel.",
            },
            {
                ["id"]="complete",
                ["title"]="Return to Odasel",
                ["text"]="Trade exactly one Chameleon Diamond to Odasel, with no other items or gil, and finish the scene.",
                ["where"]="Odasel",
                ["zone"]="Lower Jeuno",
                ["zone_id"]=245,
                ["complete_when"]="Quest appears in your completed quest journal.",
            },
            {
                ["id"]="reward_check",
                ["title"]="Check the exchange and rewards",
                ["text"]="Check the gil payment, Pick-up Artist title, and that the diamond exchange finished. Optional: speak to Matoaka in Lower Jeuno for an additional scene.",
                ["where"]="Odasel",
                ["zone"]="Lower Jeuno",
                ["zone_id"]=245,
                ["complete_when"]="Payment, title and diamond exchange checked manually.",
            },
        },
    },
}
