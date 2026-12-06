-- Passive job identities from the existing player memory API. Never sends actions.
local int=require('mastery').integer
local M={}
function M.reset() M.owner=nil;M.zone=nil;M.last=nil;M.baseline=nil;M.pending=nil end
M.reset()
local function same(a,b)return a and b and a.main==b.main and a.sub==b.sub end
function M.observe(ctx,main,sub,level,sublevel,now)
    -- Zero subjob is valid only with zero sublevel. Other incomplete reads lose
    -- continuity deliberately: a recovered snapshot is a baseline, not credit.
    if type(ctx)~='table' or type(ctx.owner)~='string' or ctx.owner=='' or not int(ctx.zone,1,511)
        or not int(now,0,4102444800) or not int(main,1,18) or not int(sub,0,18)
        or not int(level,1,75) or not int(sublevel,0,75)
        or main==sub or (sub==0 and sublevel~=0) or (sub>0 and sublevel==0) then M.reset();return false end
    if M.owner~=ctx.owner or M.zone~=ctx.zone or (M.last and (now<M.last or now-M.last>15))then M.reset()end
    M.owner=ctx.owner;M.zone=ctx.zone;M.last=now
    local pair={main=main,sub=sub}
    if same(pair,M.baseline)then M.pending=nil;return false end
    if not same(pair,M.pending) or now-M.pending.at>5 then
        pair.at=now;M.pending=pair;return false
    end
    if now<=M.pending.at then return false end -- duplicate same-second samples cannot confirm
    local changed=M.baseline~=nil
    M.baseline=pair;M.pending=nil
    return changed
end
function M.refresh(core,ctx,now)
    local ok,main,sub,level,sublevel=pcall(function()
        local p=core:GetMemoryManager():GetPlayer()
        if p:GetIsZoning()~=0 then return end
        return p:GetMainJob(),p:GetSubJob(),p:GetMainJobLevel(),p:GetSubJobLevel()
    end)
    if not ok then M.reset();return false end
    return M.observe(ctx,main,sub,level,sublevel,now)
end
return M
