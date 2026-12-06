-- Read-only pilot: guarded follow-up scenes indicate specific EARLIER actions.
-- Never treat the currently opening scene, an outgoing choice, shop or AH as
-- successful completion. Public-source mappings require live Phoenix review.
-- Primary sources, exact NPC identities and open checks: STEP_DETECTION.md.
local M={revision='ee129a9062320d9fc5069d0249e975fb943c5fae',rules={},by_id={}}
local function rule(id,key,npc,zone,event,steps,reason,params)
    local r={id=id,key=key,npc=npc,index=npc%4096,zone=zone,event=event,steps=steps,reason=reason,params=params}
    M.rules[#M.rules+1]=r;M.by_id[id]=r
end
-- SAM pilot26/28/29 are retired. Scoped event29 validates fresh owner/journal
-- evidence in loose_sam_reminder_detection; legacy records migrate without XP.
local function u16(s,o) local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o) local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
local function parameters(s,r,id)
    if id==0x032 then return r.params==nil end
    for i=0,7 do
        local v=u32(s,8+i*4)
        if r.params=='timer' and i==0 then
            -- Remaining Vana'diel hours, not an elapsed-time estimate. No live
            -- duration assumption; a sub-hour remainder may encode as zero.
            if v>2147483647 then return false end
        elseif r.params=='mumeito' and i==0 then if v~=17809 then return false end
        elseif r.params=='offering' and i==6 then if v<1 or v>3 then return false end
        elseif v~=0 then return false end
    end
    return true
end
function M.parse(e)
    e=require('packet_event').read(e)
    if type(e)~='table' or e.injected or e.blocked then return nil end
    local id=e.id
    if id~=0x032 and id~=0x034 then return nil end
    local s=e.data;local size=id==0x032 and 20 or 52
    if type(s)~='string' or #s~=size or (e.size~=nil and e.size~=size) then return nil end
    if e.data_modified~=nil and e.data_modified~=s then return nil end
    local h=u16(s,0)
    if h%512~=id or math.floor(h/512)*4~=size then return nil end
    local o=id==0x032 and 8 or 40
    local npc,index,zone,event=u32(s,4),u16(s,o),u16(s,o+2),u16(s,o+4)
    -- Primary constructors: plain event uses flags=0; numeric event defaults
    -- to flags=8. No string events, updates or altered event flags are accepted.
    if u16(s,o+6)~=(id==0x032 and 0 or 8) or u16(s,o+8)~=zone or u16(s,o+10)~=0 then return nil end
    for _,r in ipairs(M.rules) do
        if npc==r.npc and index==r.index and zone==r.zone and event==r.event and parameters(s,r,id) then return r end
    end
    return nil
end
return M
