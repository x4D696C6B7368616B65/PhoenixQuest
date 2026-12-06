-- Reviewed finish checkpoints, Phoenix ee129a9062320d9fc5069d0249e975fb943c5fae.
-- Exact final menu choices matter. No reward/completion claims from a scene.
-- See QUEST_CONVERSATIONS.md for sources, gates and deliberately omitted cases.
local rows={}
local function add(id,key,npc,zone,event,name,steps,options,params)
    rows[#rows+1]={id=id,key=key,npc=npc,index=npc%4096,zone=zone,event=event,
        name=name,steps=steps,options=options,params=params,family='quest',
        reason='Finished the mapped conversation with '..name..'; accepted final choice and server response observed.'}
end
-- Tenshodo uses available-state inquiry reminders and positive form/member-card evidence.
-- Road to Aht Urhgan uses fresh journal/KI and qualified later-reminder evidence.
-- BLU/PUP/COR unlocks use toau_unlock_detection only: no finish/ACK success.
return rows
