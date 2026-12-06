-- Utility summaries are limited to the linked canonical recipe catalog.
-- Examples are exact recipe keys, validated against key_item and guild craft.
-- This does not certify server availability or replace skill/ingredient requirements.
local M={entries={
 ["fishing:ki:frog_fishing"]={id=1976,purpose="Fishing technique; Phoenix effect not yet verified.",examples={}},
 ["fishing:ki:serpent_rumors"]={id=1977,purpose="Fishing reference; Phoenix effect not yet verified.",examples={}},
 ["fishing:ki:mooching"]={id=1978,purpose="Fishing technique; Phoenix effect not yet verified.",examples={}},
 ["woodworking:ki:wood_purification"]={id=1984,purpose="Unlocks special purified lumber recipes.",examples={"craft:19","craft:511"}},
 ["woodworking:ki:wood_ensorcellment"]={id=1985,purpose="Unlocks enchanted wood and equipment recipes.",examples={"craft:528","craft:551"}},
 ["woodworking:ki:lumberjack"]={id=1986,purpose="Unlocks batch lumber recipes.",examples={"craft:3","craft:7"}},
 ["woodworking:ki:boltmaker"]={id=1987,purpose="Unlocks batch bolt recipes.",examples={"craft:523","craft:526"}},
 ["smithing:ki:metal_purification"]={id=1992,purpose="Unlocks special purified metal ingot recipes.",examples={"craft:10520","craft:10521"}},
 ["smithing:ki:metal_ensorcellment"]={id=1993,purpose="Unlocks enchanted metal equipment and core recipes.",examples={"craft:11020","craft:11553"}},
 ["smithing:ki:chainwork"]={id=1994,purpose="Unlocks batch chain recipes and related metalwork.",examples={"craft:11037","craft:13017"}},
 ["smithing:ki:sheeting"]={id=1995,purpose="Unlocks batch metal sheet recipes.",examples={"craft:10009","craft:11008"}},
 ["goldsmithing:ki:gold_purification"]={id=2000,purpose="Unlocks special purified precious-metal recipes.",examples={"craft:20536","craft:21543"}},
 ["goldsmithing:ki:gold_ensorcellment"]={id=2001,purpose="Unlocks enchanted gem, metal and equipment recipes.",examples={"craft:20516","craft:20523"}},
 ["goldsmithing:ki:chainwork"]={id=1994,purpose="Unlocks batch chain recipes and related metalwork.",examples={"craft:20517","craft:20526"}},
 ["goldsmithing:ki:sheeting"]={id=1995,purpose="Unlocks batch metal sheet recipes.",examples={"craft:20017","craft:20502"}},
 ["goldsmithing:ki:clockmaking"]={id=2002,purpose="Unlocks clockwork component and automaton attachment recipes.",examples={"craft:22013","craft:22034"}},
 ["clothcraft:ki:cloth_purification"]={id=2008,purpose="Unlocks special purified thread, cloth and equipment recipes.",examples={"craft:30509","craft:31009"}},
 ["clothcraft:ki:cloth_ensorcellment"]={id=2009,purpose="Unlocks enchanted cloth and equipment recipes.",examples={"craft:30508","craft:30537"}},
 ["clothcraft:ki:spinning"]={id=2010,purpose="Unlocks batch thread recipes.",examples={"craft:30005","craft:30502"}},
 ["clothcraft:ki:fletching"]={id=2011,purpose="Unlocks batch arrow-fletching recipes.",examples={"craft:30003","craft:31013"}},
 ["leathercraft:ki:leather_purification"]={id=2016,purpose="Unlocks special purified leather and equipment recipes.",examples={"craft:40006","craft:40007"}},
 ["leathercraft:ki:leather_ensorcellment"]={id=2017,purpose="Unlocks enchanted hide, leather and equipment recipes.",examples={"craft:40525","craft:41004"}},
 ["leathercraft:ki:tanning"]={id=2018,purpose="Unlocks batch leather recipes.",examples={"craft:40002","craft:41002"}},
 ["bonecraft:ki:bone_purification"]={id=2024,purpose="Unlocks special purified bone, shell and scale recipes.",examples={"craft:50507","craft:51010"}},
 ["bonecraft:ki:bone_ensorcellment"]={id=2025,purpose="Unlocks enchanted bone, shell and equipment recipes.",examples={"craft:50002","craft:50010"}},
 ["bonecraft:ki:filing"]={id=2026,purpose="Unlocks batch arrowhead recipes.",examples={"craft:50011","craft:51505"}},
 ["alchemy:ki:anima_synthesis"]={id=2032,purpose="Unlocks anima synthesis recipes.",examples={"craft:63529","craft:63530"}},
 ["alchemy:ki:alchemic_purification"]={id=2033,purpose="Unlocks Hallowed Water synthesis.",examples={"craft:62503"}},
 ["alchemy:ki:alchemic_ensorcellment"]={id=2034,purpose="Unlocks enchanted alchemy material and equipment recipes.",examples={"craft:60026","craft:61016"}},
 ["alchemy:ki:trituration"]={id=2035,purpose="Unlocks batch alchemy recipes.",examples={"craft:60006","craft:60015"}},
 ["alchemy:ki:concoction"]={id=2036,purpose="Unlocks potion and ether drop recipes.",examples={"craft:61536","craft:62057"}},
 ["alchemy:ki:iatrochemistry"]={id=2037,purpose="Unlocks automaton attachment and Plasma Oil recipes.",examples={"craft:61534","craft:62022"}},
 ["cooking:ki:raw_fish_handling"]={id=2040,purpose="Unlocks sushi recipes that require Raw Fish Handling.",examples={"craft:74024","craft:73060"}},
 ["cooking:ki:noodle_kneading"]={id=2041,purpose="Unlocks noodle and pasta recipes that require this KI.",examples={"craft:71006","craft:71540"}},
 ["cooking:ki:patissier"]={id=2042,purpose="Unlocks special cake and dessert recipes (patisserie).",examples={"craft:74032","craft:72026"}},
 ["cooking:ki:stewpot_mastery"]={id=2043,purpose="Unlocks stewpot recipes.",examples={"craft:73003","craft:73501"}},
}}
function M.get(reward)
 if type(reward)~='table' or reward.kind~='ki' then return nil end
 local info=M.entries[reward.key]
 if not info or info.id~=reward.id then return nil end
 local examples={}
 if #info.examples>0 then
  local recipes=require('recipes')
  local craft=require('guild_rewards_data').crafts[reward.guild+1]
  for _,key in ipairs(info.examples)do
   local recipe=recipes[key]
   if recipe and recipe.key_item==reward.id and recipe.craft==craft then
    examples[#examples+1]={key=key,name=recipe.name}
   end
  end
 end
 return {purpose=info.purpose,examples=examples,note=reward.guild==0 and 'Phoenix fishing effect not verified.' or 'Catalog examples; server availability unverified.'}
end
return M
