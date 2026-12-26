-- Reviewed Phoenix 197a6cf3092fa21bb08c41b8a24c1358b875bed0 routes.
-- Nation missions are selected by the player; the values below are ONLY
-- permitted observed successors, never predicted eligibility or completion.
-- Sources: scripts/globals/missions.lua missionType/getMissionMask;
-- scripts/missions/{sandoria,bastok,windurst} reward.rank/acceptance;
-- 2-3 raw sub-missions 6..9 are folded into canonical 5 by missions.lua.
local M={edges={}}
local common={
    [0]={1}, [1]={2}, [2]={3}, [3]={4,5}, [4]={5}, [5]={10},
    [10]={11,12}, [11]={12}, [12]={13}, [13]={14}, [14]={15},
    [15]={16}, [16]={17}, [17]={18}, [18]={19}, [19]={20},
    [20]={21}, [21]={22}, [22]={23},
}
-- Repeatable sources require an incomplete, pinned current witness. In
-- particular, lasting completion bits do not establish any replay's finish.
local repeatable={
    sandoria={[0]=true,[1]=true,[2]=true,[4]=true,[10]=true,[11]=true},
    bastok={[2]=true,[4]=true,[11]=true},
    windurst={[4]=true,[11]=true},
}
local function add(group,from,targets,current_section,done_section,nation)
    local edge={group=group,from=from,targets={},section=current_section,done_section=done_section,
        nation=nation,repeatable=repeatable[group] and repeatable[group][from]==true or false}
    for _,id in ipairs(targets)do edge.targets[group..':'..id]=true end
    M.edges[group..':'..from]=edge
end
for nation,group in pairs({[0]='sandoria',[1]='bastok',[2]='windurst'})do
    for from,targets in pairs(common)do add(group,from,targets,0xFFFF,0xD0,nation) end
end
-- Server-script reward.nextMission, not numeric adjacency; Zilart IDs are
-- deliberately sparse. These stories do not use the gate guard's repeat mask.
local zilart={0,4,6,8,10,12,14,16,18,20,22,23,24,26,27,28,30,31}
for i=1,#zilart-1 do add('zilart',zilart[i],{zilart[i+1]},0xFFFF,0xD0)end
-- 01/02 retain their special pre-existing live-current receipt path. 03..47
-- each has a matching nextMission reward in scripts/missions/toau/NN_*.lua.
for i=2,46 do add('toau',i,{i+1},0x80,0xD8)end
return M
