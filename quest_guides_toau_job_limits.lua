-- Original limit-break routes; a journal entry never substitutes for cap or reward checks.
local rev='ed41f351f63b24e015059c5a58f1c29eb3f198ac'
local base='https://github.com/phoenixffxi/Phoenix/blob/'..rev..'/'
local function step(id,title,zone,zid,where,text,finish)return {id=id,title=title,zone=zone,zone_id=zid,where=where,text=text,complete_when=finish}end
local function source(path,arena,note)
 return {url=base..path,revision=rev,checked='2026-10-31',confidence='Pinned public live-branch quest, battlefield, era rules and placement reviewed; live deployment/gameplay untested.',note=note,additional_urls={base..arena,base..'scripts/globals/battlefield.lua',base..'modules/era/lua/globals/testimony_single_use.lua',base..'modules/era/lua/quests/ahturhgan/transformations.lua'}}
end
local warnings={'The fight is solo, with subjob disabled and a 10-minute limit. Prepare on the required main job; starting at level 66 is not a promise of an easy win.',
 'Presenting a testimony for the teleport does not wear it. Actual battlefield entry does; era rules can fully wear it after one entry. Replace a testimony the entrance says is torn.',
 'The level cap rises to 75 only if it was 70 at the successful ending. Check the actual cap separately; an Instant Warp scroll delivery failure does not itself prevent quest completion.',
 'Only fresh first-clear acceptance is mapped. Timers, testimony wear, teleport, entry, victory, ending, cap and reward checks remain manual.'}
return {
 ['128:40']={name='The Beast Within',category='Aht Urhgan',repeatable=false,minimum_level=66,
  prerequisites={'Transformations completed; Blue Mage main job at level 66 or higher.','For the 75-era route, wait until JST midnight after Transformations before Waoud’s offer. Do not use a one-minute retail timer.','A usable Blue Mage’s Testimony and preparations for a solo fight.'},
  requirements={{id=2331,name="Blue Mage's Testimony",count=1,required_until='enter'}},
  reward_summary='Master of Ambition title; level cap 75 if your cap was 70; an Instant Warp scroll is attempted.',warnings=warnings,
  source=source('scripts/quests/ahtUrhgan/BLU_LB_The_Beast_Within.lua','scripts/battlefields/Jade_Sepulcher/the_beast_within.lua',
   'Era Transformations sets Timer=JstMidnight;Waoud760 option0 begins only after Timer. Optional761 divination fee is not referenced by testimony path. ImperialWhitegate762 option0 setsProg1/teleports;arrival2finish setsProg2;763 handles returnteleport. Battlefield requiresProg2,BLU66+,testimony,solo/no-subjob/10min. ExactbattlefieldWin32001 triggers6;6 raises70to75,attemptswarpscroll thencompletes independently ofscrollsuccess.'),
  steps={
   step('wait','Clear the post-Transformations wait','Aht Urhgan Whitegate',50,'JST midnight boundary',
    'After finishing Transformations, wait until the next JST midnight for the era offer. Confirm Waoud actually offers this quest; no timer is started here from a historical completion flag.', 'Waoud’s offer is available after the required wait.'),
   step('accept','Accept Waoud’s challenge','Aht Urhgan Whitegate',50,'Waoud; x 65.616 / y -6 / z -78.222',
    'Speak to Waoud as Blue Mage at level 66+ and accept the challenge. Optional paid divination is not a prerequisite for the verified testimony route.', 'The Beast Within is active.'),
   step('testimony','Obtain a usable testimony','Preparation',nil,'Blue Mage’s Testimony in Inventory',
    'Obtain a Blue Mage’s Testimony; Mamool Ja Savant in Mamook is one source, with no guaranteed drop. A worn or torn copy may not admit you. Prepare your solo battle gear, spells and supplies before presenting it.', 'A usable Blue Mage’s Testimony is in Inventory.'),
   step('present','Present the testimony for transport','Aht Urhgan Whitegate',50,'Imperial Whitegate; x 154.296 / y -4.199 / z 0.030',
    'On Blue Mage at level 66+, trade only the testimony to the Imperial Whitegate and agree to the transport. Keep it for the battlefield entrance; this presentation does not consume or wear it.', 'The testimony presentation is finished and you have reached Jade Sepulcher.'),
   step('arrival','Finish the arrival scene','Jade Sepulcher',67,'Arrival point',
    'Finish the introductory scene after your first transport. This is required before the battle can be entered. Later return transports do not repeat this first-arrival stage.', 'The first Jade Sepulcher arrival scene has finished.'),
   step('enter','Enter The Beast Within','Jade Sepulcher',67,'Ornamental Door; x 300 / y -2.517 / z -199.999',
    'Trade only a usable Blue Mage’s Testimony to the Ornamental Door and choose The Beast Within. Entry wears the testimony; do not count possession of a worn copy as permission to retry.', 'You have entered The Beast Within battlefield.'),
   step('battle','Win the solo battle','Jade Sepulcher',67,'The Beast Within battlefield',
    'Defeat Raubahn under the battlefield rules. A loss or timeout is not victory; obtain another usable testimony if needed before retrying.', 'The Beast Within victory is recorded for your character.'),
   step('finish','Finish the winning exit and ending','Jade Sepulcher',67,'Battlefield exit and final scene',
    'Finish the victorious exit and the final quest scene. If your level cap was 70, it is raised to 75. Leave Inventory room for the attempted Instant Warp scroll, but do not mistake a missing scroll for an unfinished quest.', 'The winning exit and final quest scene have finished.'),
   step('complete','Verify quest and level cap','Jade Sepulcher',67,'Quest journal and character level limit',
    'Confirm The Beast Within is completed and verify the actual level cap. A cap already above 70 is not lowered by this quest. Check any scroll receipt separately.', 'Quest completion and the applicable level-cap result are confirmed.'),
  },
 },
 ['128:41']={name='Breaking the Bonds of Fate',category='Aht Urhgan',repeatable=false,minimum_level=66,
  prerequisites={'Against All Odds completed; Corsair main job at level 66 or higher.','A usable Corsair’s Testimony; access to the Arrapago Reef quest ??? and preparations for a solo fight.'},
  requirements={{id=2332,name="Corsair's Testimony",count=1,required_until='enter'}},
  reward_summary='Master of Chance title; level cap 75 if your cap was 70; an Instant Warp scroll is attempted.',warnings=warnings,
  source=source('scripts/quests/ahtUrhgan/COR_LB_Breaking_the_Bonds_of_Fate.lua','scripts/battlefields/Talacca_Cove/breaking_the_bonds_of_fate.lua',
   'Arrapagoqm6 event234 option0 begins afterAgainstAllOdds/COR66+. Testimony235 option0 setsProg1/teleports withoutconfirmTrade. Battlefield requiresProg1,COR66+,testimony,solo/no-subjob/10min. OnlymatchingbattlefieldWin at32001 raises70to75,attemptswarpscroll andcompletes. No additional returnNPC or separateending6 required.'),
  steps={
   step('accept','Accept the Corsair challenge','Arrapago Reef',54,'Quest ???; x 468.767 / y -12.292 / z 111.817',
    'After Against All Odds, examine this ??? as Corsair at level 66+ and accept the challenge. Confirm the active quest.', 'Breaking the Bonds of Fate is active.'),
   step('testimony','Obtain a usable testimony','Preparation',nil,'Corsair’s Testimony in Inventory',
    'Obtain a Corsair’s Testimony; Lamia Fatedealer in Caedarva Mire is one source, with no guaranteed drop. Replace a worn or torn copy rejected by the entrance. Prepare before using the transport.', 'A usable Corsair’s Testimony is in Inventory.'),
   step('present','Present the testimony for transport','Arrapago Reef',54,'Same quest ???',
    'On Corsair at level 66+, trade only the testimony to this ??? and agree to travel to Talacca Cove. Keep the item: this presentation does not consume or wear it.', 'The testimony presentation is finished and you have reached Talacca Cove.'),
   step('enter','Enter Breaking the Bonds of Fate','Talacca Cove',57,'Rock Slab; x -100 / y -9.399 / z -87',
    'Trade only a usable Corsair’s Testimony to the Rock Slab and choose Breaking the Bonds of Fate. The entry wears it. This fight permits only you and disables your subjob.', 'You have entered Breaking the Bonds of Fate battlefield.'),
   step('battle','Win the solo battle','Talacca Cove',57,'Breaking the Bonds of Fate battlefield',
    'Defeat Qultada within the battlefield rules and time limit. Loss or timeout does not complete the quest; obtain another usable testimony if needed before retrying.', 'Breaking the Bonds of Fate victory is recorded for your character.'),
   step('finish','Finish the victorious exit','Talacca Cove',57,'Battlefield exit',
    'Finish the winning exit. If your cap was 70, it is raised to 75, an Instant Warp scroll is attempted, and the quest completes. There is no extra return-to-NPC hand-in in this route.', 'The victorious exit has finished.'),
   step('complete','Verify quest and level cap','Talacca Cove',57,'Quest journal and character level limit',
    'Check completed quests and the actual level cap. A preexisting cap above 70 is not lowered. Check the scroll separately; failed scroll delivery does not by itself mean the quest failed.', 'Quest completion and the applicable level-cap result are confirmed.'),
  },
 },
}
