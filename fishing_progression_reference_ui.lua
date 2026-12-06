-- Static reference roadmap only; no quest detection, timers or completion writes.
-- Pinned reference: Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4
-- scripts/zones/Rabao/npcs/Irmilant.lua; scripts/quests/otherAreas/Inside_the_Belly.lua.
local M={}
function M.draw(i,ctx)
 if not i.CollapsingHeader('Lu Shang & Ebisu • reference roadmap')then return end
 i.TextWrapped('Lu Shang: deliver 10,000 Moat Carp / Forest Carp to your chosen brother in Port San d’Oria. Your existing goal tracks the combined personal total.')
 if i.CollapsingHeader('Lu Shang repair options##fishingroadmap')then
  i.TextWrapped('Craft route: inspect the Woodworking repair recipe in Fishing preparation.')
  i.TextWrapped('NPC route: take the broken rod to Irmilant in Rabao → accept the repair request → bring Ancient Lumber + broken Lu Shang rod + Light Crystal.')
  i.TextWrapped('The NPC route is separate from crafting; its pinned handler does not check Woodworking skill.')
 end
 if i.CollapsingHeader('Ebisu route##fishingroadmap')then
  i.TextWrapped('Serpent Rumors key item → speak to Irmilant in Rabao → obtain Saber Shoot and Opal Silk → bring both to Irmilant → return after the next Conquest tally.')
  i.TextWrapped('Inside the Belly: Zaldon can yield Opal Silk from Lik and Saber Shoot from Gugrusaurus. Prerequisites apply; neither prize is guaranteed.')
  i.TextWrapped('The wait is a Conquest tally, not midnight. This roadmap does not start a timer or confirm quest readiness.')
 end
 i.TextWrapped('Pinned source reference; deployment settings and current NPC requirements may differ. Check the existing quest and guild-reward guides for prerequisites.')
end
return M
