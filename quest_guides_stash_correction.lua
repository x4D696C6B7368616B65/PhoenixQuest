-- Reviewed data-only correction; preserve all stable checkpoints and unrelated fields.
return function(guides)
    local g=assert(guides['120:136'])
    local ids={"prepare","accept","leave-norg","first-drop","silver-door","open-silver-door","second-drop","storage-door","collect-statue","return-norg","turn-in"}
    assert(#g.steps==#ids, "Stash checkpoint layout changed")
    for i,id in ipairs(ids) do assert(g.steps[i].id==id,"Stash checkpoint ID changed") end
    assert(g["level_note"]=="Phoenix minimum and recommended solo level are not established by the cited quest page. Fame level 4 is not job level 4.", "Stash baseline field changed")
    g["level_note"]="Pinned quest implementation requires main job level 5 or higher and Norg fame level 4. A safe solo travel level is not established; the route crosses hostile areas."
    assert(g["prerequisites"][1]=="Norg fame level 4; confirm the quest is offered by Laisrean.", "Stash baseline field changed")
    g["prerequisites"][1]="Norg fame level 4 and main job level 5 or higher; confirm the quest is offered by Laisrean."
    assert(g["source"]["implementation_audit"]==nil, "Stash baseline field changed")
    g["source"]["implementation_audit"]={["checked"]="2026-10-22",["revision"]="21dff3a01128c1905fd794ae667429beeae30cb4",["scope"]="Acceptance level, silver-door trigger/trade and quest reward retry; earlier route/grid references retained, no live test.",["urls"]={"https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/outlands/The_Sahagins_Stash.lua","https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/zones/Sea_Serpent_Grotto/npcs/_4w5.lua"}}
    assert(g["steps"][5]["complete_when"]=="The door description has revealed the silver clue.", "Stash baseline field changed")
    g["steps"][5]["complete_when"]="You have examined the door once after the silver-shavings clue: seven outside examinations from a fresh state."
    assert(g["steps"][5]["hint"]=="Examine until the silver clue appears; then trade the coin.", "Stash baseline field changed")
    g["steps"][5]["hint"]="From outside, examine once more after the silver-shavings clue; then trade one Silver Beastcoin."
    assert(g["steps"][5]["text"]=="Find the door between the waterfalls at the far end of the southeastern cavern. Examine it repeatedly until its description mentions silver shavings or silver glitter around the indentation. Follow the displayed condition rather than counting examinations.", "Stash baseline field changed")
    g["steps"][5]["text"]="Find the door between the waterfalls at the far end of the southeastern cavern. From the outside, examine it seven times if you have not prepared this door before. The silver-shavings message occurs on the sixth examination: examine it once more before trading. Do not stop at the silver clue alone."
    assert(g["steps"][5]["warnings"][1]=="The source says about six examinations; this guide deliberately uses the observable silver condition, not a fixed count.", "Stash baseline field changed")
    g["steps"][5]["warnings"][1]="The silver-shavings clue occurs on examination six, one short of readiness. Examine once more from outside; the pinned handler accepts the coin only at count 7."
    assert(g["steps"][6]["text"]=="Trade one Silver Beastcoin to the revealed door and pass through into the Map 2 section. The trade opens access without consuming the coin. If it does not open, recheck the silver clue and the item you traded.", "Stash baseline field changed")
    g["steps"][6]["text"]="After the final examination, trade one Silver Beastcoin and cross promptly during the five-second opening into the Map 2 section. The coin is not consumed. If the door does not open, examine it once more from the outside and retry the correct coin; seeing silver shavings alone is one examination too early."
    assert(g["steps"][11]["text"]=="Speak to Laisrean again to finish the delivery and receive the Utsusemi: Ichi scroll. Check your in-game quest log for the completed entry.", "Stash baseline field changed")
    g["steps"][11]["text"]="Leave a free inventory slot, then speak to Laisrean again and finish the reward scene. Verify Utsusemi: Ichi actually arrived and check your quest log. The source removes the Sea Serpent Statue only after successful reward completion; full inventory or failed delivery preserves the accepted quest and statue, so make room and retry."
end
