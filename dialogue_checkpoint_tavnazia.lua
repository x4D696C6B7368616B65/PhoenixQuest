-- Source-reviewed normal personal first-clear stages, Phoenix 197a6cf.
-- A later offer proves only its scripted stage/receipt. Combat preparation,
-- another party member's portal/trade use, repeat payouts and reward possession
-- are not guessed from generic dialogue.
local M={scenes={},journal={},ki={}}
local function scene(key,step,actor,name,event,source,finish,prior,zone,params,option,phase)
 M.scenes[#M.scenes+1]={key='112:'..key,step=step,actor=actor,name=name,event=event,source='scripts/quests/otherAreas/'..source..'.lua',
   finish=finish,prior=prior,zone=zone or 26,params=params or {},option=option or 0,phase=phase or 'active'}
end
local function j(key,a,c)M.journal[#M.journal+1]={key='112:'..key,accepted=a,complete=c}end
local function ki(key,n,name,steps,available)M.ki[#M.ki+1]={key='112:'..key,ki=n,name=name,steps=steps,available=available}end
scene(64,'step4',16883765,'Quelveuiat',121,'A_Hard_Days_Knight',nil,{'step1','step2','step3'})
j(64,{'step1'},{'step4'})
scene(68,'reward',16883781,'Nivorajean',228,'Paradise_Salvation_and_Maps',nil,{'accept','floorplans','report','wait'})
j(68,{'accept'},{'complete','reward'})
ki(68,605,'Piece of Ripped Floorplans',{'accept','floorplans'})
scene(69,'step5',16883782,'Epinolle',234,'Go_Go_Gobmuffin',nil,{'step1','step4'})
j(69,{'step1'},{'step5'})
-- These are first-clear journal endpoints only; repeat trade remains manual.
j(71,{'step1'},{'step3'})
j(76,nil,{'step5'})
scene(77,'step6',16883839,'Enaremand',534,'Behind_the_Smile',nil,{'step1','step2','step4','step5'})
j(77,{'step1'},{'step6'})
ki(77,704,'Red Oil',{'step1','step2','step4','step5'})
-- Cathedral Medallion is obtained only after trading amulet back at the
-- exact marker with credited original Para kill, before zoning.
ki(75,681,'Cathedral Medallion',{'step1','step2','step3','step4'})
-- Knocking: prerequisites, exact actor/scene, unique ladder, actual KI.
j(78,{'prepare','enaremand'},{'finish'})
scene(78,'chemioue',16883724,'Chemioue',536,'Knocking_on_Forbidden_Doors',{'chemioue'},{'prepare','enaremand'})
scene(78,'ladder',16888097,'Wooden Ladder',38,'Knocking_on_Forbidden_Doors',{'ladder'},{'prepare','enaremand','chemioue'},27,{27})
ki(78,709,'Mire Incense',{'prepare','enaremand','chemioue','ladder','incense'})
scene(78,'waterfall',16879979,'Waterfall ???',556,'Knocking_on_Forbidden_Doors',{'waterfall'},{'prepare','enaremand','chemioue','ladder','incense'},25,{0,709})
scene(78,'battle',16879979,'Waterfall ???',557,'Knocking_on_Forbidden_Doors',nil,{'prepare','enaremand','chemioue','ladder','incense','waterfall'},25,{0,709})
scene(78,'after',16879979,'Waterfall ???',558,'Knocking_on_Forbidden_Doors',nil,{'prepare','enaremand','chemioue','ladder','incense','waterfall','battle'},25)
ki(78,713,'Better Humes and Mannequins',{'prepare','enaremand','chemioue','ladder','incense','waterfall','battle','after'})
-- Witness bits are grouped: never infer all four from one speaker. Event 557
-- exists only for Option==30. 565/566 establish the two conversation stages.
j(80,{'step1'},{'step1','step2','step3','step4','step5','step6','step7','step8'})
scene(80,'step3',16883723,'Tressia',557,'In_Search_of_the_Truth',nil,{'step1','step2'})
scene(80,'step3',16883723,'Tressia',565,'In_Search_of_the_Truth',{'step3'},{'step1','step2'})
scene(80,'step4',16883723,'Tressia',566,'In_Search_of_the_Truth',nil,{'step1','step2','step3'})
ki(80,718,'Shaded Cruse',{'step1','step2','step3','step4'})
scene(80,'step8',16883864,'Final trail ???',558,'In_Search_of_the_Truth',nil,{'step1','step2','step3','step4','step5','step6','step7'},26,{0,718})
-- Reward tail is distinct from journal completion. 559 is offered only after
-- Tressia sets Option 2. Never infer cape receipt, even from final scene.
scene(80,'step9',16883723,'Tressia',562,'In_Search_of_the_Truth',{'step9'},nil,26,{},0,'completed')
scene(80,'step10',16883727,'Ondieulix',559,'In_Search_of_the_Truth',nil,{'step9'},26,{},0,'completed')
-- Uninvited Guests has repeat/reissue and defeat phases; do not treat a
-- missing permit or the 575 defeat reminder as victory.
ki(81,720,'Monarch Linn Patrol Permit',{'step1'})
scene(81,'step6',16883722,'Justinius',572,'Uninvited_Guests',nil,{'step1','step5'})
j(81,nil,{'step6'})
-- First-clear entries require their own letter or already-completed status;
-- the latter is excluded by accepted-only observation. The entry journal
-- proves the objective stage, not the particular travel route or registrant.
ki(82,719,'Letter from Shikaree X',{'step1'},true)
ki(83,721,'Letter from Shikaree Y',{'step1'},true)
scene(82,'step1',16883721,'Despachiaire',576,'Tango_with_a_Tracker',{'step1'},nil,26,{},0,'available')
scene(83,'step1',16883721,'Despachiaire',578,'Requiem_of_Sin',{'step1'},nil,26,{},0,'available')
j(82,{'step1','step3'},{'step5'})
j(83,{'step1','step3'},{'step5'})
return M
