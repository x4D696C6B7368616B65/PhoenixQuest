-- Additive cosmetic milestones from the existing observed Cooking failure total.
-- This catalog never records failures, awards XP, or reconstructs history.
local M={palettes={}}
local rows={
 {5,'Slightly Overdone',{.94,.65,.36}},
 {10,'Smoke Alarm Sommelier',{.92,.73,.42}},
 {20,'Crispy Around the Edges',{.94,.50,.33}},
 {35,'Recipe for Disaster',{.90,.43,.48}},
 {50,'Burnt Offering',{.94,.38,.26}},
 {75,'Whisk Management',{.77,.67,.92}},
 {100,'Charcoal Connoisseur',{.70,.74,.82}},
 {150,'Seasoned in Failure',{.72,.83,.45}},
 {200,'The Pan Strikes Back',{.48,.79,.89}},
 {300,'Flambe Without Permission',{1,.61,.25}},
 {400,'Michelin Impossible: Well Done',{.95,.62,.76}},
 {500,'Executive Wreck Chef',{.82,.55,.94}},
 {750,'Master of the Smokehouse',{.65,.72,.91}},
 {1000,'Culinary Catastrophe',{1,.43,.39}},
 {1500,'The Unbreakable Whisk',{.43,.85,.76}},
 {2000,'Ashes to Appetizers',{.94,.74,.50}},
 {3000,'Keeper of the Eternal Simmer',{.60,.64,.96}},
 {4000,'Banquet of Second Chances',{.88,.57,.81}},
 {5000,'Lord of the Scorched Skillet',{1,.70,.31}},
 {7500,'Grandmaster of Plan B',{.49,.83,.96}},
 {10000,'Phoenix of the Pantry',{1,.50,.63}},
 {15000,'The Last Chef Standing',{.74,.88,.53}},
 {25000,'Legend of the Burnt Banquet',{.86,.71,1}},
 {50000,'Still Cooking',{1,.87,.63}},
}
M.record={status='active',enabled=true,unit='observed Cooking failures',existing_maximum=1,
 goal_visibility='discovered',additions={}}
for n,row in ipairs(rows)do
 M.record.additions[n]={id='legendary:synth_kitchen:'..row[1],threshold=row[1],title=row[2],enabled=true}
 M.palettes[n+1]={row[3][1],row[3][2],row[3][3],1}
end
return M
