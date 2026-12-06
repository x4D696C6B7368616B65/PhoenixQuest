-- Rejected ingress cannot supply evidence. It only invalidates private receipt
-- families to which its conservatively known packet ID could be relevant.
-- Unknown/unreadable/conflicting identities invalidate every scoped family.
-- Keep these sets aligned with each detector's actual incoming host hook.
local M={}
local journal={[0x00A]=true,[0x00B]=true,[0x056]=true}
local scenes={[0x00A]=true,[0x00B]=true,[0x056]=true,[0x032]=true,[0x034]=true}
local support={[0x00A]=true,[0x00B]=true,[0x01B]=true,[0x032]=true,[0x034]=true,[0x056]=true}
local special={[0x00A]=true,[0x00B]=true,[0x056]=true,[0x02A]=true}
local families={
    {'support_job_detection',support},
    {'nin_drk_detection',scenes},
    {'stash_sam_detection',special},
    {'paladin_detection',journal},
    {'quest_inventory_checkpoints',journal},
    {'bst_unlock_detection',journal},
    {'road_aht_detection',scenes},
    {'tenshodo_detection',scenes},
    {'loose_sam_reminder_detection',scenes},
    {'pledge_detection',scenes},
}
local function header_id(s)
    if type(s)~='string' or #s<2 then return nil end
    local a,b=s:byte(1,2);return (a+b*256)%512
end
function M.identity(event)
    local ok,id=pcall(function()
        local kind=type(event)
        if kind~='table' and kind~='userdata' and kind~='cdata'then return nil end
        local id,data,modified=event.id,event.data,event.data_modified
        if type(id)~='number' or id~=id or id%1~=0 or id<0 or id>511 then return nil end
        if header_id(data)~=id then return nil end
        if modified~=nil and header_id(modified)~=id then return nil end
        return id
    end)
    return ok and id or nil
end
function M.invalid(event)
    local id=M.identity(event)
    for _,entry in ipairs(families)do
        if id==nil or entry[2][id]then require(entry[1]).reset()end
    end
    return id
end
-- The outgoing Stash/SAM hook sees actions and trades only. Scene finishes
-- cannot supply or supersede its target-bound Treant request. Lifecycle or
-- unknown identities remain conservative full resets; classify capture only.
function M.invalid_stash_outgoing(snapshot)
    local id=M.identity(snapshot)
    if id==nil or id==0x00A or id==0x00B or id==0x01A or id==0x036 then
        require('stash_sam_detection').reset()
    end
    return id
end
return M
