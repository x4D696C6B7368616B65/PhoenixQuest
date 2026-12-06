-- Only two city acceptance legacy corrections. No imports or detector registration.
-- Snapshot shared original provenance before either scoped marker is persisted.
local M={}
local rawget,rawset,type,rawequal=rawget,rawset,type,rawequal
local public_generation=0
local latest_public
local tickets=setmetatable({},{__mode='k'}) -- opaque, callback-local provenance
local invalidated=setmetatable({},{__mode='k'}) -- runtime denial only; never proof
local specs={flames={key='80:26',step='step1',rule='bounded-journal-80-26-accepted'},
    headlines={key='96:37',step='accept',rule='bounded-journal-96-37-accepted'}}
local function record_snapshot(progress,spec)
    local record=type(progress)=='table' and rawget(progress,spec.key)
    local path={record=record,explicit=false}
    if type(record)~='table' then return path end
    path.done=rawget(record,'done');path.history=rawget(record,'history')
    if type(path.done)~='table' or type(path.history)~='table' then return path end
    local current=rawget(path.done,spec.step)
    if current~=nil and current~=false then return path end
    local index=1
    while rawget(path.history,index)~=nil do
        local entry=rawget(path.history,index)
        local proof=type(entry)=='table' and rawget(entry,'done')
        if type(proof)=='table' and rawget(proof,spec.step)==true then
            path.index=index;path.entry=entry;path.proof=proof;path.explicit=true;break
        end
        index=index+1
    end
    return path
end
local function capture_one(owner,original,store,name,path)
    local saved=rawget(store,name)
    if type(saved)=='table' and rawget(saved,'version')==2 then
        if not rawget(saved,'applied') and not rawget(saved,'rejected') then
            local prior_evidence=rawget(saved,'evidence_owner')
            if original.invalid or type(owner)~='string' or owner=='' or
                rawget(saved,'owner')~=owner or original.rank_owner~=owner or
                prior_evidence~=nil and prior_evidence~=owner or
                original.evidence~=nil and original.evidence~=owner or
                type(rawget(saved,'explicit_uncheck'))~='boolean' or
                rawget(saved,'explicit_uncheck')==true and not path.explicit then rawset(saved,'rejected',true) end
        end
        return saved
    end
    saved={version=2,target=specs[name].key..'/'..specs[name].step,owner=type(original.rank_owner)=='string' and original.rank_owner~='' and original.rank_owner or false,
        evidence_owner=original.evidence,explicit_uncheck=path.explicit,previous=saved}
    saved.rejected=original.invalid or saved.owner~=owner or original.evidence~=nil and original.evidence~=saved.owner
    rawset(store,name,saved)
    return saved
end
function M.capture(c,owner,public_boundary)
    if public_boundary then
        public_generation=public_generation+1;latest_public={config=c,owner=owner,admitted=false}
        if type(c)=='table' then invalidated[c]=nil end
    end
    if type(c)~='table' then return end
    if not public_boundary and latest_public and (not rawequal(latest_public.config,c) or not rawequal(latest_public.owner,owner)) then
        invalidated[c]={flames=true,headlines=true};return
    end
    if not public_boundary and latest_public and not latest_public.admitted then return end
    if invalidated[c] then return end -- denied fallback is marker-read-only
    -- One raw shared snapshot precedes either target's scoped marker writes.
    local rank=rawget(c,'mog_rank');local detector=rawget(c,'step_detection');local root=rawget(c,'quest_steps')
    local progress=type(root)=='table' and rawget(root,'progress')
    local original={rank_owner=type(rank)=='table' and rawget(rank,'owner'),invalid=detector~=nil and type(detector)~='table'}
    if type(detector)=='table' then original.evidence=rawget(detector,'evidence_owner') end
    local paths={flames=record_snapshot(progress,specs.flames),headlines=record_snapshot(progress,specs.headlines)}
    -- Never normalize step_detection; later original pre-bind helpers need it intact.
    local store=rawget(c,'city_acceptance_legacy')
    local new_store=store==nil
    if new_store then store={};rawset(c,'city_acceptance_legacy',store)
    elseif type(store)~='table' then invalidated[c]={flames=true,headlines=true};return end
    local prior_flames,prior_headlines=rawget(store,'flames'),rawget(store,'headlines')
    local function valid_prior(marker,name)
        return type(marker)=='table' and rawget(marker,'version')==2 and
            rawget(marker,'target')==specs[name].key..'/'..specs[name].step
    end
    if not new_store and (not valid_prior(prior_flames,'flames') or not valid_prior(prior_headlines,'headlines')) or
        rawget(store,'alias_rejected') or type(prior_flames)=='table' and
        (rawequal(prior_flames,prior_headlines) or rawequal(prior_flames,store)) or rawequal(prior_headlines,store) then
        rawset(store,'alias_rejected',true)
        invalidated[c]={flames=true,headlines=true};return
    end
    local flames=capture_one(owner,original,store,'flames',paths.flames)
    local headlines=capture_one(owner,original,store,'headlines',paths.headlines)
    local ticket={config=c,owner=owner,public_generation=public_generation,host_mode=latest_public~=nil,
        host_context_ok=not latest_public or rawequal(latest_public.config,c) and rawequal(latest_public.owner,owner),
        store=store,rank=rank,detector=detector,root=root,progress=progress,
        flames=flames,headlines=headlines,paths=paths,used={}}
    ticket.eligible={flames=paths.flames.explicit and rawget(flames,'explicit_uncheck')==true and not rawget(flames,'rejected') and not rawget(flames,'applied'),
        headlines=paths.headlines.explicit and rawget(headlines,'explicit_uncheck')==true and not rawget(headlines,'rejected') and not rawget(headlines,'applied')}
    local handle={};tickets[handle]=ticket
    if public_boundary then latest_public.handle=handle end
    return flames,headlines,handle
end
-- A failed token never writes into a newer settings namespace. Denial remains
-- runtime-only for that config and target; it cannot create saved authority.
local function deny(c,ticket,name,shared)
    if type(ticket)~='table' or not rawequal(ticket.config,c) then return false end
    local blocked=invalidated[c] or {};invalidated[c]=blocked
    if shared then blocked.flames=true;blocked.headlines=true else blocked[name]=true end
    return false
end
local function guarded(c,owner,ticket,name,handle)
    local spec=specs[name]
    if invalidated[c] and invalidated[c][name] then return false end
    if not spec or type(ticket)~='table' or not rawequal(ticket.config,c) then return false end
    local store=rawget(c,'city_acceptance_legacy');local q=rawget(c,'step_detection')
    local rank=rawget(c,'mog_rank');local root=rawget(c,'quest_steps')
    local progress=type(root)=='table' and rawget(root,'progress')
    if not ticket.host_context_ok or ticket.host_mode and (not latest_public or not rawequal(latest_public.config,c) or not rawequal(latest_public.owner,owner)) or
        ticket.public_generation~=public_generation or
        owner~=ticket.owner or not rawequal(store,ticket.store) or not rawequal(rank,ticket.rank) or not rawequal(root,ticket.root) or not rawequal(progress,ticket.progress) or
        type(ticket.detector)=='table' and not rawequal(q,ticket.detector) then return deny(c,ticket,name,true) end
    if type(store)~='table' or rawget(store,'alias_rejected') or
        rawequal(rawget(store,'flames'),rawget(store,'headlines')) or rawequal(rawget(store,'flames'),store) or rawequal(rawget(store,'headlines'),store) then
        return deny(c,ticket,name,true)
    end
    if type(owner)~='string' or owner=='' or type(rank)~='table' or rawget(rank,'owner')~=owner or
        type(q)~='table' or rawget(q,'evidence_owner')~=owner then return deny(c,ticket,name,true) end
    for index=1,2 do
        local target=index==1 and 'flames' or 'headlines';local s=specs[target]
        local marker=rawget(store,target)
        if type(marker)~='table' or rawget(marker,'version')~=2 or rawget(marker,'target')~=s.key..'/'..s.step then
            return deny(c,ticket,name,true)
        end
    end
    if latest_public and not latest_public.admitted then
        if not rawequal(latest_public.handle,handle) then return false end
        latest_public.admitted=true
    end
    if ticket.used[name] or not ticket.eligible[name] then return false end
    local saved=ticket[name];local path=ticket.paths[name]
    if type(store)~='table' or not rawequal(rawget(store,name),saved) or type(saved)~='table' or not path or
        type(progress)~='table' or not rawequal(rawget(progress,spec.key),path.record) or
        type(path.record)~='table' or not rawequal(rawget(path.record,'done'),path.done) or not rawequal(rawget(path.record,'history'),path.history) or
        type(path.history)~='table' or not rawequal(rawget(path.history,path.index),path.entry) or
        type(path.entry)~='table' or not rawequal(rawget(path.entry,'done'),path.proof) then return deny(c,ticket,name,false) end
    local done=type(path.done)=='table' and rawget(path.done,spec.step)
    if rawget(saved,'applied') or rawget(saved,'rejected') then return false end
    if type(owner)~='string' or owner=='' or type(rank)~='table' or rawget(rank,'owner')~=owner or
        type(q)~='table' or rawget(q,'evidence_owner')~=owner then return deny(c,ticket,name,true) end
    if rawget(saved,'explicit_uncheck')~=true or rawget(saved,'owner')~=owner or
        type(path.proof)~='table' or rawget(path.proof,spec.step)~=true or
        type(path.done)~='table' or done~=nil and done~=false then return deny(c,ticket,name,false) end
    return q
end
-- A core preparation/owner failure must not turn stale host work into a fresh
-- direct-module fallback. This affects runtime denial only, never newer settings.
function M.block_context(c,handle)
    local ticket=tickets[handle]
    if ticket and rawequal(ticket.config,c) and ticket.host_mode then deny(c,ticket,'flames',true)
    elseif latest_public and rawequal(latest_public.config,c) and type(c)=='table' then invalidated[c]={flames=true,headlines=true} end
end
function M.validate(c,owner,handle,name)
    local ticket=tickets[handle]
    local q=guarded(c,owner,ticket,name,handle)
    if q then ticket.used[name]=true;return q,ticket[name] end
end
return M
