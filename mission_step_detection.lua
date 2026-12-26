-- Bounded, passive mission evidence from fresh owner-bound journal/KI state.
-- Source: Phoenix 21dff3a01128c1905fd794ae667429beeae30cb4,
-- scripts/missions/cop/1_1_The_Rites_of_Life.lua, finish39 and finish207.
-- Hidden Mission[6][110]Status is NOT in 0x056. A current110 journal proves
-- the tower milestone on the reviewed ordinary route, not the Jeuno substage.
local Steps=require('mission_steps')
local M={rules={}}
-- Exact preparation snapshots, not continuing KI ownership or scene completion.
M.rules['toau-43-mirror-owned-at-offer']={key='toau:43',steps={'mirror'},
    reason='Naja’s exact current Nashmeira’s Plea reminder confirms the Mythril Mirror was held when she offered it. This confirms that preparation only, not a replacement award, the offered conversation finishing, travel, battle, or continued possession afterward.'}
M.rules['toau-33-coin-owned-at-offer']={key='toau:33',steps={'coin'},
    reason='The exact Testing the Waters ship-approach offer confirms the Ephramadian Gold Coin was held at that check. It does not confirm a replacement visit, passage acceptance, Talacca arrival, coin consumption, or continued possession afterward.'}
M.rules['toau-45-coronation-dress-at-offer']={key='toau:45',steps={'dress'},
    reason='The exact Imperial Coronation offer confirms the palace accepted an approved body piece, hand, leg and foot armor, and empty main and sub slots at that check. This records that preparation only, not continued equipment, completion of the offered scene, reward delivery, or mission completion.'}
local owners=setmetatable({},{__mode='k'})
function M.owner(c)return owners[c]end
-- Nation missions can be skipped: only each mission's own fresh native
-- completion bit proves its reviewed first-clear objectives. No rank/ancestry.

-- Early Windurst: source-backed prior checkpoints; no personal travel inference.
M.rules['windurst-13-completed-report']={key='windurst:13',steps={'report'},reason='The fresh own mission completion bit confirms an earlier finished Magicite embassy report and rank-5 completion. The message was granted if missing or retained if already owned. This does not backfill prerequisites, personal routes, stone acquisition, item trades or current possession, and is not a scene observed now. Active-plus-completed conflicts remain unknown.'}
M.rules['windurst-20-completed-report']={key='windurst:20',steps={'report'},reason='The fresh own mission completion bit confirms an earlier finished Vain final Moreno-Toeno report. It does not backfill prior conversations, item trades, collection, travel, battle actions or optional later scenes, and is not a scene observed now or current item possession. Active-plus-completed conflicts remain unknown.'}
M.rules['windurst-21-completed-report']={key='windurst:21',steps={'report'},reason='The fresh own mission completion bit confirms an earlier finished Jester final Apururu rank-9 report. It does not backfill prior conversations, item trades, collection, travel, battle actions or optional later scenes, and is not a scene observed now or current item possession. Active-plus-completed conflicts remain unknown.'}
M.rules['windurst-22-completed-letter-report']={key='windurst:22',steps={'letter'},reason='The fresh own Doll of the Dead completion record confirms the historical finished Apururu letter-report scene required for the Fountain ending. It does not prove the Humus trade consumed an item, current letter possession, optional Yoran-Oran dialogue, or a travel route.'}
M.rules['windurst-23-completed-moon-reading']={key='windurst:23',steps={'battle','ending'},reason='The fresh own Moon Reading completion record confirms the historical credited named battlefield victory and finished Vestal Chamber and Windurst Walls ending. It does not prove any verse collection route, a scene observed now, or Windurstian Flag delivery or current possession.'}
M.rules['windurst-22-completed-fountain']={key='windurst:22',steps={'fountain'},reason='The fresh own mission completion bit confirms an earlier finished Doll of the Dead final Full Moon Fountain entry scene. It does not backfill prior conversations, item trades, collection, travel, battle actions or optional later scenes, and is not a scene observed now or current item possession. Active-plus-completed conflicts remain unknown.'}
M.rules['sandoria-16-completed-report']={key='sandoria:16',steps={'report'},reason='The fresh own Leaute mission completion bit confirms the earlier final Dreamrose report through Halver and the Great Hall approach scene. It does not backfill earlier collection, travel or battle actions, and is not a scene observed now or current item possession. Active-plus-completed conflicts remain unknown.'}
M.rules['sandoria-20-completed-handoff']={key='sandoria:20',steps={'handoff'},reason='The fresh own Coming of Age completion bit confirms the earlier Halver handoff that finished the journal mission. It does not prove the separate city follow-up, preceding travel or battle actions, or current item possession. Active-plus-completed conflicts remain unknown.'}
M.rules['sandoria-21-completed-report']={key='sandoria:21',steps={'report'},reason='The fresh own mission completion bit confirms an earlier finished Lightbringer Great Hall rank-9 report. It is not a scene observed now or current item possession, and does not backfill preceding conversations, collection, travel, battle actions or optional later scenes. Active-plus-completed conflicts remain unknown.'}
M.rules['sandoria-22-completed-report']={key='sandoria:22',steps={'report'},reason='The fresh own mission completion bit confirms an earlier finished Breaking Barriers Great Hall three-figure report. It is not a scene observed now or current item possession, and does not backfill preceding conversations, collection, travel, battle actions or optional later scenes. Active-plus-completed conflicts remain unknown.'}
M.rules['sandoria-17-completed-report']={key='sandoria:17',steps={'report'},reason='The fresh own mission completion bit confirms an earlier finished Ranperre final rank-7 guard report. It does not backfill prior conversations, item acquisition, waiting, travel or battle actions, and is not a scene observed now or current item possession. Active-plus-completed conflicts remain unknown.'}
M.rules['sandoria-18-completed-report']={key='sandoria:18',steps={'report'},reason='The fresh own mission completion bit confirms an earlier finished Papal Chambers final tablet report. It does not backfill prior conversations, item acquisition, waiting, travel or battle actions, and is not a scene observed now or current item possession. Active-plus-completed conflicts remain unknown.'}
M.rules['sandoria-19-completed-report']={key='sandoria:19',steps={'report'},reason='The fresh own mission completion bit confirms an earlier finished Secret Weapon final rank-8 guard report. It does not backfill prior conversations, item acquisition, waiting, travel or battle actions, and is not a scene observed now or current item possession. Active-plus-completed conflicts remain unknown.'}
M.rules['sandoria-15-completed-report']={key='sandoria:15',steps={'report'},reason='The fresh own Shadow Lord completion bit confirms an earlier finished Halver rank-6 report. It does not claim a scene observed now, prerequisite conversations, personal travel or battle actions, current item possession, or the optional Great Hall follow-up. Active-plus-completed conflicts remain unknown.'}
M.rules['sandoria-14-seal-entry-prior']={key='sandoria:14',steps={'accept','seal','feiyin'},reason='The exact current Halver final-report offer follows this mission’s completed briefing with the New Fei Yin Seal granted or retained, then its finished Fei Yin entry scene. It does not prove a fresh seal award, current seal possession, personal battlefield actions or completion of the offered report.'}
M.rules['windurst-14-seal-entry-prior']={key='windurst:14',steps={'accept','seal','feiyin','battle'},reason='The exact current Vestal Chamber report offer requires the finished briefing, personal Fei’Yin arrival scene and credited Qu’Bia victory exit that converted the New Seal to the Burnt Seal. This does not finish the offered report, prove a fresh New Seal grant or imply a particular party setup.'}
M.rules['bastok-15-accept-prior']={key='bastok:15',steps={'accept'},reason='The exact current Xarcabard Karst briefing offer confirms prior mission acceptance. It does not complete this offered briefing or infer travel, battle, current items or the final report from a shared Shadow Fragment.'}
M.rules['sandoria-14-accept-prior']={key='sandoria:14',steps={'accept'},reason='The exact current Ruins of Fei Yin Halver mission offer confirms prior mission acceptance. It does not complete this offered briefing, prove a fresh seal award or infer personal battlefield actions.'}
M.rules['sandoria-15-accept-prior']={key='sandoria:15',steps={'accept'},reason='The exact current Shadow Lord assignment conversation confirms prior mission acceptance. It does not finish the offered briefing or infer later travel, battle, reporting or optional follow-up scenes.'}
M.rules['sandoria-15-brief-prior']={key='sandoria:15',steps={'accept','brief'},reason='The exact current Shadow Lord Halver return offer follows the finished Halver and Prince Royal assignment conversations. It confirms those prior conversations, not personal castle travel, battle actions or completion of this offered rank report.'}
M.rules['sandoria-23-hall-prior']={key='sandoria:23',steps={'accept','city','feiyin','hall'},reason='The exact current Heir to the Light Halver reminder follows both the Northern San d Oria return scene and the Great Hall scene. It confirms those prior scenes, not personal battlefield actions, the later tomb scene or rank and flag delivery.'}
M.rules['sandoria-23-tomb-prior']={key='sandoria:23',steps={'accept','city','feiyin','hall','tomb'},reason='The exact current Heir to the Light final Halver offer requires the finished concluding Heavy Stone Door scene after the city and Great Hall return scenes. It confirms those prior scenes only, not completion of this offered report or flag delivery.'}
M.rules['sandoria-23-city-prior']={key='sandoria:23',steps={'accept','city'},reason='The exact current Heir to the Light chateau offer follows both initial Northern San d Oria and chateau entry scenes. It confirms those prior scenes and assignment, not later travel, battle, ending or reward completion.'}
M.rules['sandoria-23-feiyin-prior']={key='sandoria:23',steps={'accept','city','feiyin'},reason='The exact current Heir to the Light later chateau offer follows the finished Fei Yin mission entry scene as well as both initial city scenes. It does not infer personal battlefield actions, later Great Hall or tomb scenes, or rank and flag delivery.'}
M.rules['sandoria-22-accept-prior']={key='sandoria:22',steps={'accept'},reason='The exact current Breaking Barriers assignment offer confirms prior mission acceptance. It does not finish the offered Great Hall briefing or infer figure collection, battle or final report completion.'}
M.rules['sandoria-22-figures-prior']={key='sandoria:22',steps={'accept','brief','titan','garuda'},reason='The exact current Breaking Barriers Great Hall return offer requires the completed Valley of Sorrows and Xarcabard target scenes and their figures. It confirms those prior scene-and-possession objectives, allowing figures already owned beforehand; it does not prove a personal battle, travel route or completion of the offered report.'}
M.rules['sandoria-22-brief-prior']={key='sandoria:22',steps={'accept','brief'},reason='The exact current Breaking Barriers reminder or return offer follows the finished Great Hall investigation briefing. It confirms that earlier conversation, not personal figure collection, battle actions, current figure possession or completion of the offered report.'}
M.rules['sandoria-21-accept-prior']={key='sandoria:21',steps={'accept'},reason='The exact current Lightbringer assignment offer confirms prior mission acceptance. It does not finish the offered Great Hall or Rahal conversation, or the combined briefing objective.'}
M.rules['sandoria-21-brief-prior']={key='sandoria:21',steps={'accept','brief'},reason='The exact current Lightbringer reminder or return offer follows the required Great Hall and Rahal conversations, after which the Crystal Dowser was available for departure. An already-owned Dowser is valid. It does not prove a new award, current possession, personal broken-key collection or battle actions, or completion of the offered report.'}
M.rules['sandoria-20-accept-prior']={key='sandoria:20',steps={'accept'},reason='Halver’s exact current Coming of Age assignment offer confirms prior mission acceptance. It does not finish his offered briefing or infer the full entry-and-briefing objective, guardian battle, handoff or post-completion follow-up.'}
M.rules['sandoria-20-brief-prior']={key='sandoria:20',steps={'accept','brief','fountain'},reason='Halver’s exact current Coming of Age handoff offer follows the chateau entry scene, earlier instructions and credited Fountain encounter with Drops of Amnio available. It does not finish this handoff, prove personal kills, current later possession or the city follow-up.'}
M.rules['sandoria-19-prebrief-prior']={key='sandoria:19',steps={'accept','brief','battle'},reason='The exact current Secret Weapon final guard offer follows mission acceptance, the required guard and chateau briefing and the credited Secret Weapon victory. It does not finish this report or prove personal registration, kills or current Crystal Dowser possession.'}
M.rules['sandoria-18-accept-prior']={key='sandoria:18',steps={'accept'},reason='The Papal Chambers’ exact current Prestige assignment offer confirms prior mission acceptance. It does not finish the offered briefing or prove the NM route, battle, tablet acquisition or final report.'}
M.rules['sandoria-18-papal-prior']={key='sandoria:18',steps={'accept','papal'},reason='The Papal Chambers’ exact current Prestige reminder follows the completed assignment briefing. It confirms that earlier scene, not personal travel, battle, tablet acquisition or completion of the offered reminder or final report.'}
M.rules['sandoria-17-tomb-prior']={key='sandoria:17',steps={'accept','handoff','prince','tomb'},reason='The exact current Ranperre final guard offer follows the finished book handoff, Prince follow-up and concluding Heavy Stone Door scene. It does not finish this report, prove personal battle actions or establish how the zone gate was cleared.'}
M.rules['sandoria-17-accept-prior']={key='sandoria:17',steps={'accept'},reason='The Prince Royal room’s exact current Ranperre assignment offer confirms prior mission acceptance. It does not finish the offered briefing or prove tomb, battle, book, zone follow-up or report objectives.'}
M.rules['sandoria-17-prince-prior']={key='sandoria:17',steps={'accept','handoff','prince'},reason='Perfaumand’s exact current Ranperre reminder follows the finished book handoff, deciphered report and Prince Royal follow-up. It does not finish this offer, prove the earlier fight or establish how the zone gate was cleared.'}
M.rules['windurst-23-brief-prior']={key='windurst:23',steps={'accept','brief'},reason='The exact current Moon Reading verse-return offer follows the accepted assignment and finished initial Vestal Chamber briefing. It does not prove personal collection routes, current verse possession or completion of the offered return briefing.'}
M.rules['windurst-23-return-prior']={key='windurst:23',steps={'accept','brief','return'},reason='The exact current Moon Reading post-battle chamber offer follows the completed three-verse return briefing. It confirms the prior acceptance and chamber conversations, not personal collection routes, battlefield actions, a new flag reward or completion of the offered ending.'}
M.rules['windurst-23-victory-prior']={key='windurst:23',steps={'accept','brief','return','battle'},reason='The exact current second Vestal Chamber offer requires the credited personal Moon Reading victory and finished first post-battle scene. It does not prove a collection route, ending, Flag delivery or completion of this offered transfer.'}
M.rules['windurst-22-lead-prior']={key='windurst:22',steps={'accept','brief','tower_entry','tower','lead'},reason='Apururu’s exact current Doll of the Dead letter-report offer follows her earlier required investigation conversation after the Tower scenes. It does not prove the optional Yoran-Oran advice, successful humus consumption, current letter possession or completion of the offered letter report.'}
M.rules['windurst-22-tower-prior']={key='windurst:22',steps={'accept','brief','tower_entry','tower'},reason='Apururu’s exact current Doll of the Dead return offer follows the accepted assignment, her initial summons, the Heavens Tower entry scene and the Vestal Chamber scene. It does not finish the offered conversation or prove the humus delivery, optional advice, later letter report or Fountain ending.'}
M.rules['windurst-21-kupipi-prior']={key='windurst:21',steps={'accept','apururu','kupipi','orastery_ring'},reason='Apururu’s exact current Jester ring-return offer follows the earlier briefings and the finished personal G-8 wall scene that granted the Orastery Ring. It does not claim a fresh ring grant, current ring possession, a route into the ruins, personal battle actions or completion of the offered conversation.'}
M.rules['windurst-21-glove-prior']={key='windurst:21',steps={'accept','apururu','glove'},reason='Apururu’s exact current Jester reminder follows the required Apururu, Shantotto and returning Apururu conversations. It confirms that prior glove-scene sequence, not current glove possession, a personal ring collection route, the Queens battle or completion of the offered reminder.'}
M.rules['windurst-21-rescue-prior']={key='windurst:21',steps={'accept','apururu','glove','darkness'},reason='Apururu’s exact current Jester final-report offer follows the prior glove conversations and finished Gate of Darkness rescue scene. It does not finish the offered report, prove a particular access route, personal ring collection or the Queens battle, or confirm current item possession.'}
M.rules['windurst-21-apururu-prior']={key='windurst:21',steps={'accept','apururu'},reason='Apururu’s exact current Jester reminder follows the accepted assignment and finished Manustery Ring briefing. It does not prove current ring possession, the other rings, later conversations, battle, rescue or completion of the offered reminder.'}
M.rules['windurst-20-seeker-prior']={key='windurst:20',steps={'accept','seeker'},reason='Moreno-Toeno’s exact current Vain reminder confirms the earlier mission acceptance and finished Star Seeker briefing. It does not prove current key-item possession, the spring, Sedal-Godjal, a wand trade or the offered reminder as completed.'}
M.rules['windurst-20-sedal-prior']={key='windurst:20',steps={'accept','seeker','spring','sedal','wand'},reason='The exact current Sedal-Godjal post-trade reminder or Moreno-Toeno report offer requires the finished personal spring, Sedal briefing and wand trade scenes. It does not prove physical wand consumption, personal farming, current Key Items or a finished final report.'}
M.rules['bastok-11-accept-prior']={key='bastok:11',steps={'accept'},reason='Malduc’s exact current To the Forsaken Mines reminder confirms the earlier mission acceptance. It does not finish the offered reminder, prove Davyad’s conversation, the Hare Meat and Blind Moby route, Glocolite delivery or a repeat completion.'}
M.rules['bastok-5-second-windurst-brief-prior']={key='bastok:5',route='sandoria_first',steps={'sandoria_first_consul2','sandoria_first_battle_brief'},reason='Kupipi’s exact second-city briefing reminder confirms the earlier Melek assignment and finished Dark Key briefing, only with the matching selected route and raw mission. It does not prove current key possession, battle, optional return or report.'}
M.rules['bastok-5-second-windurst-return-prior']={key='bastok:5',route='sandoria_first',steps={'sandoria_first_consul2','sandoria_first_battle_brief','sandoria_first_kupipi_return'},reason='Kupipi’s exact second-city return reminder confirms the earlier consul and Dark Key briefings and finished optional Kupipi return conversation, only with the matching selected route and raw mission. It does not mark a battle, current reminder, consul report or route completion.'}
M.rules['bastok-5-first-windurst-offering-prior']={key='bastok:5',route='windurst_first',steps={'windurst_first_consul1','windurst_first_offering'},reason='Kupipi’s exact first-city reminder confirms the earlier Melek assignment, completed tower entry scene and finished Sword Offering briefing, only with the matching selected route and raw mission. It does not prove current offering possession, Gold Skull’s swap, knife delivery, the offered reminder or route completion.'}
M.rules['bastok-5-second-sandoria-consul-prior']={key='bastok:5',route='windurst_first',steps={'windurst_first_consul2'},reason='Helaku’s exact second-city return offer with the matching selected route and raw mission confirms the earlier second-consul assignment. Its shared Kindred Crest condition does not prove this route’s Halver briefing, battle, current report completion or first-leg actions.'}
M.rules['bastok-5-first-sandoria-conversations-prior']={key='bastok:5',route='sandoria_first',steps={'sandoria_first_consul1','sandoria_first_halver'},reason='Helaku’s exact first-city reminder confirms the earlier Baraka and Helaku conversations and finished Halver assignment, only with the matching selected route and raw mission. It does not prove Warchief Vatgit, the offered reminder, travel or route completion.'}
M.rules['sandoria-5-second-windurst-brief-prior']={key='sandoria:5',route='bastok_first',steps={'bastok_first_consul2','bastok_first_battle_brief'},reason='Kupipi’s exact second-city briefing reminder confirms the earlier Mourices assignment and finished Dark Key briefing, only with the matching selected route and raw mission. It does not prove current key possession, battle, optional return or report.'}
M.rules['sandoria-5-second-windurst-return-prior']={key='sandoria:5',route='bastok_first',steps={'bastok_first_consul2','bastok_first_battle_brief','bastok_first_kupipi_return'},reason='Kupipi’s exact second-city return reminder confirms the earlier consul and Dark Key briefings and the finished optional Kupipi return conversation, only with the matching selected route and raw mission. It does not mark a battle, the current reminder, consul report or route completion.'}
M.rules['sandoria-5-first-windurst-offering-prior']={key='sandoria:5',route='windurst_first',steps={'windurst_first_consul1','windurst_first_offering'},reason='Kupipi’s exact first-city reminder confirms the earlier Mourices assignment, completed tower entry scene and finished Shield Offering briefing, only with the matching selected route and raw mission. It does not prove current offering possession, delivery, shields, the offered reminder or route completion.'}
M.rules['sandoria-5-second-bastok-consul-prior']={key='sandoria:5',route='windurst_first',steps={'windurst_first_consul2'},reason='Savae E Paleade’s exact second-city reminder confirms the earlier consul assignment, only with the matching selected route and raw mission. It does not prove the compound Pius and Grohm briefing, a battle or report.'}
M.rules['sandoria-5-second-bastok-conversations-prior']={key='sandoria:5',route='windurst_first',steps={'windurst_first_consul2','windurst_first_battle_brief'},reason='Savae E Paleade’s exact second-city return offer confirms the earlier consul assignment and finished Pius and Grohm briefings, only with the matching selected route and raw mission. It does not mark a battle, the offered report, first-leg actions or route completion.'}
M.rules['sandoria-5-bastok-first-conversations-prior']={key='sandoria:5',route='bastok_first',steps={'bastok_first_consul1','bastok_first_mining_brief'},reason='Grohm’s exact San d’Oria Bastok-first reminder confirms the earlier Savae E Paleade assignment, Pius and Grohm briefings and successful Pickaxe grant, only with the matching selected route and raw mission. It does not prove current tools, mining, refining, sand delivery or route completion.'}
M.rules['windurst-5-second-sandoria-conversations-prior']={key='windurst:5',route='bastok_first',steps={'bastok_first_consul2','bastok_first_battle_brief'},reason='Kasaroro’s exact second-city return offer confirms the earlier Kasaroro acceptance and Halver briefing, only with the matching selected route and raw mission. It does not mark a battle, the offered report, first-leg actions or route completion.'}
M.rules['windurst-5-second-bastok-consul-prior']={key='windurst:5',route='sandoria_first',steps={'sandoria_first_consul2'},reason='Pius’s exact second-city reminder confirms the earlier Patt-Pott assignment, only with the matching selected route and raw mission. It does not prove the compound Pius and Grohm briefing, a battle or report.'}
M.rules['windurst-5-second-bastok-conversations-prior']={key='windurst:5',route='sandoria_first',steps={'sandoria_first_consul2','sandoria_first_battle_brief'},reason='Patt-Pott’s exact second-city return offer confirms the earlier consul acceptance and finished Pius and Grohm briefings, only with the matching selected route and raw mission. It does not mark a battle, the offered report, first-leg actions or route completion.'}
M.rules['windurst-5-bastok-first-conversations-prior']={key='windurst:5',route='bastok_first',steps={'bastok_first_consul1','bastok_first_mining_brief'},reason='Grohm’s exact Bastok-first reminder confirms the earlier Patt-Pott assignment, Pius and Grohm briefings and successful Pickaxe grant, only with the matching selected route and raw mission. It does not prove current tool possession, mining, refining, Mythril Sand delivery or route completion.'}
M.rules['windurst-5-sandoria-first-conversations-prior']={key='windurst:5',route='sandoria_first',steps={'sandoria_first_consul1','sandoria_first_halver'},reason='Kasaroro’s exact Sandy-first reminder confirms the finished Heruze-Moruze then Kasaroro conversations and Halver briefing, only with the matching selected route and raw mission. It does not choose a route or prove Warchief Vatgit, a battlefield, route completion or the current reminder as a completed step.'}
M.rules['windurst-5-bastok-leg-kasaroro-prior']={key='windurst:5',route='sandoria_first',steps={'sandoria_first_kasaroro_report'},reason='Your current Bastok second-leg journal confirms the required earlier report to Kasaroro. This is prior progress, not a scene observed now.'}
M.rules['sandoria-12-letter-prior']={key='sandoria:12',steps={'accept','letter'},reason='Nelcabrit’s exact current Appointment to Jeuno embassy offer confirms the earlier acceptance, Halver audience briefing and finished Great Hall letter scene. It does not finish this embassy conversation or claim a new letter grant now.'}
M.rules['sandoria-12-letter-embassy-prior']={key='sandoria:12',steps={'accept','letter','embassy'},reason='Nelcabrit’s exact current-mission reminder confirms the earlier Halver and Great Hall scenes and completed embassy briefing. It does not prove current letter possession, key access or rescue.'}
M.rules['sandoria-12-letter-rescue-prior']={key='sandoria:12',steps={'accept','letter','embassy','key','rescue'},reason='Nelcabrit’s exact current-mission rescue-return conversation confirms the earlier Halver and Great Hall letter scenes, embassy briefing and completed rescue through prior valid own key access. It does not prove current item possession, personal climbing or farming, or complete the final report.'}
M.rules['sandoria-12-key-rescue-prior']={key='sandoria:12',steps={'accept','embassy','key','rescue'},reason='Nelcabrit’s exact current-mission rescue-return conversation confirms the earlier assignment, embassy briefing and completed rescue through the player’s own key-item or physical-key trade branch. It proves prior key access, not a new Porphyrion climb, farming, shared-door opening, current key possession or final report completion.'}
M.rules['bastok-12-key-rescue-prior']={key='bastok:12',steps={'accept','letter','embassy','key','rescue'},reason='Goggehn’s exact current-mission rescue-return conversation confirms the earlier assignment, letter and embassy briefings and completed rescue through the player’s own key-item or physical-key trade branch. It proves prior key access, not a new Porphyrion climb, farming, shared-door opening, current key possession or final report completion.'}
M.rules['windurst-12-key-rescue-prior']={key='windurst:12',steps={'accept','letter','embassy','key','rescue'},reason='Pakh Jatalfih’s exact current-mission rescue-return conversation confirms the earlier assignment, letter and embassy briefings and completed rescue through the player’s own key-item or physical-key trade branch. It proves prior key access, not a new Porphyrion climb, farming, shared-door opening, current key possession or final report completion.'}
M.rules['windurst-11-first-gate-prior']={key='windurst:11',steps={'accept','brief','gate'},reason='Zubaba’s exact first-route report offer confirms the earlier Charm briefing and finished Gate of Light mission scene. It does not claim how access was obtained, opening the Three Mage Gate, or completion of this offered report; repeat and late-route conversations are excluded.'}
M.rules['windurst-10-trap-prior']={key='windurst:10',steps={'accept','bauble','brief','trap'},reason='Rhy Epocan’s exact current To Each His Own Right final-report offer confirms the earlier briefings and finished lever-triggered mission scene. It does not claim a physical fall or newly opened trapdoor and does not complete this offered report.'}
M.rules['bastok-13-retained-stones-prior']={key='bastok:13',steps={'embassy','palace','aldo','optistone','orastone','aurastone','airship'},reason='Goggehn’s exact current Magicite post-turn-in offer confirms prior possession of all three stones and the finished palace turn-in, including valid stones retained from earlier. It does not claim personal collection routes, new acquisition, current possession, a new Airship Pass when already owned, or completion of the offered embassy report.'}
M.rules['windurst-13-retained-stones-prior']={key='windurst:13',steps={'embassy','palace','aldo','optistone','orastone','aurastone','airship'},reason='Pakh Jatalfih’s exact current Magicite post-turn-in offer confirms prior possession of all three stones and the finished palace turn-in, including valid stones retained from earlier. It does not claim personal collection routes, new acquisition, current possession, a new Airship Pass when already owned, or completion of the offered embassy report.'}
M.rules['windurst-13-embassy-prior']={key='windurst:13',steps={'embassy'},reason='Pakh Jatalfih’s exact current Magicite reminder confirms the earlier embassy-door assignment and audience permit. It does not finish the palace audience or grant another permit.'}
M.rules['windurst-13-palace-prior']={key='windurst:13',steps={'embassy','palace'},reason='Pakh Jatalfih’s exact current Magicite reminder confirms the embassy assignment and palace audience. This shared reminder does not distinguish whether Aldo is finished or prove stones or access preparations.'}
M.rules['windurst-13-turnin-prior']={key='windurst:13',steps={'embassy','palace','aldo','airship'},reason='Pakh Jatalfih’s exact final-report offer confirms prior embassy, palace and Aldo conversations and the finished three-stone palace turn-in. It does not finish this offered report, prove personal access routes or new stone acquisition, or grant a new Airship Pass when one was already owned.'}
M.rules['windurst-19-accept-prior']={key='windurst:19',steps={'accept'},reason='Leepe-Hoppe’s exact current Awakening of the Gods briefing offer confirms earlier mission acceptance, not completion of this conversation or Kerutoto’s follow-up.'}
M.rules['windurst-19-brief-prior']={key='windurst:19',steps={'accept','brief'},reason='The exact current-mission reminder confirms the earlier Leepe-Hoppe and Kerutoto conversations in order. It does not prove the Kazham investigation, a key or the Granite Door trade.'}
M.rules['windurst-19-romaa-prior']={key='windurst:19',steps={'accept','brief','kazham'},reason='The exact current Romaa Mihgo reminder in her post-briefing stages confirms her required scene and the earlier Rhinostery sequence. It does not prove a key, any Granite Door action, or Vanono’s optional conversation.'}
M.rules['windurst-19-door-prior']={key='windurst:19',steps={'accept','brief','kazham','key','door'},reason='The exact current Leepe-Hoppe report offer requires the personal finished mission Granite Door scene and the Book of the Gods. It confirms the earlier required conversations and key submission, not personal farming, whether the key was actually consumed, optional Kazham dialogue or completion of this report.'}
M.rules['windurst-19-completed-report']={key='windurst:19',steps={'report'},reason='The fresh own Awakening of the Gods completion bit confirms an earlier final rank-8 report. It does not backfill conversations, farming, travel or door actions; active-plus-completed conflicts remain unknown.'}
M.rules['windurst-18-ring-prior']={key='windurst:18',steps={'accept','ring','book'},reason='The exact current Tosuka-Porika report offer requires the finished Optistery briefing and finished correct personal Tome scene. It does not prove a particular entrance, personally defeating the Hinge Oils, current item possession or a finished report.'}
M.rules['windurst-18-completed-report']={key='windurst:18',steps={'report'},reason='The fresh own Sixth Ministry completion bit confirms an earlier final report and its Blank Book grant. It does not prove current book possession or backfill Hinge Oil, door or Tome actions; an active-plus-completed conflict remains unknown.'}
M.rules['windurst-17-accept-prior']={key='windurst:17',steps={'accept'},reason='The exact current Saintly Invitation briefing offer confirms prior mission acceptance, not completion of this briefing or any battle or reward.'}
M.rules['windurst-17-invitation-prior']={key='windurst:17',steps={'accept','invitation'},reason='Kupipi’s exact current-mission reminder confirms the earlier acceptance and finished Vestal Chamber invitation briefing. It does not prove current invitation possession or battlefield completion.'}
M.rules['windurst-17-oath-prior']={key='windurst:17',steps={'accept','invitation','battle','oath'},reason='The exact own current Kaa Toru reminder or Vestal Chamber report offer requires the credited Saintly Invitation victory exit and successful Ashura Necklace and Oath handoff. It does not prove a personal Judgment Key trade, an earlier failed grant, current item possession, or a finished final report.'}
M.rules['windurst-17-completed-report']={key='windurst:17',steps={'report'},reason='The fresh own Saintly Invitation completion bit confirms an earlier finished final rank-7 report. It does not backfill invitation, battle or reward receipts, prove current oath or necklace possession, or accept conflicting active mission state.'}
M.rules['windurst-16-completed-fountain-chain']={key='windurst:16',steps={'jacks','gate','fountain'},reason='The fresh own Full Moon Fountain completion record confirms the credited Jack encounter, finished Magical Gizmo follow-up and finished Fountain arrival. It does not prove personal final blows, a traversal route, or a new scene observed now.'}
M.rules['windurst-17-completed-saintly-battle']={key='windurst:17',steps={'battle'},reason='The fresh own Saintly Invitation completion record confirms the earlier credited named battlefield victory prerequisite. It does not prove the route, a fight observed now, or current certificate, oath or necklace possession.'}
M.rules['windurst-18-completed-ministry-tome']={key='windurst:18',steps={'book'},reason='The fresh own Sixth Ministry completion record confirms the finished scene at the correct mission Tome of Magic. It does not prove which entrance or path was used, who defeated the Hinge Oils, or current Key Items.'}
M.rules['windurst-16-charm-prior']={key='windurst:16',steps={'accept','charm'},reason='The exact current Full Moon Fountain reminder confirms the earlier mission acceptance and finished Hakkuru-Rinkuru Charm briefing. It does not prove current charm possession, defeating all four Jacks, a gate scene or personal travel through Toraimarai Canal.'}
M.rules['windurst-16-jacks-prior']={key='windurst:16',steps={'accept','charm','jacks'},reason='The exact current Magical Gizmo follow-up offer requires credited Jack encounter progress and the earlier Charm briefing. Opening the scene does not finish it, prove who landed the final blows, or confirm a route.'}
M.rules['windurst-16-gate-prior']={key='windurst:16',steps={'accept','charm','jacks','gate'},reason='The exact current Orastery reminder after the gate requires the finished personal Magical Gizmo follow-up. It does not prove a route, entry to the Fountain or another character’s progress.'}
M.rules['windurst-14-accept-prior']={key='windurst:14',steps={'accept'},reason='The exact current Final Seal report offer confirms the earlier mission acceptance at the Vestal Chamber. It does not complete this report or backfill seal briefing, Fei’Yin entry or battlefield actions.'}
M.rules['windurst-15-accept-prior']={key='windurst:15',steps={'accept'},reason='Zubaba’s exact current Shadow Awaits summons dialogue confirms the mission was accepted. It does not finish the Vestal Chamber briefing, prove personal travel or battle, or infer progress from a shared Shadow Fragment.'}
M.rules['windurst-14-completed-report']={key='windurst:14',steps={'report'},reason='The fresh own Final Seal completion bit confirms an earlier finished Burnt Seal report. It does not backfill briefing, Fei’Yin entry or battlefield actions, prove current seal possession, or treat an active-plus-completed conflict as progress.'}
M.rules['windurst-15-completed-report']={key='windurst:15',steps={'report'},reason='The fresh own Shadow Awaits completion bit confirms an earlier finished final report. It does not backfill the briefing, personal travel or battlefield composite, prove current Shadow Fragment possession, or infer completion from rank or another nation.'}
M.rules['windurst-11-first-brief-prior']={key='windurst:11',steps={'accept','brief'},reason='Zubaba’s exact first-route reminder or report offer confirms the prior assignment and finished Charm of Light briefing. It does not prove current charm possession, personal gate access, finish the offered report or cover the repeat/late Rusty Dagger route.'}
M.rules['windurst-10-bauble-prior']={key='windurst:10',steps={'accept','bauble'},reason='Hakkuru-Rinkuru’s exact current-mission briefing offer confirms the earlier assignment, Kupipi bauble briefing and finished Rhy Epocan conversation. It does not finish this briefing, prove current bauble possession or any trapdoor action.'}
M.rules['windurst-10-brief-prior']={key='windurst:10',steps={'accept','bauble','brief'},reason='Hakkuru-Rinkuru’s exact current-mission reminder confirms the earlier bauble and Rhy Epocan conversations and his finished Castle Oztroja briefing. It does not prove trapdoor, lever or travel actions or finish the final report.'}
M.rules['windurst-10-completed-report']={key='windurst:10',steps={'report'},reason='The fresh own To Each His Own Right completion bit confirms an earlier finished final report to Rhy Epocan. It does not backfill the trapdoor composite or other prerequisites, prove a scene observed now or current item possession. Active-plus-completed conflicts remain unknown.'}
M.rules['bastok-2-parts-prior']={key='bastok:2',steps={'accept','parts'},reason='The exact first-clear Fetichism trade offer confirms the active assignment and possession of one each of the four distinct Quadav Fetich parts offered together. It does not finish this trade, award rank or prove personal farming or current later possession.'}
M.rules['bastok-4-egg-prior']={key='bastok:4',steps={'accept','egg'},reason='The exact first-clear Wading Beasts trade offer confirms the active assignment and possession of one Lizard Egg offered to Alois. It does not finish this trade, prove personal farming, substitute a Bird Egg or apply repeat-cycle evidence.'}
M.rules['sandoria-3-guard-prior']={key='sandoria:3',steps={'accept','brief','ruillont','sword','certificate'},reason='The exact current Rescue Drill guard offer confirms the assignment, Galaihaurat briefing, Ruillont introduction, successful sword handout and certificate handout. The earlier trade callback can advance despite failed consumption, so sword delivery remains manual. This does not finish the offered report or optional conversations.'}
M.rules['sandoria-3-completed-report']={key='sandoria:3',steps={'report'},reason='The fresh own Rescue Drill completion bit confirms an earlier finished city-guard report. It does not backfill the earlier rescue chain, prove current certificate possession or a report observed now. An inconsistent active mission remains unknown.'}
M.rules['sandoria-5-completed-home']={key='sandoria:5',steps={'home'},reason='The fresh own common mission5 completion bit confirms an earlier finished 2-3 home report to Halver. It does not prove a report observed now, new rewards, current item possession or any chosen destination, battle or prerequisite. Active base/branch inconsistencies remain unknown.'}
M.rules['bastok-5-completed-home']={key='bastok:5',steps={'home'},reason='The fresh own common mission5 completion bit confirms an earlier finished 2-3 home report to Naji. It does not prove a report observed now, new rewards, current item possession or any chosen destination, battle or prerequisite. Active base/branch inconsistencies remain unknown.'}
M.rules['windurst-5-completed-home']={key='windurst:5',steps={'home'},reason='The fresh own common mission5 completion bit confirms an earlier finished 2-3 home report to Kupipi. It does not prove a report observed now, new rewards, current item possession or any chosen destination, battle or prerequisite. Active base/branch inconsistencies remain unknown.'}
M.rules['bastok-5-letter-prior']={key='bastok:5',steps={'accept','brief'},reason='The exact current base-mission first-destination offer confirms the earlier assignment and Letter to the Consuls briefing from Naji. It does not finish the offered destination action, select a route, prove current letter possession or backfill either destination chain.'}
M.rules['sandoria-5-letter-prior']={key='sandoria:5',steps={'accept','brief'},reason='The exact current base-mission first-consul offer confirms the earlier assignment and Letter to the Consuls briefing from Halver. It does not finish the offered consul action, choose a route, prove current letter possession or backfill either destination chain.'}
M.rules['windurst-5-letter-prior']={key='windurst:5',steps={'accept','brief'},reason='The exact current base-mission first-consul offer confirms the earlier assignment and Letter to the Consuls briefing from Kupipi. It does not finish the offered consul action, choose a route, prove current letter possession or backfill either destination chain.'}
M.rules['sandoria-2-rescue-prior']={key='sandoria:2',steps={'accept','rescue'},reason='The exact first-clear mission-guard report offer confirms the active Save the Children assignment and finished key-consuming Hut Door rescue scene. It does not finish this report or award rank, prove the cathedral briefing, or backfill the battlefield-entry composite.'}
M.rules['sandoria-0-axe-prior']={key='sandoria:0',steps={'accept','axe'},reason='The exact first-clear guard trade offer confirms the active assignment and possession of one Orcish Axe offered for trade. It does not finish the trade, prove personal farming or current later possession.'}
M.rules['sandoria-1-scales-prior']={key='sandoria:1',steps={'accept','tomb','scales'},reason='The exact first-clear guard trade offer confirms the active Bat Hunt assignment, finished upper-tombstone scene and possession of one Orcish Mail Scales offered for trade. It does not finish the trade, prove personal farming or apply repeat Bat Fang objectives.'}
M.rules['windurst-2-offerings-prior']={key='windurst:2',steps={'accept','brief','food','drink','scene'},reason='The exact current Price of Peace final-report offer confirms the earlier offering briefing, both completed Yagudo handoffs and finished Rhinostery return scene. It does not finish this report, award rank two or prove current offering possession.'}
M.rules['windurst-0-brief-prior']={key='windurst:0',steps={'accept','brief'},reason='The exact current-mission conversation confirms the earlier experiment assignment from Hakkuru-Rinkuru. It does not finish the offered report, prove current item possession or a particular travel route, or complete the optional ambush.'}
M.rules['windurst-0-orb-prior']={key='windurst:0',steps={'accept','brief','orb'},reason='The exact current-mission conversation confirms the earlier experiment assignment and successful Cracked Mana Orb retrieval. It does not finish the offered report, prove current item possession or a particular travel route, or complete the optional ambush.'}
M.rules['windurst-1-brief-prior']={key='windurst:1',steps={'accept','brief'},reason='The exact current-mission conversation confirms the earlier six Dark Mana Orb handout from Apururu. It does not finish the offered report, prove current item possession or a particular travel route, or complete the optional ambush.'}
M.rules['windurst-1-charm-prior']={key='windurst:1',steps={'accept','brief','charm'},reason='The exact current-mission conversation confirms the earlier orb handout and Southeastern Star Charm briefing. It does not finish the offered report, prove current item possession or a particular travel route, or complete the optional ambush.'}
M.rules['windurst-1-collected-prior']={key='windurst:1',steps={'accept','brief','charm','place','charge','collect'},reason='The exact current-mission conversation confirms the earlier orb handout, charm briefing, all six placements, gate charging experiment and all six charged-orb collections. It does not finish the offered report, prove current item possession or a particular travel route, or complete the optional ambush.'}
M.rules['windurst-0-completed-first-clear']={key='windurst:0',steps={'accept','brief','gate','orb','report'},
    reason='The fresh native completion bit confirms the Horutoto Ruins Experiment assignment, briefing, gate scene, cracked-orb retrieval and final report were completed. This is historical progress, not current orb possession.'}
M.rules['windurst-1-completed-first-clear']={key='windurst:1',steps={'accept','brief','charm','place','charge','collect','report'},
    reason='The fresh native completion bit confirms the Heart of the Matter assignment, six-orb briefing, charm, all six placements, charging, retrievals and final report were completed. The exit ambush is optional and is not inferred; this is not current item possession.'}
M.rules['windurst-2-completed-first-clear']={key='windurst:2',steps={'accept','brief','food','drink','scene','report'},
    reason='The fresh native completion bit confirms the Price of Peace assignment, briefing, separate food and drink offerings, Rhinostery return scene and final guard report were completed. This is historical delivery, not current item possession; rank or later missions alone are not proof.'}
M.rules['windurst-3-completed-first-clear']={key='windurst:3',steps={'accept','brief','monocle','coral','key','hideout','hero','report'},
    reason='The fresh native completion bit confirms the Lost for Words assignment, library briefing, monocle and coral acquisition, hideout key, hideout and House of the Hero scenes, and final library report were completed. This is historical progress, not current item possession; rank or later missions alone are not proof.'}
M.rules['windurst-4-completed-first-clear']={key='windurst:4',steps={'accept','doll','kills','assessment'},
    reason='The fresh native completion bit confirms an earlier successful first clear of A Testing Time: assignment, Creature Counter Magic Doll, at least 30 credited monster defeats, and a successful assessment offered in the final Vana-hour window. The scene may finish later. This does not confirm a current repeat passed, current item possession, or an active timer; rank or later missions alone are not proof.'}
M.rules['sandoria-0-completed-first-clear']={key='sandoria:0',steps={'accept','axe'},
    reason='The fresh native first-clear bit confirms the assignment and prior presentation of an Orcish Axe. An already-owned axe is valid. It does not guarantee item consumption, personal farming, current possession or a current repeat.'}
M.rules['sandoria-1-completed-first-clear']={key='sandoria:1',steps={'accept','tomb','scales'},
    reason='The fresh native first-clear bit confirms the assignment, upper Tombstone scene and prior presentation of Orcish Mail Scales. It does not guarantee item consumption, personal farming, current possession or a current repeat.'}
M.rules['sandoria-2-completed-first-clear']={key='sandoria:2',steps={'accept','arnau','battle','rescue','report'},
    reason='The fresh native San d Oria completion bit confirms an earlier first clear of Save the Children: assignment, Arnau briefing, party battlefield victory, the post-win Hut Door rescue, and the guard report. It does not prove personal registration or kills, current key-item possession, an optional follow-up, or that a current repeat passed.'}
M.rules['sandoria-4-completed-first-clear']={key='sandoria:4',steps={'accept','document','report'},
    reason='The fresh native San d Oria completion bit confirms an earlier first clear of The Davoi Report: assignment, recovering and returning the Lost Document, and delivering the report at the Papal Chambers. It does not prove the optional initial briefing or guard referral, current key-item possession, or that a current repeat passed.'}
M.rules['sandoria-10-completed-first-clear']={key='sandoria:10',steps={'accept','prince','scout','report'},
    reason='The fresh native San d Oria completion bit confirms an earlier first clear of Infiltrate Davoi: assignment, the Prince briefing, Davoi arrival and Quemaricond scenes, and the Prince report scene. It does not confirm report key-item receipt or ownership, repeat block-code progress, or that a current repeat passed.'}
M.rules['sandoria-11-completed-first-clear']={key='sandoria:11',steps={'accept','chateau','report'},
    reason='The fresh native first-clear bit confirms the assignment, finished chateau entry scene and Chalvatot report. The earlier trade callback can advance despite failed consumption, so the Crystal Bass delivery remains manual. This does not prove personal fishing, current possession or a current repeat.'}
M.rules['sandoria-12-completed-first-clear']={key='sandoria:12',steps={'accept','embassy','rescue','report'},
    reason='The fresh native San d Oria completion bit confirms an earlier clear of Appointment to Jeuno: assignment, Nelcabrit missing-ambassador briefing, the basement Cermet Door rescue scene, and embassy report. It does not confirm letter or new key receipt, a new Porphyrion climb, key consumption, current inventory, or optional NPC follow-ups.'}
M.rules['sandoria-13-completed-first-clear']={key='sandoria:13',steps={'embassy','palace','aldo','optistone','orastone','aurastone','airship','report'},
    reason='The fresh native San d Oria completion bit confirms an earlier Magicite clear: the embassy, palace and Aldo scenes, possession of all three Magicite stones before the palace turn-in, and the embassy report. It does not prove new stone acquisition, a particular collection order, personal access preparations, current inventory, or receipt of a new Airship Pass.'}
M.rules['sandoria-14-completed-scenes']={key='sandoria:14',steps={'feiyin','report'},reason='The fresh native San d Oria completion bit confirms an earlier finished Fei Yin entry scene and final report to Halver. It does not prove a newly received seal, current inventory, item consumption, or a fresh battle in this mission run.'}
M.rules['bastok-0-completed-history']={key='bastok:0',steps={'report','naji'},reason='The fresh native Bastok completion bit confirms an earlier Zeruhn Report clear, including obtaining the report and finishing the report to Naji. It does not prove current inventory or a new acquisition in this session.'}
M.rules['bastok-1-completed-history']={key='bastok:1',steps={'cid','geyser','report'},reason='The fresh native Bastok completion bit confirms an earlier Geological Survey clear, including the Blue Acidity Tester, a finished geyser test and the report to Cid. It does not prove current inventory, new acquisition or progress in a current repeat run.'}
M.rules['bastok-0-naji-prior-report']={key='bastok:0',steps={'accept','report'},reason='Naji offered the report-delivery scene, confirming the Bastok mission was active and you already obtained the Zeruhn Report. This does not confirm the delivery scene finished or that you still hold the report afterward.'}
M.rules['bastok-1-cid-prior-test']={key='bastok:1',steps={'accept','cid','geyser'},reason='Cid offered the Red Acidity Tester report, confirming the Bastok mission was active and the earlier tester and geyser prerequisites. This does not confirm this report finished, new acquisition in a current repeat, later inventory, or item consumption.'}
-- Phoenix live source ed41f351: exact reminders prove prior checkpoints only.
M.rules['bastok-3-cid-brief-prior']={key='bastok:3',steps={'accept','brief'},reason='Cid’s exact current-mission reminder confirms the earlier Crystal Line assignment and briefing. It does not prove a crag trade or finish the offered dialogue.'}
M.rules['bastok-3-report-prior']={key='bastok:3',steps={'accept','brief'},reason='The exact current-mission report offer requires the C. L. Report and confirms the assignment and Cid briefing. The earlier trade callback can award that report despite failed consumption, so the Faded Crystal delivery remains manual. It does not finish the offered report or prove personal crag travel.'}
M.rules['bastok-10-brief-prior']={key='bastok:10',steps={'accept','brief'},reason='The exact current-mission reminder requires the earlier Iron Eater briefing to have finished. It does not confirm Beadeaux entry, Quadav defeats, the exit scene or completion of this dialogue.'}
M.rules['bastok-12-letter-prior']={key='bastok:12',steps={'accept','letter'},reason='The exact current-mission embassy conversation confirms the earlier assignment and Letter to the Ambassador briefing. It does not finish the offered conversation or final embassy-door scene, establish current item possession, or prove a personal Porphyrion climb or key consumption.'}
M.rules['bastok-12-embassy-prior']={key='bastok:12',steps={'accept','letter','embassy'},reason='The exact current-mission embassy conversation confirms the earlier assignment, letter briefing and missing-ambassador assignment. It does not finish the offered conversation or final embassy-door scene, establish current item possession, or prove a personal Porphyrion climb or key consumption.'}
M.rules['bastok-12-rescue-prior']={key='bastok:12',steps={'accept','letter','embassy','rescue'},reason='The exact current-mission embassy conversation confirms the earlier assignment, letter briefing, embassy assignment and finished basement rescue scene. It does not finish the offered conversation or final embassy-door scene, establish current item possession, or prove a personal Porphyrion climb or key consumption.'}
M.rules['windurst-12-letter-prior']={key='windurst:12',steps={'accept','letter'},reason='The exact current-mission embassy conversation confirms the earlier assignment and Letter to the Ambassador briefing. It does not finish the offered conversation or final embassy-door scene, establish current item possession, or prove a personal Porphyrion climb or key consumption.'}
M.rules['windurst-12-embassy-prior']={key='windurst:12',steps={'accept','letter','embassy'},reason='The exact current-mission embassy conversation confirms the earlier assignment, letter briefing and missing-ambassador assignment. It does not finish the offered conversation or final embassy-door scene, establish current item possession, or prove a personal Porphyrion climb or key consumption.'}
M.rules['windurst-12-rescue-prior']={key='windurst:12',steps={'accept','letter','embassy','rescue'},reason='The exact current-mission embassy conversation confirms the earlier assignment, letter briefing, embassy assignment and finished basement rescue scene. It does not finish the offered conversation or final embassy-door scene, establish current item possession, or prove a personal Porphyrion climb or key consumption.'}
M.rules['bastok-2-completed-turnin']={key='bastok:2',steps={'report'},reason='Your fresh Fetichism completion record confirms the historical mission turn-in. It is not proof of a repeat, farming, present inventory, or when items were consumed.'}
M.rules['bastok-4-completed-turnin']={key='bastok:4',steps={'report'},reason='Your fresh Wading Beasts completion record confirms the historical Alois turn-in. It is not proof of a repeat, farming, present inventory, or when the egg was consumed.'}
M.rules['bastok-11-completed-turnin']={key='bastok:11',steps={'report'},reason='Your fresh To the Forsaken Mines completion record confirms the historical Glocolite turn-in. It is not proof of a repeat, Davyad dialogue, Hare Meat use, a personal fight, or present inventory.'}
-- Pinned mission-mask types declare these four assignments nonrepeatable.
M.rules['bastok-3-completed-history']={key='bastok:3',steps={'accept','brief','report'},reason='The fresh own completion bit confirms the assignment, Cid briefing and finished Ayame report. The earlier trade callback can advance despite failed consumption, so the Faded Crystal delivery remains manual. This is historical nonrepeatable progress, not new acquisition or current possession.'}
M.rules['bastok-10-completed-history']={key='bastok:10',steps={'accept','brief','quadavs','exit'},reason='The fresh own-mission completion bit confirms an earlier clear with the Iron Eater briefing, Beadeaux entry, 20 credited Copper Quadav defeats and completed Pashhow exit scene. This is historical progress in a nonrepeatable assignment, not a scene observed now, personal farming or crag trade, new key acquisition, item consumption or current possession.'}
M.rules['bastok-12-completed-history']={key='bastok:12',steps={'accept','embassy','rescue','report'},reason='The fresh own-mission completion bit confirms an earlier clear with the embassy assignment, basement ambassador rescue and completed embassy-door report. This is historical progress in a nonrepeatable assignment, not a scene observed now, personal farming or crag trade, new key acquisition, item consumption or current possession.'}
M.rules['windurst-12-completed-history']={key='windurst:12',steps={'accept','embassy','rescue','report'},reason='The fresh own-mission completion bit confirms an earlier clear with the embassy assignment, basement ambassador rescue, attendant return and completed embassy-door report. This is historical progress in a nonrepeatable assignment, not a scene observed now, personal farming or crag trade, new key acquisition, item consumption or current possession.'}
M.rules['sandoria-17-completed-book-handoff']={key='sandoria:17',steps={'handoff'},reason='The fresh own Ranperre completion bit confirms the earlier ancient book handoff through a mission guard. It does not prove personally obtaining the book, specific zoning or wait timing, guardian kills or current possession.'}
M.rules['sandoria-18-completed-tablet']={key='sandoria:18',steps={'nm'},reason='The fresh own Prestige completion bit confirms the earlier credited Marauder Dvogzog encounter and tablet claim. It does not prove personal kills, a particular route, or current tablet possession.'}
M.rules['sandoria-19-completed-secret-weapon']={key='sandoria:19',steps={'battle'},reason='The fresh own Secret Weapon completion bit confirms the earlier credited named Horlais Peak victory. It does not prove personal registration, kills, the route or current Crystal Dowser possession.'}
M.rules['sandoria-20-completed-fountain']={key='sandoria:20',steps={'fountain'},reason='The fresh own Coming of Age completion bit confirms the earlier credited Fountain encounter and Drops of Amnio prerequisite. It does not prove personal kills, a fresh party drop, current possession or the separate timed city follow-up.'}
-- Exact later-Bastok conversations confirm prior checkpoints, never their own finish.
M.rules['bastok-16-brief-prior']={key='bastok:16',steps={'accept','brief'},reason='The exact current-mission conversation confirms both earlier Medicine Eagle and Drake Fang briefings. It does not confirm a personal sphinx spawn, both kills or the Tall Mountain report, current item possession or consumption.'}
M.rules['bastok-17-naji-prior']={key='bastok:17',steps={'accept','naji'},reason='The exact current-mission conversation confirms the earlier Naji briefing. It does not confirm the offered Gilgamesh briefing or later Frag Rock turn-in, current item possession or consumption.'}
M.rules['bastok-17-gilgamesh-prior']={key='bastok:17',steps={'accept','naji','gilgamesh'},reason='The exact current-mission conversation confirms the earlier Naji and Gilgamesh briefings. It does not confirm the offered Frag Rock trade finishing or any personal Adaman Ore trade or battle, current item possession or consumption.'}
M.rules['bastok-17-rock-prior']={key='bastok:17',steps={'accept','naji','gilgamesh'},reason='The exact current-mission Naji offer confirms the assignment and earlier Naji and Gilgamesh briefings. The earlier trade callback can advance despite failed consumption, so Frag Rock delivery remains manual. It does not prove a personal battle or finish the offered report.'}
M.rules['bastok-18-brief-prior']={key='bastok:18',steps={'accept','brief'},reason='The exact current-mission conversation confirms the earlier Cid investigation briefing. It does not confirm a personal spawn, both Mokkurkalfi defeats or the offered Cid final report finishing, current item possession or consumption.'}
M.rules['bastok-19-karst-prior']={key='bastok:19',steps={'accept','karst'},reason='The exact current-mission conversation confirms the earlier Karst briefing. It does not confirm the Hilda scene, battlefield victory, final Karst report or Gumbah letter delivery, current item possession or consumption.'}
M.rules['bastok-19-battle-prior']={key='bastok:19',steps={'accept','karst','hilda','battle'},reason='The exact current-mission conversation confirms the earlier Karst and Hilda briefings and credited On My Way victory. It does not confirm the final Karst report or Gumbah letter delivery, current item possession or consumption.'}
-- Endgame city receipts retain composite encounter and item steps as manual.
M.rules['bastok-20-brief-prior']={key='bastok:20',steps={'accept','brief'},reason='The exact current-mission conversation confirms the earlier Iron Eater briefing. It does not confirm the composite Antica objective, second cave scene or final report, current item possession or consumption.'}
M.rules['bastok-20-second-prior']={key='bastok:20',steps={'accept','brief','antica','second'},reason='The exact current Iron Eater report offer follows the credited Antica encounter and both finished statue scenes. It does not finish this report or prove personal spawning, kills, weight-door use or travel.'}
M.rules['bastok-21-brief-prior']={key='bastok:21',steps={'accept','brief'},reason='The exact current-mission conversation confirms the earlier Drake Fang briefing. It does not confirm any cave scene, ghost encounter or report, current item possession or consumption.'}
M.rules['bastok-21-first-prior']={key='bastok:21',steps={'accept','brief','first','ghosts'},reason='The exact current Drake Fang return offer follows the ledge scene, credited ghost encounter and finished lower target scene. It does not finish this report, prove personal kills or guarantee a new or currently held item.'}
M.rules['bastok-22-alois-prior']={key='bastok:22',steps={'accept','alois'},reason='The exact current-mission conversation confirms the earlier Alois assignment. It does not confirm the Dancing Wolf briefing, slime encounter, Miraclesalt pickup or either return report, current item possession or consumption.'}
M.rules['bastok-22-wolf-prior']={key='bastok:22',steps={'accept','alois','wolf','slimes'},reason='Alois’s exact current reminder follows the earlier Alois and Dancing Wolf briefings and the credited full slime encounter. It does not prove the Miraclesalt pickup, later Wolf scene or final report.'}
M.rules['bastok-22-return-prior']={key='bastok:22',steps={'accept','alois','wolf','slimes','wolf_return'},reason='Alois’s exact current final offer follows encounter credit and the finished Dancing Wolf return scene. It does not finish this report or prove Miraclesalt pickup or current possession.'}
M.rules['bastok-23-brief-prior']={key='bastok:23',steps={'accept','brief'},reason='The exact current-mission conversation confirms the earlier Iron Eater briefing. It does not confirm the battlefield victory or final report, current item possession or consumption.'}
M.rules['bastok-23-battle-prior']={key='bastok:23',steps={'accept','brief','battle'},reason='The exact current-mission conversation confirms the earlier Iron Eater briefing and credited Where Two Paths Converge victory. It does not confirm the offered final report finishing or receiving the Bastokan Flag, current item possession or consumption.'}
-- Magicite/Darkness Rising: no optional access preparations or own final scene.
M.rules['bastok-13-embassy-prior']={key='bastok:13',steps={'embassy'},reason='Goggehn’s exact current-mission conversation confirms the earlier embassy-door assignment. It does not complete the palace audience, this conversation or any later objective.'}
M.rules['bastok-13-palace-prior']={key='bastok:13',steps={'embassy','palace'},reason='Goggehn’s exact current-mission reminder confirms the earlier embassy assignment and palace audience. Its shared dialogue does not distinguish whether Aldo is finished, or prove later stones or access preparations.'}
M.rules['bastok-13-turnin-prior']={key='bastok:13',steps={'embassy','palace','aldo','airship'},reason='Goggehn’s exact final-report offer confirms the earlier embassy, palace and Aldo scenes and finished palace turn-in after possession of all three Magicite stones. It does not finish this report, prove personal access preparations or new stone acquisition, or award a new Airship Pass when one was already owned.'}
M.rules['bastok-14-battle-prior']={key='bastok:14',steps={'accept','seal','feiyin','battle'},reason='Naji’s exact current-mission Burnt Seal report requires the earlier assignment and seal briefing, finished Fei’Yin entry scene and credited rank-five battlefield victory. It does not finish the offered report, prove current later possession or imply a particular party setup.'}
-- Historical final endpoints only; never infer composite routes or post-log follow-ups.
M.rules['bastok-13-completed-report']={key='bastok:13',steps={'report'},reason='The fresh own-mission completion bit confirms an earlier finished Goggehn final report. This is historical completion, not a scene observed now, prior-route backfill, current item possession or an optional post-mission conversation. Active-plus-completed inconsistencies are left unknown.'}
M.rules['bastok-14-completed-report']={key='bastok:14',steps={'report'},reason='The fresh own-mission completion bit confirms an earlier finished Naji Burnt Seal report. This is historical completion, not a scene observed now, prior-route backfill, current item possession or an optional post-mission conversation. Active-plus-completed inconsistencies are left unknown.'}
M.rules['bastok-15-completed-report']={key='bastok:15',steps={'report'},reason='The fresh own-mission completion bit confirms an earlier finished President’s Office final report. This is historical completion, not a scene observed now, prior-route backfill, current item possession or an optional post-mission conversation. Active-plus-completed inconsistencies are left unknown.'}
M.rules['bastok-16-completed-report']={key='bastok:16',steps={'report'},reason='The fresh own-mission completion bit confirms an earlier finished Tall Mountain final report. This is historical completion, not a scene observed now, prior-route backfill, current item possession or an optional post-mission conversation. Active-plus-completed inconsistencies are left unknown.'}
M.rules['bastok-17-completed-report']={key='bastok:17',steps={'report'},reason='The fresh own-mission completion bit confirms an earlier finished Naji final report. This is historical completion, not a scene observed now, prior-route backfill, current item possession or an optional post-mission conversation. Active-plus-completed inconsistencies are left unknown.'}
M.rules['bastok-18-completed-report']={key='bastok:18',steps={'report'},reason='The fresh own-mission completion bit confirms an earlier finished Cid final report. This is historical completion, not a scene observed now, prior-route backfill, current item possession or an optional post-mission conversation. Active-plus-completed inconsistencies are left unknown.'}
M.rules['bastok-19-completed-report']={key='bastok:19',steps={'karst_return'},reason='The fresh own-mission completion bit confirms an earlier finished Karst rank-eight report. This is historical completion, not a scene observed now, prior-route backfill, current item possession or an optional post-mission conversation. Active-plus-completed inconsistencies are left unknown.'}
M.rules['bastok-20-completed-report']={key='bastok:20',steps={'report'},reason='The fresh own-mission completion bit confirms an earlier finished Iron Eater final report. This is historical completion, not a scene observed now, prior-route backfill, current item possession or an optional post-mission conversation. Active-plus-completed inconsistencies are left unknown.'}
M.rules['bastok-21-completed-report']={key='bastok:21',steps={'drake','ending'},reason='The fresh own-mission completion bit confirms an earlier finished Drake Fang report followed by the concluding Bastok Mines entry scene. This is historical completion, not a scene observed now, prior-route backfill, current item possession or an optional post-mission conversation. Active-plus-completed inconsistencies are left unknown.'}
M.rules['bastok-22-completed-report']={key='bastok:22',steps={'report'},reason='The fresh own-mission completion bit confirms an earlier finished Alois final report. This is historical completion, not a scene observed now, prior-route backfill, current item possession or an optional post-mission conversation. Active-plus-completed inconsistencies are left unknown.'}
M.rules['bastok-20-completed-statue-scenes']={key='bastok:20',steps={'antica','second'},reason='The fresh own Chains mission completion bit confirms the historical credited Antica encounter and both finished statue scenes. It does not prove personal kills, weight-door use or any particular route.'}
M.rules['bastok-21-completed-ghost-scenes']={key='bastok:21',steps={'first','ghosts'},reason='The fresh own Talekeeper completion bit confirms the historical ledge scene, credited ghost encounter and lower target scene. It does not prove personal kills, new item acquisition or current possession.'}
M.rules['bastok-22-completed-slime-and-return']={key='bastok:22',steps={'slimes','wolf_return'},reason='The fresh own Salt mission completion bit confirms the historical credited slime encounter and finished Dancing Wolf return. That server path does not require Miraclesalt pickup, which remains manual.'}
M.rules['bastok-23-completed-zeid-and-report']={key='bastok:23',steps={'battle','report'},reason='The fresh own final Bastok mission completion bit confirms the named Zeid victory and finished Iron Eater rank report. It does not prove personal travel or kills, or delivery of the Bastokan Flag.'}
M.rules['cop-118-pherimociel-reminder']={key='cop:118',steps={'brief'},reason='Pherimociel’s follow-up dialogue confirms the crag briefing is complete.'}
M.rules['cop-118-telepoint-brief']={key='cop:118',steps={'brief'},
    reason='The server offered Shattered Telepoint entry after the required Pherimociel briefing. This confirms the earlier briefing, not entry or a battle victory.'}
M.rules['cop-128-arks-journal']={key='cop:118',steps={'brief','crag','spire','battle'},
    reason='The fresh server journal has reached The Mothercrystals, after Below the Arks finishes on the first Promyvion victory.'}
-- All three crag Lights are mandatory, but their order is optional. The
-- mission advances before teleport, so current138 does NOT prove arrival.
M.rules['cop-138-three-lights-journal']={key='cop:128',steps={'holla','dem','mea'},
    reason='The fresh server journal has reached An Invitation West, after all three different crag Lights were awarded. This confirms historical clears, not their order or a new victory now.'}
M.rules['cop-218-arrival-journal']={key='cop:128',steps={'arrival'},
    reason='The fresh server journal has reached The Lost City, after the Lufaise arrival and Safehold entry scenes finished.'}
M.rules['cop-218-invitation-journal']={key='cop:138',steps={'lufaise','safehold'},
    reason='The fresh server journal has reached The Lost City. The Safehold completion scene requires the earlier Lufaise arrival scene to have finished.'}
-- Chapter2 mandatory historical postconditions only. Optional brief and
-- personal lamp solving are intentionally not inferred from completion.
M.rules['cop-218-elder-finish']={key='cop:218',steps={'elder'},reason='The exact Despachiaire mission scene 102 finished and the server released it. This is the intermediate briefing, not mission completion.'}
M.rules['cop-218-elder-prior']={key='cop:218',steps={'elder'},reason='The exact follow-up Despachiaire scene 106 with parameter 1 or Sewer Entrance scene 103 is offered only after the elder briefing finished.'}
M.rules['cop-228-lost-city-journal']={key='cop:218',steps={'elder','sewer'},
    reason='The fresh server journal has reached Distant Beliefs after the elder briefing and Sewer Entrance scene finished.'}
M.rules['cop-238-distant-beliefs-journal']={key='cop:228',steps={'minotaur','ladder','ornate','report'},
    reason='The fresh server journal has reached An Eternal Melody. The final Justinius scene requires the Minotaur, mission ladder and Ornate Gate scenes. This does not prove optional briefing, personally solving lamps, key consumption or a particular route.'}
M.rules['cop-248-eternal-melody-journal']={key='cop:238',steps={'walnut','gate','bridge'},
    reason='The fresh server journal has reached Ancient Vows after the Walnut Door, eastern Dilapidated Gate and Safehold approach scenes. This confirms the historical amulet award, not current possession.'}
M.rules['cop-258-ancient-vows-journal']={key='cop:248',steps={'gate','riverne','battle'},
    reason='The fresh server journal has reached The Call of the Wyrmking after the Riverne entry scenes and Ancient Vows victory aftermath. This does not establish scale expenditure, a particular route or a new victory now.'}
M.rules['cop-318-wyrmking-journal']={key='cop:258',steps={'gustaberg','port','cid'},
    reason='The fresh server journal has reached A Vessel Without a Captain after the Gustaberg, Port Bastok and Cid scenes finished.'}
M.rules['cop-325-vessel-journal']={key='cop:318',steps={'spire','palace'},
    reason='The fresh server journal has reached The Road Forks after the Neptune’s Spire and palace scenes. Nation-dependent dialogue does not imply completion of any later branch.'}
M.rules['cop-258-cid-prior-arrivals']={key='cop:258',steps={'gustaberg','port'},
    reason='Cid’s exact mission-scene offer confirms that the earlier Gustaberg and Port Bastok scenes finished. It does not confirm this Cid scene finished.'}
-- Road Forks requires BOTH city paths, in either order. Optional Hinaree
-- repeat and timed climb stay manual; do not infer elapsed Jewel time.
M.rules['cop-350-road-forks-journal']={key='cop:325',steps={'sandy_brief','guilloud','hinaree','windy_brief','sand','windy_finish','cid'},
    reason='The fresh server journal has reached Tending Aged Wounds after both city paths and the Cid report finished. This does not establish branch order, optional repeat dialogue, current item possession or elapsed Jewel time.'}
M.rules['cop-358-tending-journal']={key='cop:350',steps={'jeuno','door'},
    reason='The fresh server journal has reached Darkness Named after the Lower Jeuno arrival and Neptune’s Spire scenes finished.'}
M.rules['cop-325-cid-prior-branches']={key='cop:325',steps={'sandy_brief','guilloud','hinaree','windy_brief','sand','windy_finish'},
    reason='Cid’s exact Road Forks scene offer requires both city paths finished. It confirms the earlier branch work, not this Cid report, optional repeats or elapsed Jewel time.'}
M.rules['cop-368-darkness-journal']={key='cop:358',steps={'doctor','ghebi','pass','battle','report'},
    reason='The fresh server journal has reached Sheltering Doubt after the doctor, chip request, one accepted chip trade, Darkness Named victory aftermath and final report. This is historical trade/pass evidence, not current inventory or a particular travel route.'}
M.rules['cop-418-sheltering-journal']={key='cop:368',steps={'safehold','gate'},
    reason='The fresh server journal has reached The Savage after the Safehold entry, Despachiaire and eastern Dilapidated Gate scenes. Optional Justinius dialogue is not inferred.'}
M.rules['cop-368-justinius-prior']={key='cop:368',steps={'safehold'},
    reason='Justinius’s exact mission follow-up offer confirms that the earlier Safehold entry and Despachiaire scenes finished. It does not confirm this optional conversation or the eastern gate scene finished.'}
M.rules['cop-428-savage-journal']={key='cop:418',steps={'linn','battle','report'},
    reason='The fresh server journal has reached The Secrets of Worship after the Monarch Linn victory aftermath and Justinius report. This does not establish a specific Riverne route, scale or Mistmelt consumption.'}
M.rules['cop-358-monberaux-prior']={key='cop:358',steps={'doctor','ghebi','pass','battle'},
    reason='Monberaux’s exact post-victory mission offer confirms the earlier doctor, chip request, accepted chip trade and Darkness Named victory aftermath. It does not confirm this final report finished or current pass possession.'}
M.rules['cop-418-justinius-prior']={key='cop:418',steps={'linn','battle'},
    reason='Justinius’s exact post-victory mission offer confirms reaching Monarch Linn and finishing The Savage victory aftermath. It does not confirm this report finished or a particular route.'}
M.rules['cop-438-worship-journal']={key='cop:428',steps={'walnut','gate','reliquiarium','ending'},
    reason='The fresh server journal has reached Slanderous Utterings after the Walnut Door, Sacrarium entry and both mission Wooden Gate scenes. It does not establish a new Professor kill, personal door-key use or a particular maze route.'}
M.rules['cop-448-slanderous-journal']={key='cop:438',steps={'elder','iron'},
    reason='The fresh server journal has reached The Enduring Tumult of War after the elder-area and Sealion’s Den Iron Gate scenes finished. Optional elder dialogue is not the area-scene receipt.'}
M.rules['cop-518-tumult-journal']={key='cop:448',steps={'bastok','tower'},
    reason='The fresh server journal has reached Desires of Emptiness after the Port Bastok and Cid scenes, the mission tower arrival and Nunyunuwi victory. It does not establish optional city conversations or the exact Iron Grate interaction route.'}
M.rules['cop-428-parelbriaux-prior']={key='cop:428',steps={'walnut'},
    reason='Parelbriaux’s exact mission dialogue confirms the earlier Walnut Door scene finished. It does not confirm Sacrarium entry or any later checkpoint.'}
M.rules['cop-448-cid-prior']={key='cop:448',steps={'bastok'},
    reason='Cid’s exact follow-up confirms the earlier Port Bastok arrival and Cid briefing finished. It does not confirm the tower, guardian or Vahzl route.'}
M.rules['cop-530-desires-journal']={key='cop:518',steps={'propagator','solicitor','ponderer','battle','glacier','cid'},
    reason='The fresh server journal has reached Three Paths after all three Memory Flux rescue scenes, the Desires of Emptiness victory aftermath, Beaucedine arrival scene and Cid report. No timer or specific floor route is inferred.'}
M.rules['cop-578-three-paths-journal']={key='cop:530',steps={'paths','l_start','l_warmachine','l_oldton','l_battle','l_cid','l_key','l_done','t_start','t_grate','t_jeuno','t_device','t_idol','t_second','t_done','u_start','u_contacts','u_headwind','u_flames','u_done'},
    reason='The fresh server journal has reached For Whom the Verse is Sung. All three independent story chains and final reports must have finished, in any order, including the credited battlefield wins, required scenes and Gold Key trade. This is historical completion, not personal registration, optional dialogue or travel, current item possession, or a new victory now.'}
M.rules['cop-518-cid-prior']={key='cop:518',steps={'propagator','solicitor','ponderer','battle','glacier'},
    reason='Cid’s exact Desires of Emptiness report offer confirms all three prior rescue scenes, the victory aftermath and Beaucedine scene finished. It does not confirm this report or any Three Paths checkpoint.'}
M.rules['cop-618-verse-journal']={key='cop:578',steps={'pherimociel','marble','return'},
    reason='The fresh server journal has reached A Place to Return after the Pherimociel briefing, Marble Bridge scene and return arrival scene finished.'}
M.rules['cop-628-place-journal']={key='cop:618',steps={'palace','warders'},
    reason='The fresh server journal has reached More Questions than Answers after the palace approach, all three Warder victories and the gate recheck scene. A single Warder or optional dialogue is not sufficient.'}
M.rules['cop-638-questions-journal']={key='cop:628',steps={'palace','mathilde'},
    reason='The fresh server journal has reached One to be Feared after Pherimociel, the Audience Chamber and Mathilde scenes finished.'}
M.rules['cop-648-feared-journal']={key='cop:638',steps={'cid','gate','battle'},
    reason='The fresh server journal has reached Chains and Bonds after the Cid briefing, Iron Gate scene, all three airship encounters and the separate Sealion’s Den aftermath scene. Victory alone is not this receipt.'}
M.rules['cop-578-pherimociel-prior']={key='cop:578',steps={'pherimociel'},
    reason='Pherimociel’s exact reminder confirms the earlier briefing finished, not the Marble Bridge or return scene.'}
M.rules['cop-628-pherimociel-prior']={key='cop:628',steps={'palace'},
    reason='Pherimociel’s exact post-audience dialogue confirms both earlier palace scenes finished, not the Mathilde report.'}
M.rules['cop-638-sueleen-prior']={key='cop:638',steps={'cid'},
    reason='Sueleen’s exact mission dialogue confirms the earlier Cid briefing finished. It does not confirm the Iron Gate scene, battle or aftermath.'}
M.rules['cop-718-chains-journal']={key='cop:648',steps={'walnut','sewer','den'},
    reason='The fresh server journal has reached Flames in the Darkness after the Walnut Door, Sewer Entrance and Sealion’s Den scenes, in any order. The ring award and separate Safehold arrival are not required by this completion gate and are not inferred.'}
M.rules['cop-728-flames-journal']={key='cop:718',steps={'riverne','sueleen','palace','marble'},
    reason='The fresh server journal has reached Fire in the Eyes of Men after the Riverne gate, Sueleen, palace approach and Marble Bridge scenes finished.'}
M.rules['cop-738-fire-journal']={key='cop:728',steps={'shaft','cid','wait'},
    reason='The fresh server journal has reached Calm Before the Storm after the Shaft Entrance scene, first Cid report and return to Cid after the next Vana midnight. This is historical completion, not a new countdown or an inferred start/due timestamp.'}
M.rules['cop-718-sueleen-prior']={key='cop:718',steps={'riverne'},
    reason='Sueleen’s exact mission offer confirms the earlier Riverne gate scene finished, not this Sueleen scene or later checkpoints.'}
M.rules['cop-728-cid-prior']={key='cop:728',steps={'shaft','cid'},
    reason='Cid’s exact waiting reminder confirms the Shaft Entrance and first Cid report finished. This dialogue occurs before the Vana-midnight deadline and does not complete the wait or start a countdown.'}
-- Pinned7_4/7_5/8_1 mandatory postconditions. Crystal bits commit on
-- post-fight re-examination, before their scenes: never claim scene-finish proof.
M.rules['cop-748-calm-journal']={key='cop:738',steps={'boggelmann','cryptonberries','dalham','cid','sueleen'},
    reason='The fresh server journal has reached The Warrior’s Path after all three independent encounter follow-ups, Cid’s letters and Sueleen’s mission scene.'}
M.rules['cop-800-warrior-journal']={key='cop:748',steps={'gate','tenzen'},
    reason='The fresh server journal has reached Garden of Antiquity after the Iron Gate briefing, actual Tenzen victory, separate Sealion aftermath and Al’Taieu arrival scene.'}
M.rules['cop-818-garden-journal']={key='cop:800',steps={'gate','south','west','east','palace'},
    reason='The fresh server journal has reached A Fate Decided after the opening gate scene, re-examining each crystal after its required fight, and both palace scenes. The crystal receipt is not proof that its offered scene finished.'}
M.rules['cop-738-cid-encounters-prior']={key='cop:738',steps={'boggelmann','cryptonberries','dalham'},
    reason='Cid’s exact first report offer confirms all three independent encounter follow-ups, not the Cid report being offered or Sueleen.'}
M.rules['cop-738-cid-letters-prior']={key='cop:738',steps={'boggelmann','cryptonberries','dalham','cid'},
    reason='Cid’s exact follow-up reminder confirms all three encounter follow-ups and his letters, not Sueleen’s mission scene.'}
M.rules['cop-738-sueleen-prior']={key='cop:738',steps={'boggelmann','cryptonberries','dalham','cid'},
    reason='Sueleen’s exact mission offer requires Cid’s letters after all three encounter follow-ups. It does not finish the Sueleen scene being offered.'}
M.rules['cop-738-boggelmann-live-branch']={key='cop:738',steps={'boggelmann'},
    reason='The fresh same-packet mission and branch receipt confirms the Boggelmann follow-up and Vessel of Light award while this mission is current. It does not finish other encounters, the Cid report or Sueleen’s scene.'}
M.rules['cop-738-cryptonberries-live-branch']={key='cop:738',steps={'cryptonberries'},
    reason='The fresh same-packet mission and branch receipt confirms the Cryptonberry encounter follow-up while this mission is current. It does not finish other encounters, the Cid report or Sueleen’s scene.'}
M.rules['cop-738-dalham-live-branch']={key='cop:738',steps={'dalham'},
    reason='The fresh same-packet mission and branch receipt confirms the Dalham encounter follow-up while this mission is current. It does not finish other encounters, the Cid report or Sueleen’s scene.'}
M.rules['cop-800-south-live-branch']={key='cop:800',steps={'south'},
    reason='The fresh same-packet mission and branch receipt confirms the southern crystal re-examination after its required fight while this mission is current. It does not finish other branches or an offered crystal scene.'}
M.rules['cop-800-east-live-branch']={key='cop:800',steps={'east'},
    reason='The fresh same-packet mission and branch receipt confirms the eastern crystal re-examination after its required fight while this mission is current. It does not finish other branches or an offered crystal scene.'}
M.rules['cop-800-west-live-branch']={key='cop:800',steps={'west'},
    reason='The fresh same-packet mission and branch receipt confirms the western crystal re-examination after its required fight while this mission is current. It does not finish other branches or an offered crystal scene.'}
-- Final mainline mandatory history. Independent route/reward objectives stay manual.
M.rules['cop-828-fate-journal']={key='cop:818',steps={'ixghrah'},
    reason='The fresh server journal has reached When Angels Fall after Ixghrah’s defeat and the separate portal follow-up scene. It does not prove personal Quasilumin escort activity.'}
M.rules['cop-840-angels-journal']={key='cop:828',steps={'entry','race','battle','after','return'},
    reason='The fresh server journal has reached Dawn after the Garden entry, accepted race light, actual When Angels Fall victory, separate post-battle portal scene and Al’Taieu amulet-return scene. The optional Brands are not inferred.'}
M.rules['cop-850-dawn-journal']={key='cop:840',steps={'paradox','promathia','midnight','louverance','chebukkis','shikarees','jabbos','cid','palace','walnut','lufaise'},
    reason='The fresh server journal has reached The Last Verse after the briefing, actual Dawn victory, both aftermaths and the expired real Japanese-midnight wait, all five independent epilogue paths, palace, Marble Bridge story, Walnut Door and Lufaise ending scenes. Ring or pending drop delivery is not inferred. This is historical completion, not a timer start or new countdown.'}
M.rules['cop-840-cid-prior']={key='cop:840',steps={'paradox','promathia','midnight'},
    reason='Cid’s exact epilogue offer requires the Dawn victory and both aftermaths to have finished, with the real Japanese-midnight timer already expired. It does not complete Cid’s offered ending or any other epilogue path, grant a ring or start a countdown.'}
M.rules['cop-110-tower-journal']={key='cop:110',steps={'tower'},
    reason='The fresh server journal has reached The Rites of Life. The reviewed source starts it after the final tower scene.'}
M.rules['cop-118-rites-journal']={key='cop:110',steps={'tower','jeuno','doctor'},
    reason='The fresh server journal has reached Below the Arks, after The Rites of Life finishes.'}
-- Phoenix pinned ToAU01/02: mission0 is assigned at character creation.
-- Zero alone is NOT start/travel proof. Stable ferry ID now means reaching
-- Whitegate; it no longer claims a particular historical transport route.
M.rules['toau-0-permit-owned']={key='toau:0',steps={'permit'},
    reason='Your fresh ToAU journal and current Key Items confirm the Boarding Permit.'}
M.rules['toau-0-whitegate-ready']={key='toau:0',steps={'ferry'},
    reason='With the Boarding Permit, you are ready in Aht Urhgan Whitegate. This confirms arrival in the city, not which ferry you took.'}
M.rules['toau-0-completed-introduction']={key='toau:0',steps={'arrival'},
    reason='The fresh own completed Land of Sacred Serpents bit confirms the earlier finished Naja introduction, with the Supplies Package granted if missing or retained if already owned, and advancement to Immortal Sentries. It does not claim a ferry route, current package possession, delivery or a scene observed now. Active opening conflicts remain unknown.'}
M.rules['toau-1-opening-journal']={key='toau:0',steps={'permit','ferry','arrival'},
    reason='The fresh server journal has reached Immortal Sentries, after the Naja introduction awards the Supplies Package.'}
M.rules['toau-1-completed-registration']={key='toau:1',steps={'return'},
    reason='The fresh own completed Immortal Sentries bit confirms an earlier finished Naja registration, with the PSC Wildcat Badge granted if missing or retained if already owned, and advancement to President Salaheem. It does not infer package delivery from absence, portal use or current badge possession. Active registration conflicts remain unknown.'}
M.rules['toau-1-sentry-handover']={key='toau:1',steps={'deliver'},
    reason='An exact Immortal handover interaction was followed by the server’s package-removal update and own-player handover receipt. This confirms delivery only, not portal registration or Naja’s return.'}
M.rules['toau-2-registration-badge']={key='toau:1',steps={'deliver','return'},
    reason='The fresh journal has reached President Salaheem, and the PSC Wildcat Badge confirms registration.'}
-- Bounded early ToAU checkpoints: each is independent, never a whole checklist.
M.rules['toau-2-naja-locker-prior']={key='toau:2',steps={'naja'},
    reason='Naja’s exact follow-up dialogue confirms the earlier Mog Locker explanation finished.'}
M.rules['toau-2-completed-raillefal']={key='toau:2',steps={'raillefal'},
    reason='The fresh explicit completed mission bit confirms the Raillefal scene finished. It does not establish a historical JST wait.'}
-- Retained provenance only: a failed native trade can still advance Cacaroon's state.
M.rules['toau-3-cacaroon-payment-prior']={key='toau:3',steps={},
    reason='Retired prospective payment inference: mission state alone does not guarantee gil or item consumption. Existing saved checks are not rewritten.'}
-- Final-only explicit completion receipts. Waits, topics, and later side effects stay manual.
M.rules['toau-2-completed-readiness-prior']={key='toau:2',steps={'wait'},
    reason='Historical readiness only: this fresh explicit completed mission bit confirms its required timing and area-change gates had been satisfied before progression. It does not start or expire a clock, identify an active timing regime, reconstruct timestamps or prove that return occurred after the reset.'}
M.rules['toau-7-completed-readiness-prior']={key='toau:7',steps={'wait'},
    reason='Historical readiness only: this fresh explicit completed mission bit confirms its required timing and area-change gates had been satisfied before progression. It does not start or expire a clock, identify an active timing regime, reconstruct timestamps or prove that return occurred after the reset.'}
M.rules['toau-10-completed-readiness-prior']={key='toau:10',steps={'wait'},
    reason='Historical readiness only: this fresh explicit completed mission bit confirms its required timing and area-change gates had been satisfied before progression. It does not start or expire a clock, identify an active timing regime, reconstruct timestamps or prove that return occurred after the reset.'}
M.rules['toau-17-completed-readiness-prior']={key='toau:17',steps={'wait'},
    reason='Historical readiness only: this fresh explicit completed mission bit confirms its required timing and area-change gates had been satisfied before progression. It does not start or expire a clock, identify an active timing regime, reconstruct timestamps or prove that return occurred after the reset.'}
M.rules['toau-23-completed-readiness-prior']={key='toau:23',steps={'wait'},
    reason='Historical readiness only: this fresh explicit completion bit confirms the server allowed the final platform scene. It does not independently establish a zone change, its order, the timing regime, or elapsed waiting. It does not start or expire any clock.'}
M.rules['toau-24-completed-readiness-prior']={key='toau:24',steps={'wait'},
    reason='Historical readiness only: this fresh explicit completion bit confirms the server allowed Naja’s final scene. It does not independently establish a zone change, its order, the timing regime, or elapsed waiting. It does not start or expire any clock.'}
M.rules['toau-24-naja-ready-prior-scene']={key='toau:24',steps={'wait'},
    reason='The exact Naja scene offer means the server considers you ready for Playing the Part. Finish the conversation yourself; this is not a timer, zone-change, or mission-completion receipt.'}
M.rules['toau-32-completed-readiness-prior']={key='toau:32',steps={'wait'},
    reason='Historical readiness only: this fresh explicit completion bit confirms the server allowed the Sentinels’ Honor scene. It does not independently establish a zone change, elapsed waiting, or when the date changed; it does not start or expire a clock.'}
M.rules['toau-37-completed-readiness-prior']={key='toau:37',steps={'wait'},
    reason='Historical readiness only: this fresh explicit completion bit confirms the server allowed the teahouse scene. It does not independently establish elapsed waiting, a zone change or its order, and does not start or expire a clock.'}
M.rules['toau-39-completed-readiness-prior']={key='toau:39',steps={'wait'},
    reason='Historical readiness only: this fresh explicit completion bit confirms the server allowed Pherimociel’s ready departure scene. It does not independently establish elapsed waiting, a zone change or its order, and does not start or expire a clock.'}
M.rules['toau-3-teahouse-offer-temple-prior']={key='toau:3',steps={'temple'},
    reason='The exact teahouse scene opening confirms the required earlier Walahra Temple scene finished. It does not confirm this teahouse scene finished or that Raillefal’s Letter was received.'}
M.rules['toau-3-completed-temple-prior']={key='toau:3',steps={'temple'},
    reason='Historical catch-up: the fresh completed Knight of Gold bit confirms the Walahra Temple approach scene required before the final teahouse scene. Nadeey dialogue and a generic scene acknowledgement are not this prerequisite.'}
M.rules['toau-3-completed-teahouse']={key='toau:3',steps={'teahouse'},
    reason='The fresh explicit completed Knight of Gold bit confirms the final teahouse scene and historical Raillefals Letter award. It does not independently prove every topic selection or current possession of the letter.'}
M.rules['toau-4-completed-halver']={key='toau:4',steps={'halver'},
    reason='The fresh explicit completed mission bit confirms the Raillefal’s Letter handover finished, including the alternate Chateau access route.'}
M.rules['toau-5-completed-palace']={key='toau:5',steps={'palace'},
    reason='The fresh explicit completed mission bit confirms the Ru’Lude palace scene finished. It does not establish a historical wait or receipt of optional coins.'}
M.rules['toau-6-completed-naja']={key='toau:6',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms the final Westerly Winds Naja report finished. It does not establish current reward possession or the following wait.'}
M.rules['toau-7-completed-report']={key='toau:7',steps={'report'},
    reason='The fresh explicit completed mission bit confirms the A Mercenary Life reception scene finished. It does not independently prove topic choices, historical waiting or the area change.'}
M.rules['toau-8-completed-ruins']={key='toau:8',steps={'ruins'},
    reason='The fresh explicit completed mission bit confirms the Alzadaal scouting scene and historical Astral Compass award. It does not establish current possession or a travel route.'}
M.rules['toau-9-completed-naja']={key='toau:9',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms Naja’s Astral Waves report scene finished. It does not establish the subsequent timer or elapsed waiting.'}
M.rules['toau-10-completed-naja']={key='toau:10',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms the Imperial Schemes reception-area scene finished. It does not separately establish the historical wait, area change, optional Naja dialogue or discussion choice.'}
M.rules['toau-11-pyopyoroon-prior-scene']={key='toau:11',steps={'pyopyoroon'},
    reason='Pyopyoroon’s exact Nashmau reminder or accepted acid-trade scene confirms the earlier conversation finished. This is prior-conversation evidence only: it does not prove the current scene finished, the acid was consumed, or Spectral Scent was awarded.'}
M.rules['toau-11-completed-pyopyoroon-prior']={key='toau:11',steps={'pyopyoroon'},
    reason='Historical catch-up: the fresh completed Royal Puppeteer bit confirms the prerequisite Pyopyoroon conversation on the reviewed mission route. That conversation unlocks the mandatory acid trade; this is not a live interaction receipt or proof of current item possession.'}
M.rules['toau-12-headstone-prior-scene']={key='toau:12',steps={'headstone'},
    reason='The exact postbattle headstone scene offered during Lost Kingdom confirms the earlier headstone introduction finished. It does not confirm this scene finished, a personal spawn or kill, coin receipt or current possession, or mission completion.'}
M.rules['toau-12-completed-headstone-prior']={key='toau:12',steps={'headstone'},
    reason='Historical catch-up: the fresh completed Lost Kingdom bit confirms the prerequisite headstone introduction on the reviewed mission route. Its state unlocks the encounter and final recheck; this is not live scene, spawn, or current key-item evidence.'}
M.rules['toau-11-completed-spectral-scent']={key='toau:11',steps={'spectral_scent'},
    reason='The fresh explicit completed mission bit confirms the historical Vial of Spectral Scent award. It does not establish current possession or subsequent trade-item consumption.'}
M.rules['toau-12-completed-jazaraat']={key='toau:12',steps={'jazaraat'},
    reason='The fresh explicit completed mission bit confirms the Jazaraat battle and headstone recheck ending in the historical Ephramadian Gold Coin award. It does not establish current possession.'}
M.rules['toau-13-completed-naja']={key='toau:13',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms the Naja report scene sending you toward the Black Coffin.'}
M.rules['toau-14-completed-ship-prior']={key='toau:14',steps={'ship'},
    reason='Historical catch-up: the fresh completed Black Coffin bit confirms the prerequisite ship introduction on the reviewed mission route. Its completed state is required for successful instance progress; this is not live boarding or current coin evidence.'}
M.rules['toau-14-completed-fight-prior']={key='toau:14',steps={'fight'},
    reason='Historical catch-up: the fresh completed Black Coffin bit confirms the required instance victory before the Reef and Nashmau aftermath. The captain surrenders at 20 percent HP or below; this does not claim a captain kill, every second-wave enemy killed, or a live battle result.'}
M.rules['toau-16-naja-approval-prior-scene']={key='toau:16',steps={'naja'},
    reason='Naja’s exact Guests of the Empire follow-up confirms her earlier approval is complete. This proves only prior approval, not current equipment, optional dress-up choices, palace entry, audience completion or reward delivery.'}
M.rules['toau-16-palace-dress-prior-scene']={key='toau:16',steps={'naja','dress'},
    reason='The exact Imperial Whitegate audience offer requires Naja’s earlier approval, and confirms the palace accepted the outfit and empty main and sub slots at that check. It does not claim the outfit remains equipped, that the audience finished, or that rewards or mission completion were received.'}
M.rules['toau-16-completed-naja-prior']={key='toau:16',steps={'naja'},
    reason='Historical catch-up: the fresh completed Guests of the Empire bit confirms Naja’s prior approval, required for the palace audience. It does not prove optional dress-up choices or current equipment.'}
M.rules['toau-17-completed-naja']={key='toau:17',steps={'naja'},
    reason='The fresh explicit completed Passing Glory bit confirms the final scene finished. It does not independently establish the historical wait, its Vana-day versus JST regime, area change or discussion choice.'}
M.rules['toau-14-completed-aftermath']={key='toau:14',steps={'aftermath'},
    reason='The fresh explicit completed mission bit confirms the Reef and Nashmau follow-up scenes finished, not merely instance victory.'}
M.rules['toau-15-completed-naja']={key='toau:15',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms the Ghosts of the Past scene finished. It does not establish an optional dress-up selection.'}
M.rules['toau-16-completed-audience']={key='toau:16',steps={'audience'},
    reason='The fresh explicit completed mission bit confirms the palace audience and historical Imperial Mythril Piece award. It does not establish current possession or the following wait.'}
M.rules['toau-18-completed-teahouse']={key='toau:18',steps={'teahouse'},
    reason='The fresh explicit completed mission bit confirms the Sweets for the Soul teahouse scene finished, not merely scene opening or optional Abquhbah conversation.'}
M.rules['toau-19-aydeewa-arrival-prior-scene']={key='toau:19',steps={'arrival'},
    reason='The exact Aydeewa investigation-point scene confirms the earlier entry scene finished. It proves only prior arrival-scene completion, not the current investigation scene, mission completion or any later return.'}
M.rules['toau-19-completed-arrival-prior']={key='toau:19',steps={'arrival'},
    reason='Historical catch-up: the fresh completed Teahouse Tumult bit confirms the prerequisite Aydeewa entry scene, whose finished state enables the final investigation. This is not a live zone-entry or scene-finish signal.'}
M.rules['toau-21-navukgo-arrival-prior-scene']={key='toau:21',steps={'arrival'},
    reason='The exact Decorative Bronze Gate introduction requires the earlier Navukgo entry scene to have finished. This offer does not finish the gate scene, enter or win the battlefield, or complete the mission.'}
M.rules['toau-21-completed-arrival-prior']={key='toau:21',steps={'arrival'},
    reason='Historical catch-up: the fresh completed Shield of Diplomacy bit confirms the prerequisite Navukgo entry scene on the reviewed mission route, not merely reaching the zone.'}
M.rules['toau-21-completed-gate-prior']={key='toau:21',steps={'gate'},
    reason='Historical catch-up: the fresh completed Shield of Diplomacy bit confirms the prerequisite gate scene and required entry state. It does not claim live battlefield entry, optional choices or subsequent rewards.'}
M.rules['toau-23-completed-naja']={key='toau:23',steps={'naja'},
    reason='The fresh explicit completed Foiled Ambition bit confirms the final reception-platform scene and historical five Imperial Gold Pieces award. It does not prove current possession, optional dialogue, the prior wait or the following timer regime.'}
M.rules['toau-19-completed-investigate']={key='toau:19',steps={'investigate'},
    reason='The fresh explicit completed mission bit confirms the final Teahouse Tumult investigation scene finished. It does not separately check arrival.'}
M.rules['toau-20-completed-naja']={key='toau:20',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms the Finders Keepers reception-platform scene finished, not merely approach or scene opening.'}
M.rules['toau-21-completed-battle']={key='toau:21',steps={'battle'},
    reason='The fresh explicit completed mission bit confirms the Shield of Diplomacy victory and mission exit scene finished. It does not separately check arrival, gate entry or post-completion wardrobe rewards.'}
M.rules['toau-22-completed-naja']={key='toau:22',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms the Social Graces scene finished. It does not establish optional topic choices or the following wait, zone change or timer expiry.'}
M.rules['toau-24-completed-naja']={key='toau:24',steps={'naja'},
    reason='The fresh explicit completed Playing the Part bit confirms Naja’s final scene finished. It does not independently prove the historical wait, its Vana-day versus JST regime, area change or reminder dialogue.'}
M.rules['toau-28-completed-door-prior']={key='toau:28',steps={'door'},
    reason='Historical catch-up: the fresh completed Puppet in Peril bit confirms the prerequisite Ornamental Door introduction on the reviewed mission route. Its finished state is required for unfinished participants to enter the battlefield; this is not a live door or battle-entry receipt.'}
M.rules['toau-29-cutter-reef-prior-scene']={key='toau:29',steps={'reef'},
    reason='The exact Cutter approach scene requires the earlier Reef arrival scene to have finished. This does not identify a travel route, finish the dock scene, or award the permit.'}
M.rules['toau-29-completed-reef-prior']={key='toau:29',steps={'reef'},
    reason='Historical catch-up: the fresh completed Prevalence of Pirates bit confirms the prerequisite Arrapago Reef arrival scene, whose finished state enables the ship scene. It does not identify a travel route or prove current permit possession.'}
M.rules['toau-25-completed-palace']={key='toau:25',steps={'palace'},
    reason='The fresh explicit completed mission bit confirms the Seal of the Serpent palace scene finished. It does not establish current equipment state or an optional selection.'}
M.rules['toau-26-completed-investigate']={key='toau:26',steps={'investigate'},
    reason='The fresh explicit completed mission bit confirms the Misplaced Nobility investigation scene finished, not merely arrival or scene opening.'}
M.rules['toau-27-completed-temple']={key='toau:27',steps={'temple'},
    reason='The fresh explicit completed mission bit confirms the Bastion of Knowledge temple-approach scene finished. Naja reminder dialogue is not completion.'}
M.rules['toau-28-completed-battle']={key='toau:28',steps={'battle'},
    reason='The fresh explicit completed mission bit confirms the Puppet in Peril victory and mission exit scene finished. It does not separately check approach, entry or post-completion wardrobe rewards.'}
M.rules['toau-29-completed-ship']={key='toau:29',steps={'ship'},
    reason='The fresh explicit completed mission bit confirms the Prevalence of Pirates ship scene finished and its permit was awarded. It does not establish current possession or earlier arrival steps.'}
M.rules['toau-30-completed-entry-prior']={key='toau:30',steps={'entry'},
    reason='Historical catch-up: the fresh completed Shades of Vengeance bit confirms required instance participation before the Mire aftermath. It does not prove current permit possession or impose first-time permit requirements on later helpers.'}
M.rules['toau-30-completed-battle-prior']={key='toau:30',steps={'battle'},
    reason='Historical catch-up: the fresh completed Shades of Vengeance bit confirms the instance success required for the final Mire scene. It does not imply a fixed kill count, all ten enemies killed, or success from the shared exit scene alone.'}
M.rules['toau-33-completed-ship-prior']={key='toau:33',steps={'ship'},
    reason='Historical catch-up: the fresh completed Testing the Waters bit confirms the accepted ship passage leading to Talacca Cove. It does not prove current coin possession, repeat a declined branch or infer unrelated travel.'}
M.rules['toau-33-completed-cove']={key='toau:33',steps={'cove'},
    reason='The fresh explicit completed Testing the Waters bit confirms the final Talacca Cove scene and historical Percipient Eye award. It does not prove current Eye or coin possession.'}
M.rules['toau-34-completed-entry-prior']={key='toau:34',steps={'entry'},
    reason='Historical catch-up: the fresh completed Legacy of the Lost bit confirms required battlefield participation before its victory and exit scene. It does not impose a current Percipient Eye gate or claim live entry evidence.'}
M.rules['toau-30-completed-aftermath']={key='toau:30',steps={'aftermath'},
    reason='The fresh explicit completed mission bit confirms the Shades of Vengeance final Caedarva Mire return scene finished, not merely instance success or exit. It does not infer kill counts, replacement permits or timer expiry.'}
M.rules['toau-31-completed-naja']={key='toau:31',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms the In the Blood final Naja scene and reward delivery completed. It does not establish current item possession, following timer setup, waiting or zone change.'}
M.rules['toau-32-completed-naja']={key='toau:32',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms the Sentinels Honor final Naja scene finished, not waiting or the area change.'}
M.rules['toau-34-completed-battle']={key='toau:34',steps={'battle'},
    reason='The fresh explicit completed mission bit confirms the Legacy of the Lost battlefield victory and exit scene finished, not merely entry, battle success alone or post-completion wardrobe rewards.'}
M.rules['toau-35-hazhalm-arrival-prior-scene']={key='toau:35',steps={'arrival'},
    reason='The exact Entry Gate scene requires the earlier Hazhalm arrival scene to have finished. This offer does not finish the gate scene, exchange key items, or advance the mission.'}
M.rules['toau-39-pherimociel-ready-prior-scene']={key='toau:39',steps={'wait'},
    reason='Pherimociel’s exact ready ship offer confirms the server allowed departure. It does not establish a zone change or elapsed timer, whether you accepted, travel to Wajaom, or mission completion.'}
M.rules['toau-35-completed-arrival-prior']={key='toau:35',steps={'arrival'},
    reason='Historical catch-up: the fresh completed Gaze of the Saboteur bit confirms the Hazhalm arrival scene required before the final Entry Gate scene. This is not live scene-finish evidence or proof of current key item possession.'}
M.rules['toau-36-completed-approach-prior']={key='toau:36',steps={'naja'},
    reason='Historical catch-up: the fresh completed Path of Blood bit confirms the second-platform approach scene required before the forced transition and final Whitegate follow-up. It does not prove a separate Naja conversation or the following wait.'}
M.rules['toau-39-completed-departure-prior']={key='toau:39',steps={'pherimociel'},
    reason='Historical catch-up: the fresh completed Unraveling Reason bit confirms the accepted Pherimociel departure required before the three Wajaom scenes. The optional ship-not-ready reminder, a declined offer and generic scene acknowledgements do not prove departure.'}
M.rules['toau-35-completed-gate']={key='toau:35',steps={'gate'},
    reason='The fresh explicit completed mission bit confirms the Hazhalm Entry Gate scene exchanged the Percipient Eye for the Luminian Dagger. It records the historical exchange, not current possession.'}
M.rules['toau-36-completed-followup']={key='toau:36',steps={'followup'},
    reason='The fresh explicit completed mission bit confirms the second Path of Blood Whitegate scene finished, not merely its first scene or subsequent timer setup and expiry.'}
M.rules['toau-37-completed-teahouse']={key='toau:37',steps={'teahouse'},
    reason='The fresh explicit completed mission bit confirms the Shaharat Teahouse Stirrings of War scene finished and the Allied Council Summons was awarded. It does not establish current possession, waiting or optional Naja dialogue.'}
M.rules['toau-38-completed-council']={key='toau:38',steps={'council'},
    reason='The fresh explicit completed mission bit confirms the Allied Rumblings council scene finished, not the next wait or area change.'}
M.rules['toau-39-completed-scenes']={key='toau:39',steps={'scenes'},
    reason='The fresh explicit completed mission bit confirms the third Unraveling Reason arrival scene finished, not the initial arrival, Pherimociel conversation or wait.'}
M.rules['toau-40-completed-rodin']={key='toau:40',steps={'rodin'},
    reason='The fresh explicit completed mission bit confirms the accepted Rodin-Comidin scene and historical Nyzul Isle Route award, not current possession.'}
M.rules['toau-41-completed-lamp-prior']={key='toau:41',steps={'lamp'},
    reason='Historical catch-up: the fresh completed Path of Darkness bit confirms the accepted lamp scene required for the participant status advanced by instance success. It does not prove current Nyzul Isle Route possession or impose registration requirements on helpers.'}
M.rules['toau-41-completed-entry-prior']={key='toau:41',steps={'seal'},
    reason='Historical catch-up: the fresh completed Path of Darkness bit confirms instance participation before its success and return scene. It does not prove personal registration, current key items or a live Runic Seal interaction.'}
M.rules['toau-41-completed-battle-prior']={key='toau:41',steps={'battle'},
    reason='Historical catch-up: the fresh completed Path of Darkness bit confirms the instance success required for its final return scene. Opening Amnaf stages, a generic exit acknowledgement or Naja failure do not establish this checkpoint.'}
M.rules['toau-43-completed-lamp-prior']={key='toau:43',steps={'lamp'},
    reason='Historical catch-up: the fresh completed Nashmeiras Plea bit confirms the accepted lamp scene required for the participant status advanced by instance success. It does not prove current Mythril Mirror possession or require each helper to register.'}
M.rules['toau-43-completed-battle-prior']={key='toau:43',steps={'battle'},
    reason='Historical catch-up: the fresh completed Nashmeiras Plea bit confirms final instance success before the Alzadaal return scene, not merely the Raubahn and Razfahd stage or an exit acknowledgement.'}
M.rules['toau-41-completed-return']={key='toau:41',steps={'return'},
    reason='The fresh explicit completed mission bit confirms the Path of Darkness Alzadaal return scene finished, not merely instance entry or victory and not later wardrobe rewards.'}
M.rules['toau-42-completed-naja']={key='toau:42',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms the Fangs of the Lion Naja approach scene and historical Mythril Mirror award, not current possession.'}
M.rules['toau-43-completed-return']={key='toau:43',steps={'return'},
    reason='The fresh explicit completed mission bit confirms the Nashmeiras Plea Alzadaal aftermath scene finished, not merely instance entry or victory and not later wardrobe rewards.'}
M.rules['toau-44-completed-naja']={key='toau:44',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms the Ragnarok Naja reception scene finished, not merely the final battle.'}
M.rules['toau-45-completed-palace']={key='toau:45',steps={'palace'},
    reason='The fresh explicit completed Imperial Coronation bit confirms the final coronation scene only. It does not prove ring choice, Imperial Standard delivery, current reward possession or current palace attire; optional reward grants may be declined or fail separately.'}
M.rules['toau-46-completed-naja']={key='toau:46',steps={'naja'},
    reason='The fresh explicit completed mission bit confirms the final Naja scene and successful historical Glory Crown delivery, not current possession, coronation ring choice or later wardrobe rewards.'}
-- Pinned city-mission downstream offers prove only prior completed acts.
M.rules['sandoria-16-halver-hall-prior']={key='sandoria:16',steps={'accept','hall'},reason='Halver’s exact mission follow-up confirms the earlier assignment, Halver briefing and Great Hall scene. It does not complete the offered conversation or Dreamrose objective.'}
M.rules['sandoria-16-halver-rose-prior']={key='sandoria:16',steps={'accept','hall','rose'},reason='Halver’s exact Dreamrose follow-up confirms the earlier Great Hall scene and required post-battle Dreamrose re-examination. It does not finish this conversation or the final return scene, or prove current possession.'}
M.rules['windurst-3-tosuka-brief-prior']={key='windurst:3',steps={'accept','brief'},reason='Tosuka-Porika’s exact Nanaa reminder confirms the earlier accepted assignment and finished library briefing. It does not confirm accepting Nanaa’s request, receiving a key item or any later scene.'}
M.rules['windurst-3-nanaa-coral-prior']={key='windurst:3',steps={'accept','brief','monocle','coral'},reason='Nanaa Mihgo’s exact coral-exchange offer confirms the earlier library briefing, accepted monocle request and coral discovery. It does not finish this exchange, confirm the Hideout Key or any later scene.'}
M.rules['windurst-3-nanaa-key-prior']={key='windurst:3',steps={'accept','brief','monocle','coral','key'},reason='Nanaa Mihgo’s exact hideout reminder confirms the earlier briefing, accepted monocle request, coral discovery and completed hideout-key exchange. It does not prove current item possession or the hideout scene.'}
M.rules['windurst-3-nanaa-hideout-prior']={key='windurst:3',steps={'accept','brief','monocle','coral','key','hideout'},reason='Nanaa Mihgo’s exact House of the Hero reminder confirms the earlier hideout scene and its required prerequisites. It does not confirm the House of the Hero scene or final report.'}
M.rules['windurst-3-tosuka-hero-prior']={key='windurst:3',steps={'accept','brief','monocle','coral','key','hideout','hero'},reason='Tosuka-Porika’s exact final-report offer confirms the earlier House of the Hero scene and its required prerequisites. It does not finish this final report.'}
M.rules['sandoria-11-chalvatot-prior']={key='sandoria:11',steps={'accept','chateau'},reason='The exact first-clear Chalvatot offer confirms the accepted assignment and finished chateau entry scene. The earlier trade callback can advance despite failed consumption, so the Crystal Bass delivery remains manual. It does not finish this report or establish a repeat run.'}
M.rules['zilart-0-completed-opening']={key='zilart:0',steps={'norg'},reason='The fresh own New Frontier completion bit confirms the finished Norg opening scene, including a resumed introduction. It does not mark the nation report, imply a scene observed now or backfill other missions.'}
M.rules['zilart-4-completed-door']={key='zilart:4',steps={'door'},reason='The fresh own Welcome t\'Norg completion bit confirms the finished Oaken Door mission scene. It does not backfill the opening or nation report, or claim a scene observed now.'}
M.rules['zilart-6-completed-key-scene']={key='zilart:6',steps={'key'},reason='The fresh own Chieftainess completion bit confirms the finished Jakoh mission scene. The Sacrificial Chamber Key was granted if missing or retained if already owned. This does not claim current possession, a newly observed scene or earlier prerequisite completion.'}
M.rules['zilart-8-completed-battle-scenes']={key='zilart:8',steps={'battle'},reason='The fresh own Temple of Uggalepih completion bit confirms the credited battlefield victory and both finished aftermath scenes. It does not prove the access route, a fight or scene observed now, current Key Items, or progress in another mission.'}
M.rules['zilart-12-completed-antica-victory']={key='zilart:12',steps={'battle'},reason='The fresh own Through the Quicksand Caves completion bit confirms the credited Antica battlefield victory and its finished victory scene. It does not prove the approach route, pedestal use, a fight or scene observed now, or progress in another mission.'}
local zilart_headstone_steps={'water','ice','earth','fire','wind','lightning','light'}
M.rules['zilart-10-completed-headstone-fragments']={key='zilart:10',steps=zilart_headstone_steps,reason='The fresh own Headstone Pilgrimage completion bit confirms all seven headstone fragments. It does not prove Dark Fragment, the route or fight order, a kill or key-item pickup observed now, or continued possession.'}
local zilart_pedestal_steps={'darkness','earth','fire','ice','light','lightning','water','wind'}
M.rules['zilart-14-completed-pedestal-placements']={key='zilart:14',steps=zilart_pedestal_steps,reason='The fresh own Chamber of Oracles completion bit confirms the historical eight pedestal placements and finished closing scene. It does not prove a particular order, entrance route or dialogue, current Key Items, or any placement observed now.'}
M.rules['zilart-16-completed-battle-scene']={key='zilart:16',steps={'tower','battle'},reason='The fresh own Return to Delkfutt’s Tower completion bit confirms the required finished pre-battle Stellar Fulcrum arrival, credited named victory and finished aftermath. It does not prove a particular path, optional Aldo or Lower Tower scenes, wardrobe reward, or an action observed now.'}
M.rules['zilart-18-completed-oaken-scene']={key='zilart:18',steps={'gilgamesh'},reason='The fresh own Ro Maeve completion bit confirms the finished Oaken Door mission scene. It does not mark optional Aldo dialogue, earlier missions, battles or travel routes, and is not a scene observed now.'}
M.rules['zilart-22-completed-oaken-scene']={key='zilart:22',steps={'gilgamesh'},reason='The fresh own Hall of the Gods completion bit confirms the finished Oaken Door mission scene for the Rabao lead. It does not mark preceding gate scenes, travel, battles or other missions, and is not a scene observed now.'}
M.rules['zilart-23-maryoh-papyrus-prior']={key='zilart:23',steps={'maryoh','vessel'},reason='The exact own active Maryoh Papyrus turn-in offer requires personal Scrap of Papyrus obtained after the credited Ancient Vessel encounter. It does not finish this offered exchange, prove a route or identify the final blow.'}
M.rules['zilart-23-maryoh-crystal-prior']={key='zilart:23',steps={'maryoh','vessel','crystal'},reason='The exact own active Maryoh post-exchange reminder requires her finished Papyrus exchange for the Cerulean Crystal. It does not prove current item possession, a Circle or grate scene, or a finished mission.'}
local zilart_crystal_steps={'maryoh','vessel','crystal','circle'}
M.rules['zilart-23-completed-crystal-route']={key='zilart:23',steps=zilart_crystal_steps,reason='The fresh own Mithra and the Crystal completion bit confirms the historical Crystal-gated Circle scene. The reviewed normal grant path requires accepting Maryoh\'s request, credited Ancient Vessel progress and personal Scrap of Papyrus, then turning the Scrap in to Maryoh. This does not prove a particular path, the Cermet Grate scene, a final blow, continued Key Items possession, or a scene observed now.'}
M.rules['zilart-20-completed-gate-scene']={key='zilart:20',steps={'hall'},reason='The fresh own Temple of Desolation completion bit confirms the finished sealed-gate mission scene in the Hall of the Gods. It does not assert a particular approach route, earlier missions, travel, battles or a scene observed now.'}
M.rules['zilart-24-completed-arrival-scene']={key='zilart:24',steps={'sky'},reason='The fresh own Gate of the Gods completion bit confirms the finished arrival scene in Ru Aun Gardens. It does not claim a particular portal route, earlier missions, battles or a scene observed now.'}
local zilart_ark_steps={'shrine','angels','shards'}
local zilart_sealed_steps={'norg','shrine'}
M.rules['zilart-26-completed-ark-angel-credit']={key='zilart:26',steps=zilart_ark_steps,reason='The fresh own Ark Angels completion bit confirms the historical mission briefing and all five credited Ark Angel shards. It does not identify the arena route, individual kills versus Divine Might, a quest earring, or current Key Items.'}
M.rules['zilart-27-completed-sealed-shrine-scenes']={key='zilart:27',steps=zilart_sealed_steps,reason='The fresh own Sealed Shrine completion bit confirms the historical Oaken Door briefing and the finished Lion arrival scene. It does not prove the chosen entrance, optional Aldo dialogue, or a scene observed now.'}
M.rules['zilart-28-completed-nexus-victory']={key='zilart:28',steps={'battle'},reason='The fresh own Celestial Nexus completion bit confirms the historical credited victory and finished aftermath. It does not prove the approach route, another player\'s credit, or a battle or scene observed now.'}
M.rules['zilart-30-completed-ending']={key='zilart:30',steps={'norg','jeuno','ending'},reason='The fresh own Awakening completion bit with The Last Verse current confirms the historical combined ending. It requires both opening scene flags, which can be retained on replay. This does not prove a new replay scene, a travel route, an earring grant or a finished Apocalypse Nigh.'}
M.rules['zilart-10-dark-owned']={key='zilart:10',steps={'dark'},reason='The Dark Fragment is currently in your Key Items while Headstone Pilgrimage is current. This confirms only this possession checkpoint, not a newly observed battle, another fragment or a later scene.'}
-- Explicit pinned CoP successor graph; NOT numeric ordering or completion flags.
-- Compile immutable key/step unions and truthful provenance once at module load.
-- Only independently reviewed historical journal rules belong in this allowlist.
-- This isolated reconciliation adds only cop368/safehold at418
-- to the historical ancestor step sets. Road Forks climb remains manual.
-- Branch reconciliation explicitly adds only Hinaree23 to the350 rule and
-- the16 required Three Paths commits to the578 rule; no live nibble rules.
local cop_ancestor_rules={}
do
    local parents={
        [118]=110,
        [128]=118,
        [138]=128,
        [218]=138,
        [228]=218,
        [238]=228,
        [248]=238,
        [258]=248,
        [318]=258,
        [325]=318,
        [350]=325,
        [358]=350,
        [368]=358,
        [418]=368,
        [428]=418,
        [438]=428,
        [448]=438,
        [518]=448,
        [530]=518,
        [578]=530,
        [618]=578,
        [628]=618,
        [638]=628,
        [648]=638,
        [718]=648,
        [728]=718,
        [738]=728,
        [748]=738,
        [800]=748,
        [818]=800,
        [828]=818,
        [840]=828,
        [850]=840,
    }
    local nodes={110,118,128,138,218,228,238,248,258,318,325,350,358,368,418,428,438,448,518,530,578,618,628,638,648,718,728,738,748,800,818,828,840,850}
    local proofs={
        {128,'cop-128-arks-journal'},
        {138,'cop-138-three-lights-journal'},
        {218,'cop-218-arrival-journal'},
        {218,'cop-218-invitation-journal'},
        {228,'cop-228-lost-city-journal'},
        {238,'cop-238-distant-beliefs-journal'},
        {248,'cop-248-eternal-melody-journal'},
        {258,'cop-258-ancient-vows-journal'},
        {318,'cop-318-wyrmking-journal'},
        {325,'cop-325-vessel-journal'},
        {350,'cop-350-road-forks-journal'},
        {358,'cop-358-tending-journal'},
        {368,'cop-368-darkness-journal'},
        {418,'cop-418-sheltering-journal'},
        {428,'cop-428-savage-journal'},
        {438,'cop-438-worship-journal'},
        {448,'cop-448-slanderous-journal'},
        {518,'cop-518-tumult-journal'},
        {530,'cop-530-desires-journal'},
        {578,'cop-578-three-paths-journal'},
        {618,'cop-618-verse-journal'},
        {628,'cop-628-place-journal'},
        {638,'cop-638-questions-journal'},
        {648,'cop-648-feared-journal'},
        {718,'cop-718-chains-journal'},
        {728,'cop-728-flames-journal'},
        {738,'cop-738-fire-journal'},
        {748,'cop-748-calm-journal'},
        {800,'cop-800-warrior-journal'},
        {818,'cop-818-garden-journal'},
        {828,'cop-828-fate-journal'},
        {840,'cop-840-angels-journal'},
        {850,'cop-850-dawn-journal'},
        {118,'cop-118-rites-journal'},
    }
    local data=require('mission_data')
    for _,raw in ipairs(nodes)do
        local lineage={[raw]=true};local node=raw
        while parents[node]do node=parents[node];lineage[node]=true end
        local groups,order={},{}
        for _,proof in ipairs(proofs)do
            local rule=M.rules[proof[2]]
            if lineage[proof[1]] and rule.key~='cop:'..raw then
                local group=groups[rule.key]
                if not group then group={steps={},seen={}};groups[rule.key]=group;order[#order+1]=rule.key end
                for _,step in ipairs(rule.steps)do
                    if not group.seen[step]then group.seen[step]=true;group.steps[#group.steps+1]=step end
                end
            end
        end
        cop_ancestor_rules[raw]={}
        for _,key in ipairs(order)do
            local id='cop-ancestor-'..raw..'-'..key:sub(5)
            local actual=data.by_key['cop:'..raw];local prior=data.by_key[key]
            M.rules[id]={key=key,steps=groups[key].steps,observed_current=raw,
                reason='Verified later story progress at '..actual.name..' ('..raw..') confirms these required earlier checkpoints in '..prior.name..'. This is historical catch-up, not a scene observed now or proof of optional routes/items.'}
            cop_ancestor_rules[raw][#cop_ancestor_rules[raw]+1]=id
        end
    end
end
local function valid_owner(owner)return type(owner)=='string' and owner~='' end
local function integer(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
function M.bind(c,owner)
    -- Readiness is session-only. Keep durable evidence while login/settings
    -- identity is unavailable, but do not show or apply it in that interval.
    owners[c]=valid_owner(owner) and owner or nil
    if not valid_owner(owner)then return false end
    local q=c.mission_step_detection
    if type(q)=='table' and q.owner==owner and type(q.observations)=='table'then return false end
    -- An identity change must not import another character's detected checks.
    -- Manual checklists remain governed by the existing character settings.
    for _,r in pairs(type(c.mission_steps)=='table' and c.mission_steps or {})do
        if type(r)=='table' and type(r.detected)=='table'then
            for id,e in pairs(r.detected)do
                if type(e)=='table' and M.rules[e.rule_id]then r.detected[id]=nil end
            end
        end
    end
    c.mission_step_detection={owner=owner,observations={},manual_overrides={}};return true
end
local function observation(c,key,step)
    local q=c.mission_step_detection
    if type(q)~='table' or not valid_owner(q.owner) or owners[c]~=q.owner or type(q.observations)~='table'then return end
    local rows=q.observations[key];local row=type(rows)=='table' and rows[step]
    if type(row)~='table' or row.owner~=q.owner then return end
    local rule=M.rules[row.rule_id]
    if not rule or rule.key~=key then return end
    for _,id in ipairs(rule.steps)do if id==step then return row,rule end end
end
local function overridden(c,key,step)
    local q=c.mission_step_detection
    local rows=type(q)=='table' and type(q.manual_overrides)=='table' and q.manual_overrides[key]
    return type(rows)=='table' and rows[step]==true
end
function M.suppress(c,key,step)
    require('immortal_handover_detection').cancel(c,key)
    local q=c.mission_step_detection
    if type(q)~='table' or owners[c]~=q.owner or not valid_owner(q.owner)then return false end
    q.manual_overrides=type(q.manual_overrides)=='table' and q.manual_overrides or {}
    q.manual_overrides[key]=type(q.manual_overrides[key])=='table' and q.manual_overrides[key] or {}
    q.manual_overrides[key][step]=true
    local row=observation(c,key,step);if row then row.status='dismissed' end
    return true
end
function M.pending(c,key)
    local out={}
    if require('mission_assist').helping(c,key)then return out end
    local v=Steps.view(c,key);if not v then return out end
    for _,step in ipairs(v.steps)do
        local row,rule=observation(c,key,step.id)
        if row and row.status=='pending' and not overridden(c,key,step.id) and not v.checked[step.id]then
            out[#out+1]={step=step,evidence=row,rule=rule}
        end
    end
    return out
end
function M.apply(c,key,step)
    if require('mission_assist').helping(c,key)then return false end
    local row,rule=observation(c,key,step)
    if not row or row.status~='pending' or overridden(c,key,step)then return false end
    if rule.route then
        local record=type(c.mission_steps)=='table' and c.mission_steps[key]
        if type(record)~='table' or record.route~=rule.route then return false end
    end
    local changed=Steps.mark_detected(c,key,step,row)
    row.status='applied';return true,changed
end
function M.dismiss(c,key,step)
    require('immortal_handover_detection').cancel(c,key)
    local row=observation(c,key,step)
    if not row or row.status~='pending'then return false end
    row.status='dismissed';return true
end
local function observe(c,rule_id,owner,now,guard)
    if guard and not guard()then return false end
    local mode=require('step_detection').ensure(c).mode[1]
    if mode==0 or require('mission_assist').helping(c,M.rules[rule_id].key)then return false end
    M.bind(c,owner)
    local q=c.mission_step_detection;local rule=M.rules[rule_id]
    local v=Steps.view(c,rule.key);if not v then return false end
    q.observations[rule.key]=q.observations[rule.key] or {}
    local changed=false
    for _,id in ipairs(rule.steps)do
        if guard and not guard()then return changed end
        -- One evidence decision per checkpoint survives repeated packets,
        -- reload, explicit uncheck and dismissal. Never reapply user undo.
        if not v.checked[id] and not overridden(c,rule.key,id) and not observation(c,rule.key,id)then
            q.observations[rule.key][id]={rule_id=rule_id,owner=owner,seen_at=now,status='pending'}
            if mode==2 then M.apply(c,rule.key,id)end
            changed=true
        end
    end
    return changed
end
local function current_toau(c,state,owner,raw)
    local m=state and state.missions
    return state and state.owner==owner and state.bound_config==c and type(m)=='table'
        and type(m.current)=='table' and m.current.toau==raw
        and type(m.seen)=='table' and integer(m.seen[0x80],1,2147483647)
        and type(m.postponed)=='table' and not m.postponed.toau
end
local function ready_identity(core,context)
    if type(context)~='table' or not valid_owner(context.owner) or not integer(context.zone,1,511)then return end
    local ok,player=pcall(function()
        local mem=core:GetMemoryManager();local p=mem:GetPlayer();local party=mem:GetParty()
        local name,id,zone=party:GetMemberName(0),party:GetMemberServerId(0),party:GetMemberZone(0)
        if type(name)~='string' or not integer(id,1,4294967295) or tostring(id)..':'..name~=context.owner or
            zone~=context.zone or p:GetIsZoning()~=0 or not integer(p:GetMainJobLevel(),1,99)then return end
        return p
    end)
    return ok and player or nil
end
-- Positive KI possession only. A false/unloaded memory read is NEVER delivery
-- evidence. The separate sentry observer verifies delivery; fresh2 plus Badge
-- remains the unchanged final registration proof.
local function toau_refresh(c,state,core,context,now)
    if not integer(now,0,4102444800) or type(context)~='table' or
        not valid_owner(context.owner) or not state or state.owner~=context.owner or state.bound_config~=c then return false end
    if require('step_detection').ensure(c).mode[1]==0 then return false end
    local raw=state.missions and state.missions.current and state.missions.current.toau
    if (raw~=0 and raw~=2) or not current_toau(c,state,context.owner,raw)then return false end
    local player=ready_identity(core,context);if not player then return false end
    local key=raw==0 and 781 or 780
    local ok,owned=pcall(function()return player:HasKeyItem(key)end)
    if not ok or owned~=true or not ready_identity(core,context) or not current_toau(c,state,context.owner,raw)then return false end
    if raw==2 then return observe(c,'toau-2-registration-badge',context.owner,now)end
    local changed=observe(c,'toau-0-permit-owned',context.owner,now)
    if context.zone==50 then changed=observe(c,'toau-0-whitegate-ready',context.owner,now) or changed end
    return changed
end
-- Later ToAU progress does not invalidate the opening guide's current readiness.
-- This observes present permit ownership and present Whitegate location only.
local function toau_later_opening_refresh(c,state,core,context,now)
    if not integer(now,0,4102444800) or type(context)~='table'
        or not valid_owner(context.owner) or type(state)~='table' then return false end
    if require('step_detection').ensure(c).mode[1]==0 then return false end
    local owner,zone=context.owner,context.zone
    local m=state.missions;local detector=c.mission_step_detection
    if type(m)~='table' or type(m.current)~='table' or type(m.seen)~='table'
        or type(m.saved)~='table' or type(m.postponed)~='table' then return false end
    local current,seen,saved,postponed=m.current,m.seen,m.saved,m.postponed
    local raw,generation=current.toau,seen[0x80]
    local saved_flag,postponed_flag=saved.toau,postponed.toau
    local function eligible()
        return state.owner==owner and state.bound_config==c and state.missions==m
            and context.owner==owner and context.zone==zone
            and c.mission_step_detection==detector and owners[c]==owner
            and type(detector)=='table' and detector.owner==owner and type(detector.observations)=='table'
            and m.current==current and current.toau==raw and integer(raw,1,47)
            and m.seen==seen and seen[0x80]==generation and integer(generation,1,2147483647)
            and m.saved==saved and saved.toau==saved_flag
            and m.postponed==postponed and postponed.toau==postponed_flag and not postponed_flag
    end
    if not eligible() or require('mission_assist').helping(c,'toau:0')then return false end
    local view=Steps.view(c,'toau:0')
    local permit=not view.checked.permit and not overridden(c,'toau:0','permit') and not observation(c,'toau:0','permit')
    local city=zone==50 and not view.checked.ferry and not overridden(c,'toau:0','ferry') and not observation(c,'toau:0','ferry')
    if not permit and not city then return false end
    local player=ready_identity(core,context);if not player or not eligible()then return false end
    local ok,owned=pcall(function()return player:HasKeyItem(781)end)
    if not ok or owned~=true or not ready_identity(core,context) or not eligible()then return false end
    local changed=false
    if permit then changed=observe(c,'toau-0-permit-owned',owner,now,eligible)end
    if city then changed=observe(c,'toau-0-whitegate-ready',owner,now,eligible) or changed end
    return changed
end
-- A possession-defined Zilart checkpoint, not a trade/scene receipt.
-- Retain every pre-read authority field and reject reentrant changes after the
-- live KI read. False/failed/unloaded KI does not prove an inverse state.
local zilart_fragment_zone={
    [102]={step='water',ki=240,rule='zilart-10-water-owned'},
    [113]={step='wind',ki=242,rule='zilart-10-wind-owned'},
    [121]={step='light',ki=245,rule='zilart-10-light-owned'},
    [123]={step='fire',ki=239,rule='zilart-10-fire-owned'},
    [125]={step='earth',ki=241,rule='zilart-10-earth-owned'},
    [127]={step='lightning',ki=243,rule='zilart-10-lightning-owned'},
    [203]={step='ice',ki=244,rule='zilart-10-ice-owned'},
}
M.rules['zilart-10-water-owned']={key='zilart:10',steps={'water'},reason='Your Key Items contain the Water Fragment while Headstone Pilgrimage is current, in its headstone zone. This is an ownership checkpoint, not a fight, route, or pickup witnessed now.'}
M.rules['zilart-10-wind-owned']={key='zilart:10',steps={'wind'},reason='Your Key Items contain the Wind Fragment while Headstone Pilgrimage is current, in its headstone zone. This is an ownership checkpoint, not a fight, route, or pickup witnessed now.'}
M.rules['zilart-10-light-owned']={key='zilart:10',steps={'light'},reason='Your Key Items contain the Light Fragment while Headstone Pilgrimage is current, in its headstone zone. This is an ownership checkpoint, not a fight, route, or pickup witnessed now.'}
M.rules['zilart-10-fire-owned']={key='zilart:10',steps={'fire'},reason='Your Key Items contain the Fire Fragment while Headstone Pilgrimage is current, in its headstone zone. This is an ownership checkpoint, not a fight, route, or pickup witnessed now.'}
M.rules['zilart-10-earth-owned']={key='zilart:10',steps={'earth'},reason='Your Key Items contain the Earth Fragment while Headstone Pilgrimage is current, in its headstone zone. This is an ownership checkpoint, not a fight, route, or pickup witnessed now.'}
M.rules['zilart-10-lightning-owned']={key='zilart:10',steps={'lightning'},reason='Your Key Items contain the Lightning Fragment while Headstone Pilgrimage is current, in its headstone zone. This is an ownership checkpoint, not a fight, route, or pickup witnessed now.'}
M.rules['zilart-10-ice-owned']={key='zilart:10',steps={'ice'},reason='Your Key Items contain the Ice Fragment while Headstone Pilgrimage is current, in its headstone zone. This is an ownership checkpoint, not a fight, route, or pickup witnessed now.'}
local function zilart_fragment_refresh(c,state,core,context,now)
    if not integer(now,0,4102444800) or type(context)~='table'
        or not valid_owner(context.owner) or type(state)~='table' then return false end
    if require('step_detection').ensure(c).mode[1]==0 then return false end
    local owner,zone=context.owner,context.zone
    local m=state.missions;local detector=c.mission_step_detection
    if type(m)~='table' or type(m.current)~='table' or type(m.seen)~='table'
        or type(m.saved)~='table' or type(m.postponed)~='table' then return false end
    local current,seen,saved,postponed=m.current,m.seen,m.saved,m.postponed
    local generation=seen[65535];local saved_flag,postponed_flag=saved.zilart,postponed.zilart
    local function eligible()
        return state.owner==owner and state.bound_config==c and state.missions==m
            and context.owner==owner and context.zone==zone
            and c.mission_step_detection==detector and owners[c]==owner
            and type(detector)=='table' and detector.owner==owner and type(detector.observations)=='table'
            and m.current==current and current.zilart==10 and m.seen==seen
            and seen[65535]==generation and integer(generation,1,2147483647)
            and m.saved==saved and saved.zilart==saved_flag and not saved_flag
            and m.postponed==postponed and postponed.zilart==postponed_flag and not postponed_flag
    end
    if not eligible()then return false end
    local key='zilart:10'
    if require('mission_assist').helping(c,key)then return false end
    local view=Steps.view(c,key)
    local function wanted(step)
        return not view.checked[step] and not overridden(c,key,step) and not observation(c,key,step)
    end
    local fragment=zilart_fragment_zone[zone]
    local dark=wanted('dark')
    if fragment and not wanted(fragment.step)then fragment=nil end
    if not dark and not fragment then return false end
    local player=ready_identity(core,context);if not player or not eligible()then return false end
    local function receipt(ki,rule)
        if not eligible() then return false end
        local ok,owned=pcall(function()return player:HasKeyItem(ki)end)
        if not ok or owned~=true or not ready_identity(core,context) or not eligible()then return false end
        return observe(c,rule,owner,now,eligible)
    end
    local changed=dark and receipt(246,'zilart-10-dark-owned') or false
    -- At most one additional KI probe on the existing refresh, in the exact
    -- headstone zone during this mission only. Revalidate identity for the
    -- second probe even if the Dark lookup returned an error or no ownership.
    if fragment and (not dark or ready_identity(core,context)==player) then
        changed=receipt(fragment.ki,fragment.rule) or changed
    end
    return changed
end
-- Independent own-bit scene receipts, never ordered-story inference.
local function zilart_opening_history(c,state,core,context,now)
    if not integer(now,0,4102444800) or type(context)~='table'
        or not valid_owner(context.owner) or type(state)~='table' then return false end
    if require('step_detection').ensure(c).mode[1]==0 then return false end
    local owner,zone=context.owner,context.zone
    local m=state.missions;local detector=c.mission_step_detection
    if type(m)~='table' or type(m.current)~='table' or type(m.seen)~='table'
        or type(m.saved)~='table' or type(m.postponed)~='table' or type(m.completed)~='table' then return false end
    local current,seen,saved,postponed,completed=m.current,m.seen,m.saved,m.postponed,m.completed
    local raw,generation,donegen=current.zilart,seen[65535],seen[208]
    local bits,postponed_flag=completed.zilart,postponed.zilart
    local function eligible()
        return state.owner==owner and state.bound_config==c and state.missions==m
            and context.owner==owner and context.zone==zone
            and c.mission_step_detection==detector and owners[c]==owner
            and type(detector)=='table' and detector.owner==owner and type(detector.observations)=='table'
            and m.current==current and current.zilart==raw and integer(raw,4,31)
            and require('mission_data').by_key['zilart:'..raw]~=nil
            and m.seen==seen and seen[65535]==generation and integer(generation,1,2147483647)
            and seen[208]==donegen and integer(donegen,1,2147483647)
            and m.saved==saved and not saved.zilart
            and m.completed==completed and completed.zilart==bits and type(bits)=='string' and #bits==8
            and m.postponed==postponed and postponed.zilart==postponed_flag and not postponed_flag
            and math.floor(bits:byte(math.floor(raw/8)+1)/2^(raw%8))%2==0
    end
    if not eligible()then return false end
    -- Pure-state early-out only: no cached decision survives this scan, and no
    -- progress/config table is created before the native identity check.
    local function needs_checkpoint(key,step)
        if overridden(c,key,step) or observation(c,key,step)then return false end
        local record=type(c.mission_steps)=='table' and c.mission_steps[key]
        if type(record)=='table' then
            if type(record.done)=='table' and record.done[step]==true then return false end
            local evidence=type(record.detected)=='table' and record.detected[step]
            if type(evidence)=='table' and evidence.owner==owner and evidence.checked==true then return false end
        end
        local shares=type(c.quest_shares)=='table' and c.quest_shares.mission_sessions
        local session=type(shares)=='table' and shares[key]
        return not(type(session)=='table' and session.active==true and session.mode=='help')
    end
    local pedestal_receipt=raw>14 and math.floor(bits:byte(2)/64)%2==1
    local pedestal_needed=false
    if pedestal_receipt then
        for _,step in ipairs(zilart_pedestal_steps)do
            if needs_checkpoint('zilart:14',step)then pedestal_needed=true;break end
        end
    end
    local crystal_needed=false
    if raw>23 and bits:byte(3)>=128 then
        for _,step in ipairs(zilart_crystal_steps)do
            if needs_checkpoint('zilart:23',step)then crystal_needed=true;break end
        end
    end
    local latebits=bits:byte(4)
    local function any_needed(key,steps)
        for _,step in ipairs(steps)do if needs_checkpoint(key,step)then return true end end
        return false
    end
    local ark_needed=raw>26 and math.floor(latebits/4)%2==1 and any_needed('zilart:26',zilart_ark_steps)
    local sealed_needed=raw>27 and math.floor(latebits/8)%2==1 and any_needed('zilart:27',zilart_sealed_steps)
    local nexus_needed=raw>28 and math.floor(latebits/16)%2==1 and needs_checkpoint('zilart:28','battle')
    local ending_needed=raw==31 and math.floor(latebits/64)%2==1 and any_needed('zilart:30',M.rules['zilart-30-completed-ending'].steps)
    local headstone_needed=raw>10 and math.floor(bits:byte(2)/4)%2==1 and any_needed('zilart:10',zilart_headstone_steps)
    local needed=headstone_needed or pedestal_needed or crystal_needed or ark_needed or sealed_needed or nexus_needed or ending_needed
        or bits:byte(1)%2==1 and needs_checkpoint('zilart:0','norg')
        or raw>4 and math.floor(bits:byte(1)/16)%2==1 and needs_checkpoint('zilart:4','door')
        or raw>6 and math.floor(bits:byte(1)/64)%2==1 and needs_checkpoint('zilart:6','key')
        or raw>8 and bits:byte(2)%2==1 and needs_checkpoint('zilart:8','battle')
        or raw>12 and math.floor(bits:byte(2)/16)%2==1 and needs_checkpoint('zilart:12','battle')
        or raw>16 and bits:byte(3)%2==1 and (needs_checkpoint('zilart:16','battle') or needs_checkpoint('zilart:16','tower'))
        or raw>18 and math.floor(bits:byte(3)/4)%2==1 and needs_checkpoint('zilart:18','gilgamesh')
        or raw>20 and math.floor(bits:byte(3)/16)%2==1 and needs_checkpoint('zilart:20','hall')
        or raw>22 and math.floor(bits:byte(3)/64)%2==1 and needs_checkpoint('zilart:22','gilgamesh')
        or raw>24 and bits:byte(4)%2==1 and needs_checkpoint('zilart:24','sky')
    if not needed or not ready_identity(core,context) or not eligible()then return false end
    local changed=false
    if bits:byte(1)%2==1 then changed=observe(c,'zilart-0-completed-opening',owner,now,eligible)end
    if raw>4 and math.floor(bits:byte(1)/16)%2==1 then
        changed=observe(c,'zilart-4-completed-door',owner,now,eligible) or changed
    end
    if raw>6 and math.floor(bits:byte(1)/64)%2==1 then
        changed=observe(c,'zilart-6-completed-key-scene',owner,now,eligible) or changed
    end
    if raw>8 and bits:byte(2)%2==1 then
        changed=observe(c,'zilart-8-completed-battle-scenes',owner,now,eligible) or changed
    end
    if headstone_needed then
        changed=observe(c,'zilart-10-completed-headstone-fragments',owner,now,eligible) or changed
    end
    if raw>12 and math.floor(bits:byte(2)/16)%2==1 then
        changed=observe(c,'zilart-12-completed-antica-victory',owner,now,eligible) or changed
    end
    if pedestal_needed then
        changed=observe(c,'zilart-14-completed-pedestal-placements',owner,now,eligible) or changed
    end
    if raw>16 and bits:byte(3)%2==1 then
        changed=observe(c,'zilart-16-completed-battle-scene',owner,now,eligible) or changed
    end
    if raw>18 and math.floor(bits:byte(3)/4)%2==1 then
        changed=observe(c,'zilart-18-completed-oaken-scene',owner,now,eligible) or changed
    end
    if raw>20 and math.floor(bits:byte(3)/16)%2==1 then
        changed=observe(c,'zilart-20-completed-gate-scene',owner,now,eligible) or changed
    end
    if raw>22 and math.floor(bits:byte(3)/64)%2==1 then
        changed=observe(c,'zilart-22-completed-oaken-scene',owner,now,eligible) or changed
    end
    if crystal_needed then
        changed=observe(c,'zilart-23-completed-crystal-route',owner,now,eligible) or changed
    end
    if raw>24 and bits:byte(4)%2==1 then
        changed=observe(c,'zilart-24-completed-arrival-scene',owner,now,eligible) or changed
    end
    if ark_needed then changed=observe(c,'zilart-26-completed-ark-angel-credit',owner,now,eligible) or changed end
    if sealed_needed then changed=observe(c,'zilart-27-completed-sealed-shrine-scenes',owner,now,eligible) or changed end
    if nexus_needed then changed=observe(c,'zilart-28-completed-nexus-victory',owner,now,eligible) or changed end
    if ending_needed then changed=observe(c,'zilart-30-completed-ending',owner,now,eligible) or changed end
    return changed
end
-- Literal own first-clear history for three exact Bastok report endpoints.
-- Keep observation independent of packet order and never reconcile an active
-- repeat from the lasting bit. A rank or later journal ID is not a receipt.
local bastok_report_history_rules={
    {mission=2,key='bastok:2',rule='bastok-2-completed-turnin'},
    {mission=4,key='bastok:4',rule='bastok-4-completed-turnin'},
    {mission=11,key='bastok:11',rule='bastok-11-completed-turnin'},
}
local function bastok_first_report_history(c,state,core,context,now)
    if not integer(now,0,4102444800) or type(context)~='table' or not valid_owner(context.owner)
        or type(state)~='table' or require('step_detection').ensure(c).mode[1]==0 then return false end
    local owner,zone=context.owner,context.zone
    local m,q=state.missions,c.mission_step_detection
    if type(m)~='table' or type(m.current)~='table' or type(m.seen)~='table'
        or type(m.completed)~='table' or type(m.saved)~='table' then return false end
    local current,seen,completed,saved=m.current,m.seen,m.completed,m.saved
    local raw,bits,generation,donegen=current.bastok,completed.bastok,seen[65535],seen[208]
    local function eligible()
        return state.owner==owner and state.bound_config==c and state.missions==m
            and context.owner==owner and context.zone==zone
            and c.mission_step_detection==q and owners[c]==owner
            and type(q)=='table' and q.owner==owner and type(q.observations)=='table'
            and m.nation==1 and m.current==current and current.bastok==raw
            and current.sandoria==nil and current.windurst==nil
            and integer(raw,0,65535)
            and (raw==65535 or require('mission_data').by_key['bastok:'..(raw>=6 and raw<=9 and 5 or raw)]~=nil)
            and m.seen==seen and seen[65535]==generation and integer(generation,1,2147483647)
            and seen[208]==donegen and integer(donegen,1,2147483647)
            and m.saved==saved and not saved.bastok
            and m.completed==completed and completed.bastok==bits and type(bits)=='string' and #bits==8
    end
    if not eligible()then return false end
    local function needed(row)
        local id,key=row.mission,row.key
        if raw<=id or math.floor(bits:byte(math.floor(id/8)+1)/2^(id%8))%2~=1
            or overridden(c,key,'report') or observation(c,key,'report') then return false end
        local record=type(c.mission_steps)=='table' and c.mission_steps[key]
        if type(record)=='table'then
            if type(record.done)=='table' and record.done.report==true then return false end
            local e=type(record.detected)=='table' and record.detected.report
            if type(e)=='table' and e.owner==owner and e.checked==true then return false end
        end
        local shares=type(c.quest_shares)=='table' and c.quest_shares.mission_sessions
        local session=type(shares)=='table' and shares[key]
        return not(type(session)=='table' and session.active==true and session.mode=='help')
    end
    local usable=false
    for _,row in ipairs(bastok_report_history_rules)do if needed(row)then usable=true;break end end
    if not usable or not ready_identity(core,context) or not eligible()then return false end
    local changed=false
    for _,row in ipairs(bastok_report_history_rules)do
        if needed(row)then changed=observe(c,row.rule,owner,now,eligible) or changed end
    end
    return changed
end
-- Exact, separately scoped Windurst own-bit prerequisites; never derive a
-- check from rank, current chapter alone, a generic pop, or room occupancy.
local windurst_mid_history={
    {mission=16,mask=1,key='windurst:16',rule='windurst-16-completed-fountain-chain'},
    {mission=17,mask=2,key='windurst:17',rule='windurst-17-completed-saintly-battle'},
    {mission=18,mask=4,key='windurst:18',rule='windurst-18-completed-ministry-tome'},
    {mission=22,mask=64,key='windurst:22',rule='windurst-22-completed-letter-report'},
    {mission=23,mask=128,key='windurst:23',rule='windurst-23-completed-moon-reading'},
}
local sandoria_late_history={
    {mission=17,mask=2,key='sandoria:17',rule='sandoria-17-completed-book-handoff'},
    {mission=18,mask=4,key='sandoria:18',rule='sandoria-18-completed-tablet'},
    {mission=19,mask=8,key='sandoria:19',rule='sandoria-19-completed-secret-weapon'},
    {mission=20,mask=16,key='sandoria:20',rule='sandoria-20-completed-fountain'},
}
local bastok_late_history={
    {mission=20,mask=16,key='bastok:20',rule='bastok-20-completed-statue-scenes'},
    {mission=21,mask=32,key='bastok:21',rule='bastok-21-completed-ghost-scenes'},
    {mission=22,mask=64,key='bastok:22',rule='bastok-22-completed-slime-and-return'},
    {mission=23,mask=128,key='bastok:23',rule='bastok-23-completed-zeid-and-report'},
}
local function city_checkpoint_history(c,state,core,context,now,campaign,nation,rows)
    local m=type(state)=='table' and state.missions
    if type(m)~='table' or m.nation~=nation or not integer(now,0,4102444800)
        or type(context)~='table' or not valid_owner(context.owner)
        or type(m.current)~='table' or type(m.seen)~='table' or type(m.completed)~='table'
        or type(m.saved)~='table' or require('step_detection').ensure(c).mode[1]==0 then return false end
    local owner,zone=context.owner,context.zone
    local q,current,seen,completed,saved=c.mission_step_detection,m.current,m.seen,m.completed,m.saved
    local raw,bits,generation,donegen=current[campaign],completed[campaign],seen[65535],seen[208]
    local function eligible()
        return state.owner==owner and state.bound_config==c and state.missions==m
            and context.owner==owner and context.zone==zone
            and c.mission_step_detection==q and owners[c]==owner
            and type(q)=='table' and q.owner==owner and type(q.observations)=='table'
            and m.nation==nation and m.current==current and current[campaign]==raw
            and (campaign=='sandoria' and current.windurst==nil and current.bastok==nil
                or campaign=='windurst' and current.sandoria==nil and current.bastok==nil
                or campaign=='bastok' and current.sandoria==nil and current.windurst==nil)
            and integer(raw,0,65535)
            and (raw==65535 or require('mission_data').by_key[campaign..':'..raw]~=nil)
            and m.seen==seen and seen[65535]==generation and integer(generation,1,2147483647)
            and seen[208]==donegen and integer(donegen,1,2147483647)
            and m.saved==saved and not saved[campaign]
            and m.completed==completed and completed[campaign]==bits and type(bits)=='string' and #bits==8
    end
    if not eligible()then return false end
    local function needed(row)
        local key=row.key
        if raw<=row.mission or math.floor(bits:byte(3)/row.mask)%2~=1 then return false end
        local shares=type(c.quest_shares)=='table' and c.quest_shares.mission_sessions
        local session=type(shares)=='table' and shares[key]
        if type(session)=='table' and session.active==true and session.mode=='help' then return false end
        local record=type(c.mission_steps)=='table' and c.mission_steps[key]
        for _,step in ipairs(M.rules[row.rule].steps)do
            if not overridden(c,key,step) and not observation(c,key,step) then
                local manual=type(record)=='table' and type(record.done)=='table' and record.done[step]==true
                local e=type(record)=='table' and type(record.detected)=='table' and record.detected[step]
                if not manual and not (type(e)=='table' and e.owner==owner and e.checked==true)then return true end
            end
        end
        return false
    end
    local usable=false
    for _,row in ipairs(rows)do if needed(row)then usable=true;break end end
    if not usable or not ready_identity(core,context) or not eligible()then return false end
    local changed=false
    for _,row in ipairs(rows)do
        if needed(row)then changed=observe(c,row.rule,owner,now,eligible) or changed end
    end
    return changed
end
-- Phoenix 197a6cf: Kasaroro 550 finishes Sandy and sets base mission status 6.
-- Patt-Pott 256 requires status 6 and alone opens Windurst raw mission 9.
-- Base raw 5 is ambiguous. An offered scene is not a finished report.
local function windy_bastok_leg_history(c,state,core,context,now)
    local key,id='windurst:5','sandoria_first_kasaroro_report'
    local m=type(state)=='table' and state.missions
    local cur=type(m)=='table' and m.current
    if type(cur)~='table' or m.nation~=2 or cur.windurst~=9 or cur.bastok~=nil or cur.sandoria~=nil
        or not integer(now,0,4102444800) or type(context)~='table' or not valid_owner(context.owner) then return false end
    local seen,saved=m.seen,m.saved
    local gen=type(seen)=='table' and seen[65535]
    if not integer(gen,1,2147483647) or type(saved)~='table' or saved.windurst then return false end
    local owner,zone=context.owner,context.zone
    local q=c.mission_step_detection
    local records=c.mission_steps
    local record=type(records)=='table' and records[key]
    local completed=m.completed
    local bits=type(completed)=='table' and completed.windurst
    -- A contradictory active/completed journal is not a route receipt.
    if bits~=nil and (type(bits)~='string' or #bits~=8 or math.floor(bits:byte(1)/32)%2==1) then return false end
    local function eligible()
        return state.owner==owner and state.bound_config==c and context.owner==owner and context.zone==zone
            and state.missions==m and m.nation==2 and m.current==cur and cur.windurst==9
            and cur.bastok==nil and cur.sandoria==nil and m.seen==seen and seen[65535]==gen
            and m.saved==saved and not saved.windurst and m.completed==completed
            and (type(completed)~='table' or completed.windurst==bits)
            and c.mission_steps==records and type(record)=='table' and records[key]==record
            and record.route=='sandoria_first' and not require('mission_assist').helping(c,key)
            and c.mission_step_detection==q and owners[c]==owner and type(q)=='table' and q.owner==owner
            and not overridden(c,key,id) and not observation(c,key,id)
            and not (type(record.done)=='table' and record.done[id])
            and require('step_detection').ensure(c).mode[1]~=0
    end
    if not eligible() or not ready_identity(core,context) or not eligible() then return false end
    return observe(c,'windurst-5-bastok-leg-kasaroro-prior',owner,now)
end
-- Nation receipt reconciliation: current and completed packet order varies.
-- All 60 guides receive an acceptance receipt when their fresh first-clear
-- mission is active; historical rule application requires the source no longer
-- being current. This prevents replay's lasting completion bit from rechecking
-- its current objective. Existing reviewed milestone rules remain unchanged.
local city_receipts,city_accept={},{}
local city_route_rules={}
local city_groups={[0]='sandoria',[1]='bastok',[2]='windurst'}
M.rules['windurst-11-completed-final-report']={key='windurst:11',steps={'report'},reason='The own Written in the Stars completion bit confirms the historical Zubaba final report, whether Charm of Light or Rusty Dagger route. It does not identify which route or prove possession.'}
M.rules['sandoria-23-completed-final-report']={key='sandoria:23',steps={'report'},reason='The own Heir to the Light completion bit confirms the historical final Halver scene and rank report, not flag delivery when Inventory was full.'}
M.rules['sandoria-0-completed-final-report']={key='sandoria:0',steps={'report'},reason='The own Orcish Scouts completion bit confirms the historical finished axe turn-in event. It does not prove current possession or successful trade consumption after mission completion.'}
M.rules['sandoria-1-completed-final-report']={key='sandoria:1',steps={'report'},reason='The own Bat Hunt completion bit confirms the historical finished guard turn-in scene, not a subsequent repeat or current possession.'}
do
    local data=require('mission_data')
    for _,mission in ipairs(data.rows)do
        if data.campaign_by_key[mission.group].nation~=nil then
            local key=mission.key;local guide=Steps.guides[key]
            city_receipts[key]={}
            for _,s in ipairs(guide and guide.steps or {})do
                if s.id=='accept' or mission.id==13 and s.id=='embassy' then
                    local id='city-journal-accept-'..key
                    -- Magicite uses the embassy door instead of a gate guard:
                    -- source onEventFinish 129/130/131 explicitly begins it.
                    M.rules[id]={key=key,steps={s.id},reason='The fresh own-nation first-clear journal explicitly identifies this mission as current. No prior guard visit, completion, eligibility, item award or later scene is inferred.'}
                    city_accept[key]=id
                end
            end
        end
    end
    -- Only the audited city completion rule family is selected. Optional
    -- preparations, separate post-log flags and repeat goals remain untouched.
    for id,r in pairs(M.rules)do
        if city_receipts[r.key] and id:match('^[a-z]+%-%d+%-completed%-')then
            city_receipts[r.key][#city_receipts[r.key]+1]=id
        end
    end
    for _,ids in pairs(city_receipts)do table.sort(ids)end
    -- The branch's own completion bit is not the common 2-3 completion bit.
    -- It is a durable requirement-satisfied receipt: no claim of personal
    -- mining, exchange, killing blow, travel, or temporary step-specific KI.
    for group,firsts in pairs({
        sandoria={'bastok_first','windurst_first'},
        bastok={'sandoria_first','windurst_first'},
        windurst={'sandoria_first','bastok_first'},
    })do
        city_route_rules[group]={}
        local key=group..':5';local guide=Steps.guides[key]
        for _,route in ipairs(firsts)do
            local a={'accept','brief',route..'_consul1'};local b={}
            local second=false
            for _,s in ipairs(guide.steps)do if s.route==route then
                if s.id==route..'_consul2' then second=true end
                if second then
                    if not s.optional then b[#b+1]=s.id end
                elseif s.id~=route..'_consul1' then a[#a+1]=s.id end
            end end
            local ids={first='city-branch-first-'..group..'-'..route,second='city-branch-second-'..group..'-'..route,
                entered='city-branch-entered-'..group..'-'..route,entered2='city-branch-entered-second-'..group..'-'..route}
            city_route_rules[group][route]=ids
            M.rules[ids.first]={key=key,route=route,steps=a,reason='The individual first-city sub-mission completion bit confirms the server cleared that entire leg. Earlier preparation is no longer required, without claiming individual item acquisition, travel, or who delivered the killing blow.'}
            M.rules[ids.second]={key=key,route=route,steps=b,reason='The individual second-city sub-mission completion bit confirms the credited dragon-and-eye route and finished consulate report. The common home report is still required.'}
            M.rules[ids.entered]={key=key,route=route,steps={'accept','brief',route..'_consul1'},reason='The exact first-city raw mission follows the home letter briefing and accepted consul scene. It does not prove the first-city errand.'}
            M.rules[ids.entered2]={key=key,route=route,steps={route..'_consul2'},reason='The exact second-city raw mission follows the accepted second-city consul scene. It does not prove the battle briefing, battle or report.'}
        end
    end
end
local city_epochs=setmetatable({},{__mode='k'})
local function city_journal_receipts(c,state,core,context,now)
    local m=type(state)=='table' and state.missions
    if type(m)~='table' or not integer(now,0,4102444800)
        or type(context)~='table' or not valid_owner(context.owner)
        or type(m.current)~='table' or type(m.seen)~='table' or type(m.completed)~='table'
        or type(m.saved)~='table' then return false end
    local mode=require('step_detection').ensure(c).mode[1]
    if mode==0 then return false end
    local owner,zone=context.owner,context.zone
    local group=city_groups[m.nation]
    if not group then return false end
    local q,current,seen,completed,saved=c.mission_step_detection,m.current,m.seen,m.completed,m.saved
    local raw,bits,current_gen,done_gen=current[group],completed[group],seen[0xFFFF],seen[0xD0]
    local all_bits,all_saved={},{}
    for _,g in pairs(city_groups)do all_bits[g]=completed[g];all_saved[g]=saved[g] end
    local data=require('mission_data')
    local canonical=integer(raw,6,9) and 5 or raw
    local function eligible()
        if not (state.owner==owner and state.bound_config==c and state.missions==m
            and context.owner==owner and context.zone==zone and city_groups[m.nation]==group
            and c.mission_step_detection==q and owners[c]==owner
            and type(q)=='table' and q.owner==owner and type(q.observations)=='table'
            and m.current==current and current[group]==raw and integer(raw,0,65535)
            and (raw==65535 or data.by_key[group..':'..canonical]~=nil)
            and m.seen==seen and seen[0xFFFF]==current_gen and integer(current_gen,1,2147483647)
            and seen[0xD0]==done_gen and integer(done_gen,1,2147483647)
            and m.saved==saved and not saved[group]
            and m.completed==completed and completed[group]==bits and type(bits)=='string' and #bits==8)then return false end
        for _,g in pairs(city_groups)do
            if g~=group and current[g]~=nil or completed[g]~=all_bits[g] or saved[g]~=all_saved[g] then return false end
        end
        return true
    end
    if not eligible()then return false end
    local route_record=type(c.mission_steps)=='table' and c.mission_steps[group..':5']
    local route_selection=type(route_record)=='table' and route_record.route or nil
    local route_helping=require('mission_assist').helping(c,group..':5')
    local epoch=city_epochs[c]
    if epoch and epoch.m==m and epoch.q==q and epoch.owner==owner and epoch.current_gen==current_gen
        and epoch.done_gen==done_gen and epoch.mode==mode and epoch.raw==raw and epoch.bits==bits
        and epoch.route==route_selection and epoch.helping==route_helping then return false end
    if not ready_identity(core,context) or not eligible() then return false end
    city_epochs[c]={m=m,q=q,owner=owner,current_gen=current_gen,done_gen=done_gen,mode=mode,raw=raw,bits=bits,route=route_selection,helping=route_helping}
    local function bit(id,mask)mask=mask or bits;return math.floor(mask:byte(math.floor(id/8)+1)/2^(id%8))%2==1 end
    local changed=false
    local function apply(id)
        if id and eligible()then changed=observe(c,id,owner,now,eligible) or changed end
    end
    -- Fresh bits also preserve your historical clears from other nations.
    -- None has an exposed current lane, so no active replay is inferred there.
    for _,g in pairs(city_groups)do
        local mask=all_bits[g]
        if not all_saved[g] and type(mask)=='string' and #mask==8 then
            for _,mission in ipairs(data.by_group[g])do
                if (g~=group or mission.id~=canonical) and bit(mission.id,mask)then
                    for _,id in ipairs(city_receipts[mission.key])do apply(id)end
                end
            end
        end
    end
    -- Never invent a replay from an already set bit. Active first-clear
    -- accepted state is an independent fact from the eventual completion.
    local key=group..':'..tostring(canonical)
    if canonical~=65535 and not bit(canonical) then apply(city_accept[key])end
    if canonical==5 and not bit(5) and not require('mission_assist').helping(c,key) then
        local firsts=group=='sandoria' and {'bastok_first','windurst_first'}
            or group=='bastok' and {'sandoria_first','windurst_first'} or {'sandoria_first','bastok_first'}
        local idx
        if raw==6 or raw==9 then idx=1 elseif raw==7 or raw==8 then idx=2
        elseif raw==5 and bit(6)~=bit(7) then idx=bit(6) and 1 or 2 end
        if idx then
            local route=firsts[idx];local first_bit=5+idx;local second_bit=idx==1 and 9 or 8
            -- A contradictory history cannot choose or advance a route.
            if not bit(idx==1 and 7 or 6) and not bit(idx==1 and 8 or 9) then
                local record=Steps.record(c,key)
                if not record.route and mode==2 and eligible()then
                    if Steps.choose(c,key,route)then changed=true end
                end
                if record.route==route then
                    local rr=city_route_rules[group][route]
                    if raw==6 or raw==7 then apply(rr.entered)end
                    if bit(first_bit) and raw~=first_bit then apply(rr.first)end
                    if raw==8 or raw==9 then apply(rr.entered2)end
                    if bit(first_bit) and bit(second_bit) and raw==5 then apply(rr.second)end
                end
            end
        end
    end
    return changed
end
function M.refresh(c,state,core,context,now)
    local changed=city_journal_receipts(c,state,core,context,now)
    changed=windy_bastok_leg_history(c,state,core,context,now) or changed
    changed=zilart_opening_history(c,state,core,context,now) or changed
    changed=city_checkpoint_history(c,state,core,context,now,'windurst',2,windurst_mid_history) or changed
    changed=city_checkpoint_history(c,state,core,context,now,'sandoria',0,sandoria_late_history) or changed
    changed=city_checkpoint_history(c,state,core,context,now,'bastok',1,bastok_late_history) or changed
    changed=bastok_first_report_history(c,state,core,context,now) or changed
    changed=toau_later_opening_refresh(c,state,core,context,now) or changed
    changed=toau_refresh(c,state,core,context,now) or changed
    return zilart_fragment_refresh(c,state,core,context,now) or changed
end
-- Telepoint entry menu is a positive receipt of the EARLIER briefing:
-- pinned Below the Arks gates the helper on Status1, and the helper sends
-- params(0,0,firstEntry), where firstEntry is0 or1, on current118. Cancelling the menu does
-- not undo that prior briefing, and never proves entry. Match the live NPC
-- rather than importing any unverified/denied zone NPC catalog.
local function telepoint_brief(c,state,e,owner,context,core)
    local m=state.missions
    if e.size~=52 or type(context)~='table' or context.owner~=owner or not ready_identity(core,context)
        or type(m)~='table' or type(m.current)~='table' or m.current.cop~=118
        or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
        or type(m.saved)~='table' or m.saved.cop or type(m.postponed)~='table' or m.postponed.cop then return false end
    local zone=context.zone;local scene=({[102]=202,[108]=913,[117]=913})[zone]
    if not scene then return false end
    local d=e.data
    local function u16(o)local a,b=d:byte(o+1,o+2);return a+b*256 end
    local function u32(o)local a,b,c,f=d:byte(o+1,o+4);return a+b*256+c*65536+f*16777216 end
    local actor,index=u32(4),u16(40)
    if not integer(index,1,2047) or actor~=16777216+zone*4096+index or u16(42)~=zone
        or u16(44)~=scene or u16(46)~=8 or u16(48)~=zone or u16(50)~=0 then return false end
    for n=0,7 do
        local v=u32(8+n*4)
        if n==2 then if v~=0 and v~=1 then return false end
        elseif v~=0 then return false end
    end
    local ok,match=pcall(function()
        local ent=core:GetMemoryManager():GetEntity()
        return ent:GetServerId(index)==actor and ent:GetSpawnFlags(index)==2 and ent:GetType(index)==1
            and ent:GetName(index)=='Shattered Telepoint'
    end)
    return ok and match==true and ready_identity(core,context)~=nil
end
-- Cid845 is offered only at current258 Status2. Receipt proves the two
-- PRIOR arrivals, never completion of the offered scene (including cancel).
local function cid_prior_arrivals(c,state,e,owner,context,core)
    local m=state.missions
    if e.size~=20 or type(context)~='table' or context.owner~=owner or context.zone~=237
        or not ready_identity(core,context)
        or type(m)~='table' or type(m.current)~='table' or m.current.cop~=258
        or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
        or type(m.saved)~='table' or m.saved.cop
        or type(m.postponed)~='table' or m.postponed.cop then return false end
    local d=e.data
    local function u16(o)local a,b=d:byte(o+1,o+2);return a+b*256 end
    local function u32(o)local a,b,c,f=d:byte(o+1,o+4);return a+b*256+c*65536+f*16777216 end
    local actor,index=u32(4),u16(8)
    if not integer(index,1,2047) or actor~=16777216+237*4096+index
        or u16(10)~=237 or u16(12)~=845 or u16(14)~=0
        or u16(16)~=237 or u16(18)~=0 then return false end
    local ok,match=pcall(function()
        local ent=core:GetMemoryManager():GetEntity()
        return ent:GetServerId(index)==actor and ent:GetSpawnFlags(index)==2
            and ent:GetType(index)==1 and ent:GetName(index)=='Cid'
    end)
    return ok and match==true and ready_identity(core,context)~=nil
end
-- Cid847 is gated on BOTH SANDORIA14 and WINDURST14, not either alone.
local function cid_prior_branches(c,state,e,owner,context,core)
    local m=state.missions
    if e.size~=20 or type(context)~='table' or context.owner~=owner or context.zone~=237
        or not ready_identity(core,context)
        or type(m)~='table' or type(m.current)~='table' or m.current.cop~=325
        or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
        or type(m.saved)~='table' or m.saved.cop
        or type(m.postponed)~='table' or m.postponed.cop then return false end
    local d=e.data
    local function u16(o)local a,b=d:byte(o+1,o+2);return a+b*256 end
    local function u32(o)local a,b,c,f=d:byte(o+1,o+4);return a+b*256+c*65536+f*16777216 end
    local actor,index=u32(4),u16(8)
    if not integer(index,1,2047) or actor~=16777216+237*4096+index
        or u16(10)~=237 or u16(12)~=847 or u16(14)~=0
        or u16(16)~=237 or u16(18)~=0 then return false end
    local ok,match=pcall(function()
        local ent=core:GetMemoryManager():GetEntity()
        return ent:GetServerId(index)==actor and ent:GetSpawnFlags(index)==2
            and ent:GetType(index)==1 and ent:GetName(index)=='Cid'
    end)
    return ok and match==true and ready_identity(core,context)~=nil
end
-- Exact downstream mission offers prove PRIOR acts only, never their own
-- completion. These are no-param ordinary 0x032 events in the pinned source.
local function mission_offer_prior(c,state,e,owner,context,core)
    local m=state.missions
    if e.size~=20 or type(context)~='table' or context.owner~=owner or not ready_identity(core,context)
        or type(m)~='table' or type(m.current)~='table'
        or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
        or type(m.saved)~='table' or m.saved.cop
        or type(m.postponed)~='table' or m.postponed.cop then return end
    local rows={
        [358]={244,75,'Monberaux','cop-358-monberaux-prior'},
        [368]={26,109,'Justinius','cop-368-justinius-prior'},
        [418]={26,110,'Justinius','cop-418-justinius-prior'},
        [428]={26,137,'Parelbriaux','cop-428-parelbriaux-prior'},
        [448]={237,863,'Cid','cop-448-cid-prior'},
        [518]={237,850,'Cid','cop-518-cid-prior'},
        [578]={243,10052,'Pherimociel','cop-578-pherimociel-prior'},
        [628]={243,10063,'Pherimociel','cop-628-pherimociel-prior'},
        [638]={32,24,'Sueleen','cop-638-sueleen-prior'},
        [718]={32,16,'Sueleen','cop-718-sueleen-prior'},
        [728]={237,858,'Cid','cop-728-cid-prior'},
        [840]={237,897,'Cid','cop-840-cid-prior'},
    }
    local d=e.data
    local function u16(o)local a,b=d:byte(o+1,o+2);return a+b*256 end
    local function u32(o)local a,b,c,f=d:byte(o+1,o+4);return a+b*256+c*65536+f*16777216 end
    local r=rows[m.current.cop]
    if m.current.cop==738 then
        r=({[892]={237,892,'Cid','cop-738-cid-encounters-prior'},
            [895]={237,895,'Cid','cop-738-cid-letters-prior'},
            [17]={32,17,'Sueleen','cop-738-sueleen-prior'}})[u16(12)]
    end
    if not r or context.zone~=r[1]then return end
    local actor,index=u32(4),u16(8)
    if not integer(index,1,2047) or actor~=16777216+r[1]*4096+index
        or u16(10)~=r[1] or u16(12)~=r[2] or u16(14)~=0
        or u16(16)~=r[1] or u16(18)~=0 then return end
    local ok,match=pcall(function()
        local ent=core:GetMemoryManager():GetEntity()
        return ent:GetServerId(index)==actor and ent:GetSpawnFlags(index)==2
            and ent:GetType(index)==1 and ent:GetName(index)==r[3]
    end)
    if ok and match==true and ready_identity(core,context)~=nil then return r[4]end
end
-- Called only after the owner/current/live-zone guards below. Read from the
-- newly parsed same-packet snapshot, NEVER state.missions.cop_branches/cache.
-- Pinned setter writes nibble4*index then sends0x056. CID persists into800:
-- bits0..2 are old738 receipts; only CIDbit3 is800 south. RUBIOUS0/1=east/west.
local function cop_live_branch_receipts(c,snapshot,owner,now)
    local raw,bits=snapshot.current.cop,snapshot.cop_branches
    if not integer(bits,0,4294967295)then return false end
    local cid=math.floor(bits/16777216)%16
    local rubious=math.floor(bits/268435456)%16
    local entries
    if raw==738 and cid<=7 then
        entries={{cid,0,'boggelmann'},{cid,1,'cryptonberries'},{cid,2,'dalham'}}
    elseif raw==800 and (cid==7 or cid==15) and rubious<=3 then
        entries={{cid,3,'south'},{rubious,0,'east'},{rubious,1,'west'}}
    else return false end
    local changed=false
    for _,entry in ipairs(entries)do
        if math.floor(entry[1]/2^entry[2])%2==1 then
            local applied=observe(c,'cop-'..raw..'-'..entry[3]..'-live-branch',owner,now)
            changed=applied or changed
        end
    end
    -- Missing/zero receipts are not inverse evidence: never clear checks/undo.
    return changed
end
-- Reload-only repair: the fresh, exact Pherimociel follow-up offer proves
-- the earlier briefing. Saved118 scopes the checklist, never supplies proof or
-- restores a synthetic current mission. Keep the existing fresh-current path.
local function pherimociel_reload_brief(c,state,e,owner,context,core)
    if e.size~=20 or type(context)~='table' or context.owner~=owner or context.zone~=243 then return nil end
    local m=state.missions;local cache=c.journal_cache
    local function eligible()
        return state.owner==owner and state.bound_config==c and state.missions==m
            and c.journal_cache==cache and context.owner==owner and context.zone==243
            and type(m)=='table' and type(m.current)=='table' and m.current.cop==nil
            and type(m.saved)=='table' and m.saved.cop==true and m.completion_progress==118
            and type(m.postponed)=='table' and not m.postponed.cop
            and type(m.seen)=='table' and m.seen[65535]==nil
            and type(cache)=='table' and cache.version==1 and cache.owner==owner and cache.cop_progress==118
    end
    if not eligible()then return nil end
    local d=e.data
    local function u16(o)local a,b=d:byte(o+1,o+2);return a+b*256 end
    local function u32(o)local a,b,c,f=d:byte(o+1,o+4);return a+b*256+c*65536+f*16777216 end
    if u32(4)~=17772559 or u16(8)~=15 or u16(10)~=243 or u16(12)~=25
        or u16(14)~=0 or u16(16)~=243 or u16(18)~=0 then return false end
    if not ready_identity(core,context)then return false end
    local ok,match=pcall(function()
        local ent=core:GetMemoryManager():GetEntity()
        return ent:GetServerId(15)==17772559 and ent:GetSpawnFlags(15)==2
            and ent:GetType(15)==1 and ent:GetName(15)=='Pherimociel'
    end)
    -- All memory calls precede the final pure-state check. Memory callbacks
    -- cannot change current/cache/owner/binding after we authorize this receipt.
    if not ok or match~=true or not ready_identity(core,context)then return false end
    return eligible()
end
-- Exclusive fresh offers prove only prior prerequisites in the Bastok log.
-- Absence of a post-reload journal is unknown, not fabricated current state.
local function bastok_prior_offer(c,state,e,owner,context,core)
    local d=e.data
    local function u16(o)local a,b=d:byte(o+1,o+2);if not b then return end;return a+b*256 end
    local function u32(o)local a,b,f,g=d:byte(o+1,o+4);if not g then return end;return a+b*256+f*65536+g*16777216 end
    local naji=e.id==0x034 and u16(44)==710
    local cid=e.id==0x032 and u16(12)==504
    if not naji and not cid then return nil end
    -- An attempted witness is terminal, even if its authority is invalidated.
    if type(context)~='table' or context.owner~=owner or context.zone~=237 then return false end
    local id,index,name,raw,rule
    if naji then
        if e.size~=52 or u32(4)~=17748013 or u16(42)~=237 or u16(46)~=8
            or u16(48)~=237 or u16(50)~=0 or (u32(8)~=0 and u32(8)~=1)then return false end
        for n=1,7 do if u32(8+n*4)~=0 then return false end end
        id,index,name,raw,rule=17748013,u16(40),'Naji',0,'bastok-0-naji-prior-report'
    else
        if e.size~=20 or u32(4)~=17748011 or u16(10)~=237 or u16(14)~=0
            or u16(16)~=237 or u16(18)~=0 then return false end
        id,index,name,raw,rule=17748011,u16(8),'Cid',1,'bastok-1-cid-prior-test'
    end
    if not integer(index,1,2047)then return false end
    local m=state.missions;local detector=c.mission_step_detection;local cache=c.journal_cache
    if type(m)~='table' or type(m.current)~='table' or type(m.seen)~='table'
        or type(m.saved)~='table' or type(m.completed)~='table' then return false end
    local current,seen,saved,completed=m.current,m.seen,m.saved,m.completed
    local nation,generation,donegen=m.nation,seen[65535],seen[208]
    local san,bas,win=current.sandoria,current.bastok,current.windurst
    local saved_bastok,bits=saved.bastok,completed.bastok
    local cache_owner=type(cache)=='table' and cache.owner or nil
    local cache_version=type(cache)=='table' and cache.version or nil
    local function eligible()
        if state.owner~=owner or state.bound_config~=c or state.missions~=m
            or context.owner~=owner or context.zone~=237 or c.mission_step_detection~=detector
            or owners[c]~=owner or type(detector)~='table' or detector.owner~=owner
            or type(detector.observations)~='table' or c.journal_cache~=cache
            or (type(cache)=='table' and (cache.owner~=cache_owner or cache.version~=cache_version))
            or m.current~=current or m.seen~=seen or m.saved~=saved or m.completed~=completed
            or m.nation~=nation or seen[65535]~=generation or seen[208]~=donegen
            or current.sandoria~=san or current.bastok~=bas or current.windurst~=win
            or saved.bastok~=saved_bastok or completed.bastok~=bits then return false end
        if generation==nil then
            -- Current city missions are not restored from disk; partial values
            -- without a received current snapshot are not valid authority.
            if (nation~=nil and not integer(nation,0,2)) or san~=nil or bas~=nil or win~=nil then return false end
        else
            if not integer(generation,1,2147483647)then return false end
            -- The scan refreshes m.nation from allegiance independently of
            -- journal ingestion. Only the exposed city field identifies the log.
            if bas~=nil then
                if bas~=raw or san~=nil or win~=nil then return false end
            elseif san~=nil then
                if not integer(san,0,65535) or win~=nil then return false end
            elseif not integer(win,0,65535)then return false end
            -- A foreign-nation snapshot does not expose the Bastok log.
        end
        return true
    end
    if not eligible()then return false end
    local ok,match=pcall(function()
        local ent=core:GetMemoryManager():GetEntity()
        return ent:GetServerId(index)==id and ent:GetName(index)==name
            and ent:GetSpawnFlags(index)==2 and ent:GetType(index)==1
    end)
    -- All entity/identity reads finish before this final pure-state decision.
    if not ok or match~=true or not ready_identity(core,context)then return false end
    if not eligible()then return false end
    return rule
end
-- Fresh current city log + exact ordinary no-parameter scene, actor and
-- live identity. Snapshot all authority before native reads; validate again
-- afterwards to reject reentrant owner/zone/journal changes without fallthrough.
local function city_prior_offer(c,state,e,owner,context,core)
    if e.id~=0x032 or e.size~=20 then return nil end
    local d=e.data
    local function u16(o)local a,b=d:byte(o+1,o+2);return a+b*256 end
    local function u32(o)local a,b,f,g=d:byte(o+1,o+4);return a+b*256+f*65536+g*16777216 end
    local actor,index,scene=u32(4),u16(8),u16(12)
    local r
    if actor==17739827 and scene==1008 then
        r={'bastok',2,235,'Cleades','bastok-2-parts-prior'}
    elseif actor==17735686 and scene==1008 then
        r={'bastok',2,234,'Rashid','bastok-2-parts-prior'}
    elseif actor==17743873 and scene==1008 then
        r={'bastok',2,236,'Argus','bastok-2-parts-prior'}
    elseif actor==17723454 and scene==581 then
        r={'bastok',5,231,'Baraka','bastok-5-letter-prior'}
    elseif actor==17760297 and scene==48 then
        r={'bastok',5,240,'Melek','bastok-5-letter-prior'}
    elseif actor==17747980 then
        if scene==204 then r={'sandoria',5,237,'Savae E Paleade','sandoria-5-letter-prior'}
        elseif scene==208 then r={'sandoria',8,237,'Savae E Paleade','sandoria-5-second-bastok-consul-prior','windurst_first'}
        elseif scene==207 then r={'sandoria',8,237,'Savae E Paleade','sandoria-5-second-bastok-conversations-prior','windurst_first'} end
    elseif actor==17764389 and scene==448 then
        r={'sandoria',5,241,'Mourices','sandoria-5-letter-prior'}
    elseif actor==17747984 then
        if scene==254 then r={'windurst',5,237,'Patt-Pott','windurst-5-letter-prior'}
        elseif scene==257 then r={'windurst',9,237,'Patt-Pott','windurst-5-second-bastok-conversations-prior','sandoria_first'} end
    elseif actor==17747994 and scene==356 then
        r={'windurst',9,237,'Pius','windurst-5-second-bastok-consul-prior','sandoria_first'}
    elseif actor==17748008 and scene==424 then
        if type(state.missions)=='table' and state.missions.nation==0 then
            r={'sandoria',6,237,'Grohm','sandoria-5-bastok-first-conversations-prior','bastok_first'}
        else r={'windurst',7,237,'Grohm','windurst-5-bastok-first-conversations-prior','bastok_first'} end
    elseif actor==17723452 then
        if scene==542 then r={'bastok',6,231,'Helaku','bastok-5-first-sandoria-conversations-prior','sandoria_first'}
        elseif scene==545 then r={'bastok',8,231,'Helaku','bastok-5-second-sandoria-consul-prior','windurst_first'} end
    elseif actor==17723459 then
        if scene==546 then r={'windurst',5,231,'Kasaroro','windurst-5-letter-prior'}
        elseif scene==549 then r={'windurst',6,231,'Kasaroro','windurst-5-sandoria-first-conversations-prior','sandoria_first'}
        elseif scene==551 then r={'windurst',8,231,'Kasaroro','windurst-5-second-sandoria-conversations-prior','bastok_first'} end
    elseif actor==17719394 then
        if scene==2020 then r={'sandoria',0,230,'Ambrotien','sandoria-0-axe-prior'}
        elseif scene==2023 then r={'sandoria',1,230,'Ambrotien','sandoria-1-scales-prior'}
        elseif scene==2004 then r={'sandoria',2,230,'Ambrotien','sandoria-2-rescue-prior'}
        elseif scene==2005 then r={'sandoria',3,230,'Ambrotien','sandoria-3-guard-prior'}
        elseif scene==1034 then r={'sandoria',17,230,'Ambrotien','sandoria-17-tomb-prior'}
        elseif scene==1044 then r={'sandoria',19,230,'Ambrotien','sandoria-19-prebrief-prior'} end
    elseif actor==17719393 then
        if scene==1020 then r={'sandoria',0,230,'Endracion','sandoria-0-axe-prior'}
        elseif scene==1023 then r={'sandoria',1,230,'Endracion','sandoria-1-scales-prior'}
        elseif scene==1004 then r={'sandoria',2,230,'Endracion','sandoria-2-rescue-prior'}
        elseif scene==1005 then r={'sandoria',3,230,'Endracion','sandoria-3-guard-prior'}
        elseif scene==1033 then r={'sandoria',17,230,'Endracion','sandoria-17-tomb-prior'}
        elseif scene==1043 then r={'sandoria',19,230,'Endracion','sandoria-19-prebrief-prior'} end
    elseif actor==17723426 then
        if scene==1020 then r={'sandoria',0,231,'Grilau','sandoria-0-axe-prior'}
        elseif scene==1023 then r={'sandoria',1,231,'Grilau','sandoria-1-scales-prior'}
        elseif scene==1004 then r={'sandoria',2,231,'Grilau','sandoria-2-rescue-prior'}
        elseif scene==1005 then r={'sandoria',3,231,'Grilau','sandoria-3-guard-prior'}
        elseif scene==1033 then r={'sandoria',17,231,'Grilau','sandoria-17-tomb-prior'}
        elseif scene==1043 then r={'sandoria',19,231,'Grilau','sandoria-19-prebrief-prior'} end
    elseif actor==17760269 and scene==114 then
        r={'windurst',2,240,'Janshura-Rashura','windurst-2-offerings-prior'}
    elseif actor==17764368 and scene==154 then
        r={'windurst',2,241,'Rakoh Buuma','windurst-2-offerings-prior'}
    elseif actor==17752112 then
        if scene==734 then r={'windurst',19,238,'Leepe-Hoppe','windurst-19-accept-prior'}
        elseif scene==739 then r={'windurst',19,238,'Leepe-Hoppe','windurst-19-brief-prior'}
        elseif scene==742 then r={'windurst',19,238,'Leepe-Hoppe','windurst-19-door-prior'} end
    elseif actor==17752111 and scene==738 then r={'windurst',19,238,'Kerutoto','windurst-19-brief-prior'}
    elseif actor==17801275 then
        if scene==266 then r={'windurst',19,250,'Romaa Mihgo','windurst-19-brief-prior'}
        elseif scene==267 then r={'windurst',19,250,'Romaa Mihgo','windurst-19-romaa-prior'} end
    elseif actor==17731592 then
        if scene==106 then r={'sandoria',21,233,'Rahal','sandoria-21-accept-prior'}
        elseif scene==107 or scene==105 then r={'sandoria',21,233,'Rahal','sandoria-21-brief-prior'} end
    elseif actor==17731628 then
        if scene==100 then r={'sandoria',21,233,'Door:Great Hall','sandoria-21-accept-prior'}
        elseif scene==104 then r={'sandoria',21,233,'Door:Great Hall','sandoria-21-brief-prior'}
        elseif scene==32 then r={'sandoria',22,233,'Door:Great Hall','sandoria-22-accept-prior'}
        elseif scene==76 then r={'sandoria',22,233,'Door:Great Hall','sandoria-22-figures-prior'}
        elseif scene==8 then r={'sandoria',23,233,'Door:Great Hall','sandoria-23-feiyin-prior'} end
    elseif actor==17723548 then
        if scene==7 then r={'sandoria',18,231,'Door:Papal Chambers','sandoria-18-accept-prior'}
        elseif scene==9 then r={'sandoria',18,231,'Door:Papal Chambers','sandoria-18-papal-prior'} end
    elseif actor==17731624 then
        if scene==81 then r={'sandoria',17,233,"Door:Prince Royal's Rm",'sandoria-17-accept-prior'}
        elseif scene==547 then r={'sandoria',15,233,"Door:Prince Royal's Rm",'sandoria-15-accept-prior'} end
    elseif actor==17731611 and scene==50 then r={'sandoria',17,233,'Perfaumand','sandoria-17-prince-prior'}
    elseif actor==17387988 and scene==121 then
        r={'windurst',20,149,'Sedal-Godjal','windurst-20-sedal-prior'}
    elseif actor==17752117 then
        if scene==753 then r={'windurst',20,238,'Moreno-Toeno','windurst-20-seeker-prior'}
        elseif scene==758 then r={'windurst',20,238,'Moreno-Toeno','windurst-20-sedal-prior'} end
    elseif actor==17752080 and scene==724 then r={'windurst',18,238,'Tosuka-Porika','windurst-18-ring-prior'}
    elseif actor==17768483 and scene==114 then r={'windurst',10,242,'Rhy Epocan','windurst-10-trap-prior'}
    elseif actor==17748010 and scene==602 then r={'bastok',15,237,'Karst','bastok-15-accept-prior'}
    elseif actor==17768476 then
        if scene==192 then r={'windurst',14,242,'Door:Vestal Chamber','windurst-14-seal-entry-prior'}
        elseif scene==310 then r={'windurst',17,242,'Door:Vestal Chamber','windurst-17-accept-prior'}
        elseif scene==312 then r={'windurst',17,242,'Door:Vestal Chamber','windurst-17-oath-prior'}
        elseif scene==385 then r={'windurst',23,242,'Door:Vestal Chamber','windurst-23-brief-prior'}
        elseif scene==386 then r={'windurst',23,242,'Door:Vestal Chamber','windurst-23-return-prior'}
        elseif scene==407 then r={'windurst',23,242,'Door:Vestal Chamber','windurst-23-victory-prior'} end
    elseif actor==17768467 then
        if scene==311 then r={'windurst',17,242,'Kupipi','windurst-17-invitation-prior'}
        elseif scene==240 then
            if type(state.missions)=='table' and state.missions.nation==1 then
                r={'bastok',7,242,'Kupipi','bastok-5-first-windurst-offering-prior','windurst_first'}
            else r={'sandoria',7,242,'Kupipi','sandoria-5-first-windurst-offering-prior','windurst_first'} end
        elseif scene==243 then
            if type(state.missions)=='table' and state.missions.nation==1 then
                r={'bastok',9,242,'Kupipi','bastok-5-second-windurst-brief-prior','sandoria_first'}
            else r={'sandoria',9,242,'Kupipi','sandoria-5-second-windurst-brief-prior','bastok_first'} end
        elseif scene==245 then r={'bastok',9,242,'Kupipi','bastok-5-second-windurst-return-prior','sandoria_first'}
        elseif scene==247 then r={'sandoria',9,242,'Kupipi','sandoria-5-second-windurst-return-prior','bastok_first'} end
    elseif actor==17768486 then
        if scene==122 then r={'windurst',11,242,'Zubaba','windurst-11-first-brief-prior'}
        elseif scene==135 then r={'windurst',11,242,'Zubaba','windurst-11-first-gate-prior'}
        elseif scene==157 then r={'windurst',15,242,'Zubaba','windurst-15-accept-prior'} end
    elseif actor==17572267 and scene==68 then
        r={'windurst',16,194,'Gate: Magical Gizmo','windurst-16-jacks-prior'}
    elseif actor==17396214 and scene==46 then
        r={'windurst',17,151,'Kaa Toru the Just','windurst-17-oath-prior'}
    elseif actor==17760273 then
        if scene==91 then r={'windurst',0,240,'Hakkuru-Rinkuru','windurst-0-brief-prior'}
        elseif scene==147 then r={'windurst',10,240,'Hakkuru-Rinkuru','windurst-10-bauble-prior'}
        elseif scene==148 then r={'windurst',10,240,'Hakkuru-Rinkuru','windurst-10-brief-prior'}
        elseif scene==457 then r={'windurst',16,240,'Hakkuru-Rinkuru','windurst-16-charm-prior'}
        elseif scene==459 then r={'windurst',16,240,'Hakkuru-Rinkuru','windurst-16-gate-prior'} end
    elseif actor==17760274 then
        if scene==92 then r={'windurst',0,240,'Kuroido-Moido','windurst-0-brief-prior'}
        elseif scene==98 then r={'windurst',0,240,'Kuroido-Moido','windurst-0-orb-prior'}
        elseif scene==458 then r={'windurst',16,240,'Kuroido-Moido','windurst-16-charm-prior'}
        elseif scene==460 then r={'windurst',16,240,'Kuroido-Moido','windurst-16-gate-prior'} end
    elseif actor==17764372 then
        if scene==138 then r={'windurst',1,241,'Apururu','windurst-1-brief-prior'}
        elseif scene==143 or scene==145 then r={'windurst',1,241,'Apururu','windurst-1-collected-prior'}
        elseif scene==589 then r={'windurst',21,241,'Apururu','windurst-21-apururu-prior'}
        elseif scene==590 then r={'windurst',21,241,'Apururu','windurst-21-kupipi-prior'}
        elseif scene==593 then r={'windurst',21,241,'Apururu','windurst-21-glove-prior'}
        elseif scene==609 then r={'windurst',21,241,'Apururu','windurst-21-rescue-prior'}
        elseif scene==620 then r={'windurst',22,241,'Apururu','windurst-22-tower-prior'}
        elseif scene==621 then r={'windurst',22,241,'Apururu','windurst-22-lead-prior'} end
    elseif actor==17253039 and scene==47 then
        r={'windurst',1,116,'Pore-Ohre','windurst-1-charm-prior'}
    elseif actor==17731591 then
        if scene==24 then r={'sandoria',16,233,'Halver','sandoria-16-halver-hall-prior'}
        elseif scene==22 then r={'sandoria',16,233,'Halver','sandoria-16-halver-rose-prior'}
        elseif scene==58 then r={'sandoria',20,233,'Halver','sandoria-20-accept-prior'}
        elseif scene==102 then r={'sandoria',20,233,'Halver','sandoria-20-brief-prior'}
        elseif scene==26 then r={'sandoria',22,233,'Halver','sandoria-22-accept-prior'}
        elseif scene==1 then r={'sandoria',22,233,'Halver','sandoria-22-brief-prior'}
        elseif scene==29 then r={'sandoria',23,233,'Halver','sandoria-23-city-prior'}
        elseif scene==28 then r={'sandoria',23,233,'Halver','sandoria-23-feiyin-prior'}
        elseif scene==30 then r={'sandoria',23,233,'Halver','sandoria-23-hall-prior'}
        elseif scene==9 then r={'sandoria',23,233,'Halver','sandoria-23-tomb-prior'}
        elseif scene==533 then r={'sandoria',14,233,'Halver','sandoria-14-accept-prior'}
        elseif scene==534 then r={'sandoria',14,233,'Halver','sandoria-14-seal-entry-prior'}
        elseif scene==546 then r={'sandoria',15,233,'Halver','sandoria-15-accept-prior'}
        elseif scene==548 then r={'sandoria',15,233,'Halver','sandoria-15-brief-prior'} end
    elseif actor==17731598 and scene==556 then
        r={'sandoria',11,233,'Chalvatot','sandoria-11-chalvatot-prior'}
    elseif actor==17764466 then
        if scene==169 then r={'windurst',3,241,'Nanaa Mihgo','windurst-3-nanaa-coral-prior'}
        elseif scene==170 then r={'windurst',3,241,'Nanaa Mihgo','windurst-3-nanaa-key-prior'}
        elseif scene==173 then r={'windurst',3,241,'Nanaa Mihgo','windurst-3-nanaa-hideout-prior'} end
    elseif actor==17748011 then
        if scene==502 then r={'bastok',3,237,'Cid','bastok-3-cid-brief-prior'}
        elseif scene==764 then r={'bastok',18,237,'Cid','bastok-18-brief-prior'} end
    elseif actor==17748013 then
        if scene==711 then r={'bastok',3,237,'Naji','bastok-3-report-prior'}
        elseif scene==717 then r={'bastok',10,237,'Naji','bastok-10-brief-prior'}
        elseif scene==762 then r={'bastok',17,237,'Naji','bastok-17-rock-prior'}
        elseif scene==722 then r={'bastok',14,237,'Naji','bastok-14-battle-prior'} end
    elseif actor==17748015 then
        if scene==712 then r={'bastok',3,237,'Ayame','bastok-3-report-prior'}
        elseif scene==718 then r={'bastok',10,237,'Ayame','bastok-10-brief-prior'} end
    elseif actor==17748016 then
        if scene==716 then r={'bastok',10,237,'Iron Eater','bastok-10-brief-prior'}
        elseif scene==702 then r={'bastok',20,237,'Iron Eater','bastok-20-brief-prior'}
        elseif scene==768 then r={'bastok',20,237,'Iron Eater','bastok-20-second-prior'}
        elseif scene==769 then r={'bastok',23,237,'Iron Eater','bastok-23-brief-prior'}
        elseif scene==782 then r={'bastok',23,237,'Iron Eater','bastok-23-battle-prior'} end
    elseif actor==17747997 then
        if scene==372 then r={'bastok',4,237,'Alois','bastok-4-egg-prior'}
        elseif scene==774 then r={'bastok',22,237,'Alois','bastok-22-alois-prior'}
        elseif scene==775 then r={'bastok',22,237,'Alois','bastok-22-wolf-prior'}
        elseif scene==776 then r={'bastok',22,237,'Alois','bastok-22-return-prior'} end
    elseif actor==17809411 then
        if scene==98 then r={'bastok',17,252,'Gilgamesh','bastok-17-naji-prior'}
        elseif scene==99 then r={'bastok',17,252,'Gilgamesh','bastok-17-gilgamesh-prior'} end
    elseif actor==17481823 then
        if scene==201 then r={'bastok',16,172,'Drake Fang','bastok-16-brief-prior'}
        elseif scene==203 then r={'bastok',21,172,'Drake Fang','bastok-21-brief-prior'}
        elseif scene==204 then r={'bastok',21,172,'Drake Fang','bastok-21-first-prior'} end
    elseif actor==17735721 and scene==182 then
        r={'bastok',16,234,'Tall Mountain','bastok-16-brief-prior'}
    elseif actor==17748004 and scene==770 then
        r={'bastok',19,237,'Franziska','bastok-19-karst-prior'}
    elseif actor==17748017 then
        if scene==1011 then r={'bastok',19,237,'Malduc','bastok-19-battle-prior'}
        elseif scene==1008 then r={'bastok',2,237,'Malduc','bastok-2-parts-prior'}
        elseif scene==1002 then r={'bastok',11,237,'Malduc','bastok-11-accept-prior'} end
    elseif actor==17772545 then
        if scene==42 then r={'sandoria',12,243,'Nelcabrit','sandoria-12-letter-prior'}
        elseif scene==67 then r={'sandoria',12,243,'Nelcabrit','sandoria-12-letter-embassy-prior'}
        elseif scene==140 then r={'sandoria',12,243,'Nelcabrit','sandoria-12-letter-rescue-prior'} end
    elseif actor==17772547 then
        if scene==41 then r={'bastok',12,243,'Goggehn','bastok-12-letter-prior'}
        elseif scene==66 then r={'bastok',12,243,'Goggehn','bastok-12-embassy-prior'}
        elseif scene==139 then r={'bastok',12,243,'Goggehn','bastok-12-key-rescue-prior'}
        elseif scene==132 then r={'bastok',13,243,'Goggehn','bastok-13-embassy-prior'}
        elseif scene==135 then r={'bastok',13,243,'Goggehn','bastok-13-palace-prior'}
        elseif scene==35 then r={'bastok',13,243,'Goggehn','bastok-13-retained-stones-prior'} end
    elseif actor==17772549 then
        if scene==43 then r={'windurst',12,243,'Pakh Jatalfih','windurst-12-letter-prior'}
        elseif scene==68 then r={'windurst',12,243,'Pakh Jatalfih','windurst-12-embassy-prior'}
        elseif scene==141 then r={'windurst',12,243,'Pakh Jatalfih','windurst-12-key-rescue-prior'}
        elseif scene==134 then r={'windurst',13,243,'Pakh Jatalfih','windurst-13-embassy-prior'}
        elseif scene==137 then r={'windurst',13,243,'Pakh Jatalfih','windurst-13-palace-prior'}
        elseif scene==37 then r={'windurst',13,243,'Pakh Jatalfih','windurst-13-retained-stones-prior'} end
    elseif actor==17752080 then
        if scene==161 then r={'windurst',3,238,'Tosuka-Porika','windurst-3-tosuka-brief-prior'}
        elseif scene==168 then r={'windurst',3,238,'Tosuka-Porika','windurst-3-tosuka-hero-prior'} end
    end
    if not r then return nil end
    if type(context)~='table' or context.owner~=owner or context.zone~=r[3]
        or not integer(index,1,2047) or actor~=16777216+r[3]*4096+index
        or u16(10)~=r[3] or u16(14)~=0 or u16(16)~=r[3] or u16(18)~=0 then return false end
    -- Route-specific receipts require an already selected matching plan.
    -- Recheck table/record identities and value without creating or choosing a route.
    local route_records,route_record,route_key,selected_route
    if r[6] then
        route_key=M.rules[r[5]].key;route_records=c.mission_steps
        route_record=type(route_records)=='table' and route_records[route_key] or nil
        selected_route=type(route_record)=='table' and route_record.route or nil
        if selected_route~=r[6] then return false end
    end
    local m=state.missions;local detector=c.mission_step_detection
    if type(m)~='table' or type(m.current)~='table' or type(m.seen)~='table'
        or type(m.saved)~='table' or type(m.completed)~='table' then return false end
    local current,seen,saved,completed=m.current,m.seen,m.saved,m.completed
    local generation,donegen=seen[65535],seen[208]
    local nation=m.nation;local bits=completed[r[1]]
    local saved_flag=saved[r[1]]
    -- Reject contradictory same-owner history for these current-stage proofs.
    local strict=r[5]=='windurst-14-seal-entry-prior' or r[5]=='windurst-16-jacks-prior'
        or r[5]=='windurst-16-gate-prior' or r[5]=='windurst-17-oath-prior'
        or r[5]=='windurst-18-ring-prior' or r[5]=='windurst-19-door-prior'
        or r[5]=='windurst-19-romaa-prior' or r[5]=='windurst-20-sedal-prior'
        or r[5]=='windurst-23-victory-prior'
    if strict and bits~=nil then
        if type(bits)~='string' or #bits~=8
            or math.floor(bits:byte(math.floor(r[2]/8)+1)/2^(r[2]%8))%2==1 then return false end
    end
    local san,bas,win=current.sandoria,current.bastok,current.windurst
    local function eligible()
        return state.owner==owner and state.bound_config==c and state.missions==m
            and context.owner==owner and context.zone==r[3] and c.mission_step_detection==detector
            and owners[c]==owner and type(detector)=='table' and detector.owner==owner
            and type(detector.observations)=='table' and m.current==current and m.seen==seen
            and m.saved==saved and m.completed==completed and m.nation==nation
            and seen[65535]==generation and seen[208]==donegen and integer(generation,1,2147483647)
            and completed[r[1]]==bits and saved[r[1]]==saved_flag and not saved_flag
            and current.sandoria==san and current.bastok==bas and current.windurst==win
            and current[r[1]]==r[2]
            and (not r[6] or c.mission_steps==route_records and route_records[route_key]==route_record
                and route_record.route==selected_route and selected_route==r[6])
            and ((r[1]=='sandoria' and nation==0 and bas==nil and win==nil)
                or (r[1]=='windurst' and nation==2 and san==nil and bas==nil)
                or (r[1]=='bastok' and nation==1 and san==nil and win==nil))
    end
    if not eligible()then return false end
    local ok,match=pcall(function()
        local ent=core:GetMemoryManager():GetEntity()
        return ent:GetServerId(index)==actor and ent:GetName(index)==r[4]
            and ent:GetSpawnFlags(index)==2 and ent:GetType(index)==1
    end)
    if not ok or match~=true or not ready_identity(core,context) or not eligible()then return false end
    return r[5],r[6] and eligible or nil
end
-- Only Maryoh's exact no-parameter scenes witness these prior handoffs.
local function zilart_crystal_offer(c,state,e,owner,now,context,core)
    if e.id~=0x032 or e.size~=20 then return nil end
    local d=e.data
    local function u16(o)local a,b=d:byte(o+1,o+2);return a+b*256 end
    if u16(4)+65536*u16(6)~=17788931 then return nil end
    local scene=u16(12)
    if scene~=83 and scene~=84 then return nil end
    if type(context)~='table' or context.owner~=owner or context.zone~=247
        or u16(8)~=3 or u16(10)~=247 or u16(14)~=0 or u16(16)~=247 or u16(18)~=0 then return false end
    local m,q=state.missions,c.mission_step_detection
    if type(m)~='table' or type(m.current)~='table' or type(m.seen)~='table'
        or type(m.saved)~='table' or type(m.postponed)~='table' or type(m.completed)~='table' then return false end
    local current,seen,saved,postponed,completed=m.current,m.seen,m.saved,m.postponed,m.completed
    local generation,donegen,bits=seen[65535],seen[208],completed.zilart
    if bits~=nil and (type(bits)~='string' or #bits~=8 or bits:byte(3)>=128) then return false end
    local function eligible()
        return state.owner==owner and state.bound_config==c and state.missions==m
            and context.owner==owner and context.zone==247 and c.mission_step_detection==q
            and owners[c]==owner and type(q)=='table' and q.owner==owner and type(q.observations)=='table'
            and m.current==current and current.zilart==23
            and m.seen==seen and seen[65535]==generation and integer(generation,1,2147483647)
            and seen[208]==donegen and m.saved==saved and not saved.zilart
            and m.postponed==postponed and not postponed.zilart
            and m.completed==completed and completed.zilart==bits
    end
    if not eligible()then return false end
    local ok,match=pcall(function()
        local ent=core:GetMemoryManager():GetEntity()
        return ent:GetServerId(3)==17788931 and ent:GetName(3)=='Maryoh Comyujah'
            and ent:GetSpawnFlags(3)==2 and ent:GetType(3)==1
    end)
    if not ok or match~=true or not ready_identity(core,context) or not eligible()then return false end
    return observe(c,scene==83 and 'zilart-23-maryoh-papyrus-prior' or 'zilart-23-maryoh-crystal-prior',owner,now,eligible)
end
local function incoming_exact(c,state,event,owner,now,context,core)
    if not valid_owner(owner) or not state or state.owner~=owner or state.bound_config~=c
        or not integer(now,0,4102444800)then return false end
    local e=require('packet_event').read(event)
    if not e then return false end
    local crystal=zilart_crystal_offer(c,state,e,owner,now,context,core)
    if crystal~=nil then return crystal,true end
    local city_prior,city_guard=city_prior_offer(c,state,e,owner,context,core)
    if city_prior~=nil then
        if not city_prior then return false,true end
        return observe(c,city_prior,owner,now,city_guard),true
    end
    local bastok_prior=bastok_prior_offer(c,state,e,owner,context,core)
    if bastok_prior~=nil then
        if not bastok_prior then return false,true end
        return observe(c,bastok_prior,owner,now),true
    end
    if e.id==0x034 then
        if not telepoint_brief(c,state,e,owner,context,core)then return false end
        return observe(c,'cop-118-telepoint-brief',owner,now)
    end
    if e.id==0x032 then
        local prior=mission_offer_prior(c,state,e,owner,context,core)
        if prior then return observe(c,prior,owner,now)end
        if cid_prior_arrivals(c,state,e,owner,context,core)then
            return observe(c,'cop-258-cid-prior-arrivals',owner,now)
        end
        if cid_prior_branches(c,state,e,owner,context,core)then
            return observe(c,'cop-325-cid-prior-branches',owner,now)
        end
        local reload_brief=pherimociel_reload_brief(c,state,e,owner,context,core)
        if reload_brief~=nil then
            -- A fallback invalidated by a memory callback must not fall through
            -- into the old fresh-current path using newly mutated state.
            if not reload_brief then return false end
            return observe(c,'cop-118-pherimociel-reminder',owner,now)
        end
        local m=state.missions
        if type(context)~='table' or context.owner~=owner or context.zone~=243 or
            type(m)~='table' or type(m.current)~='table' or m.current.cop~=118 or
            type(m.saved)~='table' or m.saved.cop or type(m.postponed)~='table' or m.postponed.cop then return false end
        if e.size~=20 then return false end
        local d=e.data;local o=8
        local function u16(off)local a,b=d:byte(off+1,off+2);return a+b*256 end
        local function u32(off)local a,b,c,f=d:byte(off+1,off+4);return a+b*256+c*65536+f*16777216 end
        if u32(4)~=17772559 or u16(o)~=15 or u16(o+2)~=243 or u16(o+4)~=25 or
            u16(o+6)~=0 or u16(o+8)~=243 or u16(o+10)~=0 then return false end
        return observe(c,'cop-118-pherimociel-reminder',owner,now)
    end
    if e.id~=0x056 or e.size~=40 then return false end
    -- Only the current-missions snapshot can establish this evidence. A cached
    -- completion_progress value, scene start, outgoing choice or zone cannot.
    local lo,hi=e.data:byte(37,38);local section=lo+hi*256
    if section==0xD0 then
        local Missions=require('missions');local fresh=Missions.new();local m=state.missions
        if type(m)~='table' or type(m.completed)~='table' or not Missions.ingest(fresh,e) then return false,true end
        for _,g in pairs(city_groups)do if m.completed[g]~=fresh.completed[g] then return false,true end end
        return city_journal_receipts(c,state,core,context,now),true
    end
    if section==0x80 then
        local Missions=require('missions');local snapshot=Missions.new()
        if not Missions.ingest(snapshot,e) or snapshot.current.toau~=1 or
            not ready_identity(core,context) or context.owner~=owner or
            not current_toau(c,state,owner,1)then return false end
        return observe(c,'toau-1-opening-journal',owner,now)
    end
    if section~=65535 then return false end
    local Missions=require('missions');local snapshot=Missions.new()
    if not Missions.ingest(snapshot,e) or snapshot.postponed.cop then return false end
    local raw=snapshot.current.cop
    if raw==828 or raw==840 or raw==850 then
        local m=state.missions
        if not ready_identity(core,context) or context.owner~=owner
            or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop
            or type(m.postponed)~='table' or m.postponed.cop then return false end
        local rule=({[828]='cop-828-fate-journal',[840]='cop-840-angels-journal',
            [850]='cop-850-dawn-journal'})[raw]
        return observe(c,rule,owner,now)
    end
    if raw==748 or raw==800 or raw==818 then
        local m=state.missions
        if not ready_identity(core,context) or context.owner~=owner
            or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop
            or type(m.postponed)~='table' or m.postponed.cop then return false end
        local rule=({[748]='cop-748-calm-journal',[800]='cop-800-warrior-journal',
            [818]='cop-818-garden-journal'})[raw]
        local prior=observe(c,rule,owner,now)
        local live=cop_live_branch_receipts(c,snapshot,owner,now)
        return live or prior
    end
    if raw==718 or raw==728 or raw==738 then
        local m=state.missions
        if not ready_identity(core,context) or context.owner~=owner
            or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop
            or type(m.postponed)~='table' or m.postponed.cop then return false end
        local rule=({[718]='cop-718-chains-journal',[728]='cop-728-flames-journal',
            [738]='cop-738-fire-journal'})[raw]
        local prior=observe(c,rule,owner,now)
        local live=cop_live_branch_receipts(c,snapshot,owner,now)
        return live or prior
    end
    if raw==618 or raw==628 or raw==638 or raw==648 then
        local m=state.missions
        if not ready_identity(core,context) or context.owner~=owner
            or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop
            or type(m.postponed)~='table' or m.postponed.cop then return false end
        local rule=({[618]='cop-618-verse-journal',[628]='cop-628-place-journal',
            [638]='cop-638-questions-journal',[648]='cop-648-feared-journal'})[raw]
        return observe(c,rule,owner,now)
    end
    if raw==530 or raw==578 then
        local m=state.missions
        if not ready_identity(core,context) or context.owner~=owner
            or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop
            or type(m.postponed)~='table' or m.postponed.cop then return false end
        return observe(c,raw==530 and 'cop-530-desires-journal' or 'cop-578-three-paths-journal',owner,now)
    end
    if raw==438 or raw==448 or raw==518 then
        local m=state.missions
        if not ready_identity(core,context) or context.owner~=owner
            or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop
            or type(m.postponed)~='table' or m.postponed.cop then return false end
        local rule=({[438]='cop-438-worship-journal',[448]='cop-448-slanderous-journal',
            [518]='cop-518-tumult-journal'})[raw]
        return observe(c,rule,owner,now)
    end
    if raw==368 or raw==418 or raw==428 then
        local m=state.missions
        if not ready_identity(core,context) or context.owner~=owner
            or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop
            or type(m.postponed)~='table' or m.postponed.cop then return false end
        local rule=({[368]='cop-368-darkness-journal',[418]='cop-418-sheltering-journal',
            [428]='cop-428-savage-journal'})[raw]
        return observe(c,rule,owner,now)
    end
    if raw==350 or raw==358 then
        local m=state.missions
        if not ready_identity(core,context) or context.owner~=owner
            or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop
            or type(m.postponed)~='table' or m.postponed.cop then return false end
        return observe(c,raw==350 and 'cop-350-road-forks-journal' or 'cop-358-tending-journal',owner,now)
    end
    if raw==258 or raw==318 or raw==325 then
        local m=state.missions
        if not ready_identity(core,context) or context.owner~=owner
            or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop
            or type(m.postponed)~='table' or m.postponed.cop then return false end
        local rule=({[258]='cop-258-ancient-vows-journal',[318]='cop-318-wyrmking-journal',
            [325]='cop-325-vessel-journal'})[raw]
        return observe(c,rule,owner,now)
    end
    if raw==228 or raw==238 or raw==248 then
        local m=state.missions
        if not ready_identity(core,context) or context.owner~=owner
            or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop
            or type(m.postponed)~='table' or m.postponed.cop then return false end
        local rule=({[228]='cop-228-lost-city-journal',[238]='cop-238-distant-beliefs-journal',
            [248]='cop-248-eternal-melody-journal'})[raw]
        return observe(c,rule,owner,now)
    end
    if raw==138 or raw==218 then
        local m=state.missions
        if not ready_identity(core,context) or context.owner~=owner
            or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop
            or type(m.postponed)~='table' or m.postponed.cop then return false end
        local changed=observe(c,'cop-138-three-lights-journal',owner,now)
        if raw==218 then
            changed=observe(c,'cop-218-arrival-journal',owner,now) or changed
            changed=observe(c,'cop-218-invitation-journal',owner,now) or changed
        end
        return changed
    end
    if raw==128 then
        if not ready_identity(core,context) or context.owner~=owner
            or state.owner~=owner or state.bound_config~=c then return false end
        local m=state.missions
        if type(m)~='table' or type(m.current)~='table' or m.current.cop~=128
            or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
            or type(m.saved)~='table' or m.saved.cop or type(m.postponed)~='table' or m.postponed.cop then return false end
        return observe(c,'cop-128-arks-journal',owner,now)
    end
    local rule_id=raw==110 and 'cop-110-tower-journal' or raw==118 and 'cop-118-rites-journal' 
    if not rule_id then return false end
    if not ready_identity(core,context) or context.owner~=owner
        or state.owner~=owner or state.bound_config~=c then return false end
    return observe(c,rule_id,owner,now)
end
-- Receive the real packet once through the original path and independently
-- project its known ancestor history. Never replay/synthesize an earlier packet,
-- mutate current state, or run current-only NPC/branch evidence at another node.
function M.incoming(c,state,event,owner,now,context,core)
    local city=false
    if valid_owner(owner) and state and state.owner==owner and state.bound_config==c and type(context)=='table' and context.owner==owner then
        local e=require('packet_event').read(event)
        if e and e.id==0x056 and e.size==40 then
            local lo,hi=e.data:byte(37,38)
            if lo+hi*256==0xFFFF then
                local Missions=require('missions');local fresh=Missions.new();local m=state.missions
                if Missions.ingest(fresh,e) and m and m.nation==fresh.nation and city_groups[m.nation]
                    and m.current[city_groups[m.nation]]==fresh.current[city_groups[m.nation]] then
                    city=city_journal_receipts(c,state,core,context,now)
                end
            end
        end
    end
    local exact,terminal=incoming_exact(c,state,event,owner,now,context,core)
    exact=exact or city
    -- D0 cannot project CoP ancestry. Do not perform another native identity
    -- callback after the completed-journal receipt has already been decided.
    if terminal then return exact end
    if not valid_owner(owner) or not state or state.owner~=owner or state.bound_config~=c
        or not integer(now,0,4102444800) or not ready_identity(core,context)
        or context.owner~=owner then return exact end
    local e=require('packet_event').read(event)
    if not e or e.id~=0x056 or e.size~=40 then return exact end
    local lo,hi=e.data:byte(37,38);if lo+hi*256~=65535 then return exact end
    local Missions=require('missions');local fresh=Missions.new()
    if not Missions.ingest(fresh,e) or fresh.postponed.cop then return exact end
    local raw=fresh.current.cop;local rules=cop_ancestor_rules[raw]
    local m=state.missions
    if not rules or type(m)~='table' or type(m.current)~='table' or m.current.cop~=raw
        or type(m.seen)~='table' or not integer(m.seen[65535],1,2147483647)
        or type(m.saved)~='table' or m.saved.cop
        or type(m.postponed)~='table' or m.postponed.cop then return exact end
    local changed=false
    for _,id in ipairs(rules)do
        local applied=observe(c,id,owner,now)
        changed=applied or changed
    end
    return changed or exact
end
-- Scoped in-zone completion observer, sharing the normal suggest/auto/undo path.
function M.observe_dialogue(c,rule_id,owner,now)
    if not M.rules[rule_id] or not rule_id:match('^dialogue%-') then return false end
    return observe(c,rule_id,owner,now)
end
function M.lost_city_incoming(c,state,e,ctx,now)
    return require('cop_lost_city_detection').incoming(c,state,e,ctx,now,function(rule)
        return observe(c,rule,ctx.owner,now)
    end)
end
function M.lost_city_outgoing(c,state,e,ctx,now)
    require('cop_lost_city_detection').outgoing(c,state,e,ctx,now)
end
-- Keep this observer separate from the existing mission evidence semantics.
-- A single completed snapshot can carry independent receipts; do not stop at
-- the first bit, infer any omitted bit, or change observe/apply semantics.
local function observe_early(c,ids,context,now,guard)
    if type(ids)=='string'then return observe(c,ids,context.owner,now,guard)end
    local changed=false
    for _,id in ipairs(type(ids)=='table' and ids or {})do
        changed=observe(c,id,context.owner,now) or changed
    end
    return changed
end
function M.early_incoming(c,state,event,core,context,now)
    local id,guard=require('early_toau_detection').incoming(c,state,event,core,context,now)
    return observe_early(c,id,context,now,guard)
end
function M.early_refresh(c,state,core,context,now)
    local id=require('early_toau_detection').refresh(c,state,core,context,now)
    return observe_early(c,id,context,now)
end
function M.handover_incoming(c,state,event,core,context,now)
    local id=require('immortal_handover_detection').incoming(c,state,event,core,context,now)
    return observe_early(c,id,context,now)
end
return M
