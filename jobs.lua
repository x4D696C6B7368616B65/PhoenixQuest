-- Journal evidence and personal job notes stay distinct from a live job roster.
local Data=require('job_data')
local Steps=require('quest_steps')
local M={rows=Data.rows}
local function find(id) for _,r in ipairs(M.rows) do if r.id==id then return r end end end
function M.status(c,state,id)
    local r=find(id);if not r then return nil end
    if r.base then return {label='Starting job',base=true,unlocked=true,source='reference'} end
    local s=Steps.status(c,state,r.final_key)
    local note=c.job_notes and c.job_notes[tostring(id)]
    if s.live_complete then return {label='Unlock quest completed (journal)',unlocked=true,source='journal',quest=s,note=note} end
    if note then return {label=note.unlocked and 'Unlocked (your confirmation)' or 'Not unlocked (your note)',unlocked=note.unlocked,source='manual',quest=s,note=note} end
    if s.manual_complete then return {label='Unlock quest completed (manual)',unlocked=true,source='manual_quest',quest=s} end
    return {label=s.active and 'Unlock quest active' or 'Unlock not confirmed',source='unknown',quest=s}
end
function M.confirm(c,id,value,now)
    local row=find(id);if not row or row.base or (value~=nil and type(value)~='boolean') then return false end
    local key=tostring(id);c.job_notes=c.job_notes or {}
    local old=c.job_notes[key]
    if value==nil then if not old then return false end;c.job_notes[key]=nil;return true end
    if old and old.unlocked==value then return false end
    c.job_notes[key]={unlocked=value,at=now or os.time()};return true
end
return M
