-- PhoenixQuest balance values, not server difficulty ratings or solo-level advice.
-- Explicit authored-route ratings keep dialogue missions from paying boss XP.
local M={quest={},mission={}}
local function add(kind,xp,keys)for key in keys:gmatch('%S+')do M[kind][key]=xp end end
add('quest',75,'80:2 80:58 88:50 96:65 104:43 128:0 104:12 80:100 88:8 80:23 80:78 96:25 96:28 96:34 112:18')
add('quest',150,'80:10 80:19 80:6 80:61 88:1 88:25 96:4 104:11 104:17 104:19 104:20 104:27 104:28 104:29 104:30 104:4 104:5 104:92 112:10 112:24 128:2 80:113 88:84 96:94 104:90')
add('quest',300,'80:29 88:28 88:47 88:60 96:31 104:91 112:29 120:129 120:136 128:5 128:6 128:7')
for _,nation in ipairs({'sandoria','bastok','windurst'})do
    for _,id in ipairs({0,1,2,3,4,10,11})do M.mission[nation..':'..id]=150 end
    for _,id in ipairs({5,12,16,17,18,19,20,21,22})do M.mission[nation..':'..id]=300 end
    for _,id in ipairs({13,14,15})do M.mission[nation..':'..id]=500 end
    M.mission[nation..':23']=750
end
add('mission',75,'bastok:0 bastok:1 bastok:4 sandoria:11')
add('mission',150,'windurst:20')
add('mission',500,'sandoria:17 sandoria:21 sandoria:22 bastok:19 bastok:21 bastok:22 windurst:16 windurst:17 windurst:21')
add('mission',75,'zilart:0 zilart:4 zilart:6 zilart:14 zilart:18 zilart:20 zilart:22 zilart:24 zilart:27 zilart:30 zilart:31')
add('mission',300,'zilart:12 zilart:23')
add('mission',500,'zilart:8 zilart:10 zilart:16')
add('mission',750,'zilart:26 zilart:28')
add('mission',75,'cop:110 cop:138 cop:218 cop:238 cop:258 cop:318 cop:350 cop:368 cop:438 cop:578 cop:628 cop:648 cop:718 cop:728 cop:850')
add('mission',300,'cop:118 cop:448 cop:618')
add('mission',500,'cop:128 cop:228 cop:248 cop:325 cop:358 cop:418 cop:428 cop:518 cop:738 cop:748 cop:800 cop:818 cop:828')
add('mission',750,'cop:530 cop:638 cop:840')
for _,row in ipairs(require('mission_data').by_group.toau)do M.mission[row.key]=75 end
add('mission',150,'toau:0 toau:1 toau:8 toau:19 toau:26 toau:29 toau:33 toau:35 toau:39')
add('mission',300,'toau:12 toau:14 toau:21 toau:30')
add('mission',500,'toau:28 toau:34 toau:41')
add('mission',750,'toau:43')
M.labels={[75]='Routine',[150]='Standard',[300]='Challenging',[500]='Major',[750]='Epic'}
function M.get(kind,key)
    local xp=M[kind] and M[kind][key]
    return xp or 150,xp and M.labels[xp] or 'Standard (unrated)'
end
return M
