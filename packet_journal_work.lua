-- A finite data-only burst lane, not a cached journal/owner authorization.
-- Entity/inventory updates and synthesis animation/results do not carry journal state.
-- Their downstream observers and synchronous craft replay persistence still run.
-- Called only after packet_event.read. Actual journal, scene, zone and unknown
-- packet types always retain the full pre-normalization capture/bind sequence.
local M={}
function M.required(e,c,state,owner)
    if type(e)~='table' then return true end
    local id,size=rawget(e,'id'),rawget(e,'size')
    local data_only=(id==0x00E and type(size)=='number' and size>=48 and size<=256)
        or (id==0x01E and size==12) or (id==0x020 and size==44)
        or (id==0x030 and size==16) or (id==0x06F and size==56)
    if not data_only or type(c)~='table' or type(state)~='table'
        or type(owner)~='string' or owner=='' then return true end
    local rank,steps=rawget(c,'mog_rank'),rawget(c,'step_detection')
    -- Missing/replaced config or ownership must go through the original path.
    -- Do not normalize or repair anything to qualify for this optimization.
    if rawget(state,'bound_config')~=c or rawget(state,'owner')~=owner
        or type(rank)~='table' or rawget(rank,'owner')~=owner
        or type(steps)~='table' or rawget(steps,'evidence_owner')~=owner then return true end
    return false
end
return M
