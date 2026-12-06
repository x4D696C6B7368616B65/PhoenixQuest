-- Conservative extension bounded by the player's recorded 19-region observation.
-- The all-era bundled map is not proof of this server's deployed destinations.
local M={record={status='active',enabled=true,unit='unique known regions observed',existing_maximum=15,goal_visibility='discovered',additions={}},palettes={},combo_words={prefix={},noun={}}}
local rows={
 {16,'Borderless Wanderer',{.40,.83,.72},'Borderless','Wanderer'},
 {17,'Realm Rambler',{.49,.69,.96},'Far-Ranging','Wayfarer'},
 {18,'Horizon Collector',{.88,.58,.94},'Horizon','Collector'},
 {19,'Atlas Adventurer',{.98,.78,.38},'Atlas','Adventurer'},
}
for i,row in ipairs(rows)do
 M.record.additions[i]={id='legendary:regionvisitor:'..row[1],threshold=row[1],title=row[2],enabled=true}
 M.palettes[i+5]=row[3];M.combo_words.prefix[i]=row[4];M.combo_words.noun[i]=row[5]
end
return M
