-- Thin lifecycle adapter for read-only progression presentation. It does not
-- replace journal ingestion or any existing checkpoint/proof detector.
local H=require('mission_handoff')
local Q=require('quest_successors')
local N=require('quest_progress_notifications')
local W=require('wait_reminders')
local M={}
local function integer(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
function M.context(core,settings)
    local owner=require('journal_cache').owner(settings)
    if not owner then return nil end
    local ok,ctx=pcall(function()
        local mem=core:GetMemoryManager();local player=mem:GetPlayer();local party=mem:GetParty()
        local name,id=party:GetMemberName(0),party:GetMemberServerId(0)
        if type(name)~='string' or name=='' or not integer(id,1,4294967295)then return nil end
        local actual=tostring(id)..':'..name
        local zone=party:GetMemberZone(0)
        local ready=actual==owner and integer(zone,1,65535) and player:GetIsZoning()==0
        local level=player:GetMainJobLevel();ready=ready and integer(level,1,75)
        local result={owner=actual,ready=ready,zone=zone}
        local got,job=pcall(function()return player:GetMainJob()end)
        if ready and got and integer(job,1,18)then result.main_job=job;result.main_level=level end
        return result
    end)
    return ok and ctx or nil
end
function M.reset(c)
    H.reset(c);Q.reset(c);W.reset(c);N.reset()
end
function M.prepare(c,state,core,settings,preview)
    if preview then M.reset(c);return nil end
    local owner=require('journal_cache').owner(settings)
    if not owner or state.owner~=owner or state.bound_config~=c then M.reset(c);return nil end
    local ctx=M.context(core,settings)
    if ctx and ctx.owner~=owner then M.reset(c);return nil end
    W.bind(c,state,owner,function()
        -- Re-read actual settings, party and this exact state/config at every
        -- ownership-bearing write, not a cached scan or mutable rank owner.
        if preview or require('demo_showcase').live~=nil or require('journal_cache').owner(settings)~=owner or state.owner~=owner or state.bound_config~=c then return nil end
        local fresh=M.context(core,settings)
        return fresh and fresh.owner==owner and fresh.ready==true and fresh or nil
    end)
    Q.bind(c,owner)
    H.ready(c,state,ctx)
    Q.refresh(c,state,ctx)
    return ctx
end
function M.refresh(c,state,core,settings,counts,preview)
    M.prepare(c,state,core,settings,preview)
    if not preview then
        local changed=W.poll(c,state);N.collect(c,state,counts);return changed
    end
    return false
end
function M.accepted(c,state,event,core,settings,counts,preview)
    if preview then M.reset(c);return end
    local ctx=M.prepare(c,state,core,settings,preview)
    if ctx and ctx.owner~=state.owner then M.reset(c);return end
    if not ctx then H.ready(c,state,nil);Q.refresh(c,state,nil);return end
    Q.incoming(c,state,event,ctx)
    local changed=W.poll(c,state);N.collect(c,state,counts);return changed
end
function M.control_saved(c)
    return W.control_saved(c)
end
function M.zone(c,state,event)
    -- Both 0x00A and 0x00B are ordinary zoning in the existing detector.
    -- Producers retain session baselines; rendering waits for coherent identity.
    H.ready(c,state,nil);Q.incoming(c,state,event,nil);N.suspend(c)
end
return M
