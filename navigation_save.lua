-- Runtime-only coalescing for cosmetic navigation. Gameplay saves remain immediate.
local M={quiet_seconds=2,max_seconds=10,retry_seconds=2}
local pending
local function valid_time(now)
    return type(now)=='number' and now==now and now>=0 and now<math.huge
end
function M.reset()pending=nil end
function M.has_pending()return pending~=nil end
function M.mark(config,owner,now)
    if type(config)~='table' or not valid_time(now)then return false end
    if not pending or pending.config~=config or pending.owner~=owner or now<pending.clock then
        pending={config=config,owner=owner,first=now,last=now,clock=now,retry=now,revision=1}
    else pending.last=now;pending.clock=now;pending.revision=pending.revision+1 end
    return true
end
function M.capture(config,owner)
    if pending and pending.config==config and pending.owner==owner then return pending,pending.revision end
end
function M.saved(config,owner,record,revision)
    if pending and pending==record and pending.revision==revision
        and pending.config==config and pending.owner==owner then pending=nil end
end
function M.is_pending(config,owner)
    return pending~=nil and pending.config==config and pending.owner==owner
end
function M.poll(config,owner,now,save)
    local p=pending
    if not p then return false end
    -- A settings switch saves the old cached table before its callback resets us.
    -- Never write a pending old owner's table through the current settings path.
    if p.config~=config or p.owner~=owner then pending=nil;return false end
    if not valid_time(now)then return false end
    if now<p.clock then p.first=now;p.last=now;p.retry=now end
    p.clock=now
    if now<p.retry or (now-p.last<M.quiet_seconds and now-p.first<M.max_seconds)then return false end
    p.retry=now+M.retry_seconds
    local revision=p.revision
    local ok,result=pcall(save)
    if ok and result~=false then
        if pending==p and p.revision==revision then pending=nil end
        return true
    end
    -- A detectable failure stays pending, with bounded retry frequency.
    return false
end
return M
