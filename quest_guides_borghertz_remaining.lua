-- Original common route with explicit first-time/history branch; optional armor stays separate.
local revision='ed41f351f63b24e015059c5a58f1c29eb3f198ac'
local base='https://github.com/phoenixffxi/Phoenix/blob/'..revision..'/'
local specs={
 {key='104:46',suffix='Healing',job='WHM',previous='Prelude of Black and White',zone='Beadeaux',zone_id=147,keyid=1043,keyname='Beadeaux Coffer Key',reward='Healer’s Mitts'},
 {key='104:51',suffix='Shadowy',job='DRK',previous='Dark Puppet',zone='The Eldieme Necropolis',zone_id=195,keyid=1046,keyname='Eldieme Coffer Key',reward='Chaos Gauntlets'},
 {key='104:53',suffix='Harmonious',job='BRD',previous='The Requiem',zone='Castle Zvahl Baileys',zone_id=161,keyid=1048,keyname='Zvahl Coffer Key',reward='Choral Cuffs'},
 {key='104:54',suffix='Chasing',job='RNG',previous='Fire and Brimstone',zone='Garlaige Citadel',zone_id=200,keyid=1047,keyname='Garlaige Coffer Key',reward='Hunter’s Bracers'},
}
local function step(id,title,zone,zid,where,text,finish)
 return {id=id,title=title,zone=zone,zone_id=zid,where=where,text=text,complete_when=finish}
end
local guides={}
for _,q in ipairs(specs)do
 guides[q.key]={name="Borghertz's "..q.suffix..' Hands',category='Jeuno',repeatable=false,minimum_level=50,
  prerequisites={q.previous..' accepted OR completed; '..q.job..' main job at level 50 or higher.','No other Borghertz hands quest active. Keep the matching job through the opening conversation.'},
  requirements={{id=q.keyid,name=q.keyname,count=1,required_until='gauntlets'}},
  reward_summary=q.reward..'; 7 fame in each starting nation (base).',
  warnings={'The first-ever hands route has two extra conversations and a 1,000-gil payment. A previously completed hands quest skips those talks after Guslam; it does not grant your current gauntlets or flames.',
   'Coffers move between spawn locations. Use the correct zone’s Treasure Coffer, not a Treasure Chest. A key trade is not proof the delayed key-item grant finished.',
   'Optional job armor coffers are not required for these hands. They need this quest started or completed, matching main job and unrecorded reward eligibility. Keep Inventory room: eligibility may be recorded before the delayed item grant succeeds.',
   'Only fresh first-clear acceptance is mapped here. Payment, skipped branches, battle credit, key items, reward and final checks remain manual. This is not a normal repeatable quest.'},
  source={url=base..'scripts/quests/jeuno/Borghertzs_'..q.suffix..'_Hands.lua',revision=revision,checked='2026-10-31',confidence='Current public live-branch sources and actor data reviewed; server deployment and live gameplay not independently verified.',
   note='Factory requires prior AF quest not AVAILABLE (accepted is sufficient),matching job50+,no other hands active. First-ever versus prior-completed hands controls intermediaries. Old Gauntlets stage has no main-job condition; optional armor does. Torch credit requires Prog4; separate re-examine after death5 grants flames. Reward failure preserves progress and both key items. No numeric KI lookup or held enum used.',
   additional_urls={base..'scripts/quests/jeuno/helpers.lua',base..'scripts/globals/treasure.lua',base..'scripts/globals/npc_util.lua',base..'data/zones/upper_jeuno/npcs.yaml',base..'data/zones/lower_jeuno/npcs.yaml',base..'data/zones/port_jeuno/npcs.yaml',base..'data/zones/castle_zvahl_baileys/npcs.yaml'}},
  steps={
   step('accept','Accept the hands quest','Upper Jeuno',244,'Guslam; x -4.232 / y 1.299 / z 49.746',
    'Have '..q.previous..' accepted or completed. Speak to Guslam on '..q.job..' main job at level 50+ with no other hands quest active. Keep that job through the scene and check your active journal.',
    'This Borghertz hands quest is active.'),
   step('gauntlets','Obtain Old Gauntlets',q.zone,q.zone_id,'Treasure Coffer; variable spawn location',
    'Obtain one '..q.keyname..' and trade only that key to a Treasure Coffer in '..q.zone..'. Stand close, without Weakness, and wait if it is in use. After the delayed opening, verify Old Gauntlets in Key Items. This stage does not require staying on '..q.job..' after acceptance.',
    'Old Gauntlets is in Key Items.'),
   step('guslam','Show the gauntlets to Guslam','Upper Jeuno',244,'Guslam',
    'Return with Old Gauntlets and finish Guslam’s conversation. Your history of previously completed Borghertz quests determines the next branch.',
    'Guslam’s gauntlets conversation has finished.'),
   step('branch','Follow your first-time or later-hands branch','Jeuno',nil,'Deadly Minnow → Yin Pocanakhu, only on your first hands route',
    'First-ever hands quest: speak to Deadly Minnow in Upper Jeuno (x -1.501 / y 1.299 / z 36.031), then Yin Pocanakhu in Lower Jeuno (x 35.263 / y 4.118 / z -46.082). Carry 1,000 gil for Yin’s conversation payment; do not trade the gil. If you already completed another Borghertz hands quest, Guslam skips these two talks: proceed directly to the Port Jeuno box. Confirm the branch you actually followed; skipped talks are not performed actions.',
    'The required first-time conversations/payment are done, OR Guslam has placed this later-hands run on the direct-to-box branch.'),
   step('contract','Agree to bring Shadow Flames','Port Jeuno',246,'??? old box; x -52.733 / y 6.069 / z -6.593',
    'Examine the old box and accept Borghertz’s request for Shadow Flames. Finish the conversation before going to Castle Zvahl.',
    'Borghertz’s Shadow Flames request has been accepted.'),
   step('battle','Defeat Dark Spark','Castle Zvahl Baileys',161,'Torches near x 61.4 / y -26.2 / z 14–26',
    'With Old Gauntlets and the accepted request, prepare your group and examine a Torch to spawn Dark Spark. If it is already present, wait rather than assuming another spawn succeeded. Defeat it with credit for your own current hands request.',
    'Dark Spark defeat credit is recorded for this hands request.'),
   step('flames','Examine a Torch again','Castle Zvahl Baileys',161,'Same Torch area',
    'After the credited defeat, examine a Torch again to receive Shadow Flames. Confirm the key item before returning to Jeuno; defeat alone does not grant it.',
    'Shadow Flames is in Key Items.'),
   step('reward','Receive your hands armor','Port Jeuno',246,'Same old box',
    'Make Inventory room, return with Old Gauntlets and Shadow Flames, and examine the box. Finish the reward scene and verify '..q.reward..'. A failed item grant keeps this quest ready: free space and try the box again.',
    q.reward..' has been received.'),
   step('complete','Check completion and key-item cleanup','Port Jeuno',246,'Quest journal and Key Items',
    'Confirm this hands quest is completed and both Old Gauntlets and Shadow Flames are gone. Do not use historical completion as proof of current armor ownership or of the first-time-only talks.',
    'Quest completion and both key-item removals are confirmed.'),
  },
 }
end
return guides
