-- Original bounded route from pinned Phoenix handlers and runtime actor tables.
local base='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/'
return {
 ['104:59']={
  name='Axe the Competition',category='Jeuno',repeatable=false,minimum_level=71,
  prerequisites={'Level 71+ on a job that can equip Pick of Trials; base Axe skill 240+.','No Weapon Training Guide from another weapon trial when starting.'},
  reward_summary='Decimation weapon skill; 7 fame in each starting nation (base).',
  warnings={'Leave an Inventory slot for Pick of Trials. A failed initial grant is not acceptance; the opening offer is limited to once per zone.','The map and Annals key items are shared with other weapon trials, not proof of this axe trial’s trades or battle.','After qualifying Yallery Brown credit, examine the same ??? again before leaving. Do not assume kill credit persists across travel or disconnects.','The initial job/skill check is separate from battle readiness. Arrange help for Yallery Brown as needed.'},
  source={url=base..'scripts/quests/jeuno/Axe_the_Competition.lua',revision='21dff3a01128c1905fd794ae667429beeae30cb4',checked='2026-10-30',confidence='Pinned handler, equipment, NPC placement and mob table reviewed; not live verified.',
   note='Offer requires canEquipItem(Pick of Trials,true),base Axe skill240 and no Weapon Training Guide. Event12 option1 begins only after item already owned or grant succeeds. Trade checks300stored points; event13 consumes. Death sets local killed_wsnm only while holding map; next qm9 trigger grants Annals. Final17 completes before three key-item removals and Decimation unlock. Cancellation/replacement are optional branches; acceptance and the final completed-journal check are mapped; the journal does not prove Decimation or earlier individual actions.',
   additional_urls={base..'scripts/enum/item.lua',base..'sql/item_equipment.sql',base..'sql/item_weapon.sql',base..'data/zones/upper_jeuno/npcs.yaml',base..'data/zones/temple_of_uggalepih/npcs.yaml',base..'data/zones/temple_of_uggalepih/mobs.yaml',base..'scripts/globals/npc_util.lua',base..'src/map/entities/char_entity.cpp',base..'settings/default/map.lua'}},
  steps={
   {id='accept',title='Accept Brutus’s axe trial',zone='Upper Jeuno',zone_id=244,where='Brutus; x -57.023 / y 8.199 / z 97.519',
    text='With a free Inventory slot and the required job/skill, speak to Brutus and accept his trial. Check Pick of Trials, Weapon Training Guide and the active quest. If the weapon grant fails, do not mark acceptance.',complete_when='Axe the Competition is active.'},
   {id='train',title='Train Pick of Trials',zone='Training area',where='Your Pick of Trials',
    text='Use axe weaponskills and close skillchains on enemies above Too Weak with Pick of Trials in your main hand. Build 300 trial points on that pick; point rates are configured, so no fixed number of attacks is promised. Brutus checks the points stored on the traded weapon: an unfinished response means more training is needed. If you lose the weapon before handing it in, ask Brutus for a replacement with Inventory room. Do not choose cancellation unless you intend to abandon this trial.',complete_when='Pick of Trials has reached 300 stored trial points.'},
   {id='trade',title='Hand in the trained pick',zone='Upper Jeuno',zone_id=244,where='Brutus',
    text='Trade only the trained Pick of Trials to Brutus and finish the successful conversation. Confirm the weapon is taken and Map to the Annals of Truth is in Key Items.',complete_when='The trained pick has been consumed and Map to the Annals of Truth received.'},
   {id='battle',title='Defeat Yallery Brown',zone='Temple of Uggalepih',zone_id=159,where='???; x 218.242 / y -8.107 / z 205.827',
    text='Reach this ??? with Map to the Annals of Truth and without Annals of Truth. Prepare your group, examine it to spawn Yallery Brown, and obtain qualifying defeat credit while holding the map. If the NM is already active, do not assume a new spawn succeeded.',complete_when='You have qualifying Yallery Brown defeat credit for the next examination.'},
   {id='annals',title='Examine the ??? again',zone='Temple of Uggalepih',zone_id=159,where='Same quest ???',
    text='After the credited defeat, examine the same ??? again to receive Annals of Truth. Confirm the key item before leaving.',complete_when='Annals of Truth is in Key Items.'},
   {id='unlock',title='Learn Decimation',zone='Upper Jeuno',zone_id=244,where='Brutus',
    text='Return with Annals of Truth and finish Brutus’s final conversation. The three trial key items are removed and Decimation is learned. Verify the weapon-skill unlock separately from the journal.',complete_when='Decimation has been learned.'},
   {id='complete',title='Confirm quest completion',zone='Upper Jeuno',zone_id=244,where='In-game quest journal',
    text='Confirm Axe the Competition is in completed quests. This does not replace checking Decimation or prove the earlier individual actions.',complete_when='Axe the Competition is listed as completed.'},
  },
 },
}
