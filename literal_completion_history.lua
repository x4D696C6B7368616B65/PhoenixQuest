-- Negative intent only for the two literal completed-journal endpoints.
-- Dependency-free: host calls this before existing binders normalize owners.
local M={}
local rawget,rawset,next,type,rawequal,ipairs=rawget,rawset,next,type,rawequal,ipairs
local denied=setmetatable({},{__mode='k'})
local tickets=setmetatable({},{__mode='k'})
local contexts=setmetatable({},{__mode='k'})
local generation,host_config,host_owner=0,nil,nil
local host_admitted=false
local reject
local captures=setmetatable({},{__mode='k'})
local origins=setmetatable({},{__mode='k'})
local keys={'104:59','128:27'}
local function same_owner(a,b)return type(a)=='string' and type(b)=='string' and a==b end
local function version_one(v)return type(v)=='number' and v==1 end
local function marker_tag(key)return 'literal-completion-v1:'..key..'/complete'end
-- Validate the original whole namespace before mutating any child. A late
-- alias retains its copied target tag through serializers that expand aliases.
local function tagged_namespace(saved)
    if type(saved)~='table' or not version_one(rawget(saved,'version')) then return false end
    local entries=rawget(saved,'entries');if type(entries)~='table'then return false end
    for _,key in ipairs(keys)do
        local e=rawget(entries,key)
        if type(e)~='table' or type(rawget(e,'target_tag'))~='string' or rawget(e,'target_tag')~=marker_tag(key)then return false end
    end
    return true
end
local function at(t,k)if type(t)=='table'then return rawget(t,k)end end
-- Private original negative proof. Never serialized, copied into history, or
-- refreshed by a later normalizing bind in the same context.
local function original_proof(c,key)
    local qs=rawget(c,'quest_steps');local progress=at(qs,'progress')
    local record=at(progress,key);local done=at(record,'done');local history=at(record,'history')
    local p={qs=qs,progress=progress,record=record,done=done,history=history,current=at(done,'complete'),eligible=false}
    if type(done)~='table' or p.current~=nil and p.current~=false or type(history)~='table'then return p end
    local i=1
    while rawget(history,i)~=nil do
        local row=rawget(history,i);local proof_done=at(row,'done')
        if at(proof_done,'complete')==true then
            p.index=i;p.row=row;p.proof_done=proof_done;p.eligible=true;return p
        end
        i=i+1
    end
    return p
end
local function original_context(c,owner)
    local rows={};for _,key in ipairs(keys)do rows[key]=original_proof(c,key)end
    return {owner=owner,generation=generation,rows=rows,rank=rawget(c,'mog_rank'),rank_owner=at(rawget(c,'mog_rank'),'owner'),q=rawget(c,'step_detection'),evidence_owner=at(rawget(c,'step_detection'),'evidence_owner')}
end
local function proof_continues(c,key,p)
    if not p or not p.eligible then return false end
    local now=original_proof(c,key)
    return now.eligible and rawequal(now.qs,p.qs) and rawequal(now.progress,p.progress) and
        rawequal(now.record,p.record) and rawequal(now.done,p.done) and rawequal(now.history,p.history) and
        rawequal(now.current,p.current) and now.index==p.index and rawequal(now.row,p.row) and rawequal(now.proof_done,p.proof_done)
end
local function pending(e)
    return type(e)=='table' and not rawget(e,'applied') and rawget(e,'rejected')==false and rawget(e,'explicit_uncheck')==true
end
local function origin_continues(c,owner,entries)
    local origin=origins[c]
    if not origin or origin.generation~=generation or not same_owner(origin.owner,owner)then return false end
    if not rawequal(rawget(c,'mog_rank'),origin.rank) or not same_owner(at(origin.rank,'owner'),origin.rank_owner) or not same_owner(origin.rank_owner,owner)then return false end
    local q=rawget(c,'step_detection')
    if origin.q~=nil and not rawequal(q,origin.q)then return false end
    if q~=nil and type(q)~='table'then return false end
    local evidence=at(q,'evidence_owner')
    if origin.evidence_owner~=nil then
        if not same_owner(evidence,origin.evidence_owner) or not same_owner(evidence,owner)then return false end
    elseif evidence~=nil and not same_owner(evidence,owner)then return false end
    for _,key in ipairs(keys)do
        if pending(at(entries,key)) and not proof_continues(c,key,origin.rows[key])then return false end
    end
    return true
end
local function valid(c,owner)
    local q=rawget(c,'step_detection')
    return type(owner)=='string' and owner~='' and same_owner(at(rawget(c,'mog_rank'),'owner'),owner) and
        (q==nil or type(q)=='table') and (at(q,'evidence_owner')==nil or same_owner(at(q,'evidence_owner'),owner))
end
local function capture(c,owner)
    if type(c)~='table'then return end
    -- Original provenance is stored data, never a value supplied by a getter.
    -- Rejection recording likewise cannot invoke a profile setter callback.
    if denied[c]then return rawget(c,'literal_completion_legacy')end
    local saved=rawget(c,'literal_completion_legacy')
    local previous=captures[c]
    local entries=at(saved,'entries')
    local origin=origins[c]
    if origin then
        if not origin_continues(c,owner,entries)then reject(c);return saved end
    else
        origin=original_context(c,owner);origins[c]=origin
    end
    local replaced=previous and (not rawequal(previous.saved,saved) or not rawequal(previous.namespace,entries))
    local tags_valid=tagged_namespace(saved)
    if previous then
        for _,key in ipairs(keys)do
            if not rawequal(at(entries,key),previous.entries[key])then replaced=true end
        end
    end
    local original_valid=valid(c,owner) and not replaced and (saved==nil or tags_valid)
    if type(saved)~='table' or not version_one(rawget(saved,'version')) or type(entries)~='table'then
        local malformed=saved~=nil or replaced
        entries={};saved={version=1,entries=entries}
        for _,key in ipairs(keys)do
            rawset(entries,key,{target_tag=not malformed and marker_tag(key) or nil,
                owner=type(owner)=='string' and owner or false,
                explicit_uncheck=not malformed and origin.rows[key].eligible or false,
                rejected=malformed or not original_valid})
        end
        rawset(c,'literal_completion_legacy',saved)
    else
        local seen={}
        for _,key in ipairs(keys)do
            local e=rawget(entries,key)
            if type(e)=='table'then
                if seen[e]then rawset(e,'rejected',true)else seen[e]=true end
            end
            if type(e)~='table'then rawset(entries,key,{rejected=true})
            elseif not tags_valid or replaced or previous and not rawequal(previous.entries[key],e)then rawset(e,'rejected',true)
            elseif not rawget(e,'applied') and (not original_valid or not same_owner(rawget(e,'owner'),owner) or
                type(rawget(e,'explicit_uncheck'))~='boolean' or type(rawget(e,'rejected'))~='boolean' or
                rawget(e,'explicit_uncheck')==true and not origin.rows[key].eligible)then
                rawset(e,'rejected',true)
            end
        end
    end
    local refs={}
    for _,key in ipairs(keys)do refs[key]=rawget(entries,key)end
    captures[c]={saved=saved,namespace=entries,entries=refs}
    return saved
end
M.before_bind=capture
-- Only the three real host boundaries advance this private generation. Direct
-- module binds retain their own graph/owner contract when no host was loaded.
local function context_ok(c,owner,epoch)
    return generation==epoch and (generation==0 or rawequal(host_config,c) and same_owner(host_owner,owner))
end
local function capture_context(c,owner,host_origin)
    local token={};contexts[token]={config=c,owner=owner,generation=generation,host_origin=host_origin}
    return token
end
function M.capture_context(c,owner)return capture_context(c,owner,false)end
function M.validate_context(token,c,owner)
    local t=type(token)=='table' and contexts[token]
    if t then contexts[token]=nil end
    local ok=t and rawequal(t.config,c) and same_owner(t.owner,owner) and context_ok(c,owner,t.generation) and
        (generation==0 or t.host_origin or host_admitted) and not denied[c] or false
    if ok and t.host_origin then host_admitted=true end
    if not ok and type(c)=='table'then reject(c)end
    return ok
end
function M.host_boundary(c,owner)
    generation=generation+1;host_config=c;host_owner=owner;host_admitted=false
    -- A genuinely new boundary reruns original-authority capture before any
    -- normalizer. Failure is recorded by that existing capture policy, not
    -- inferred from the preceding runtime-only rejection. Scans cannot do this.
    local original_valid=type(c)=='table' and valid(c,owner)
    if type(c)=='table'then denied[c]=nil;origins[c]=nil end
    local token=capture_context(c,owner,true)
    capture(c,owner)
    if not original_valid and type(c)=='table'then reject(c)end
    return token
end
-- Raw, callback-free snapshots retain identities as well as target values.
local function get(t,k)if type(t)=='table'then return rawget(t,k)end end
local function snapshot(v,seen)
    if type(v)~='table'then return {value=v} end
    seen=seen or {};if seen[v]then return seen[v]end
    local out={ref=v,fields={}};seen[v]=out
    for k,x in next,v do out.fields[k]=snapshot(x,seen)end
    return out
end
local function matches(v,s,seen)
    if not s.ref then return rawequal(v,s.value)end
    if not rawequal(v,s.ref)then return false end
    seen=seen or {};if seen[s]then return true end;seen[s]=true
    for k,x in next,s.fields do if not matches(rawget(v,k),x,seen)then return false end end
    for k in next,v do if s.fields[k]==nil then return false end end
    return true
end
reject=function(c)
    if rawequal(c,host_config)then host_admitted=false end
    local d=denied[c] or {};denied[c]=d
    for _,key in ipairs(keys)do d[key]=true end
end
local function graph(c,owner)
    local capture=captures[c];local saved=get(c,'literal_completion_legacy');local entries=get(saved,'entries')
    if not capture or not rawequal(saved,capture.saved) or not rawequal(entries,capture.namespace) or
        not version_one(get(saved,'version')) or not tagged_namespace(saved)then return nil end
    for _,key in ipairs(keys)do if not rawequal(get(entries,key),capture.entries[key])then return nil end end
    local q=get(c,'step_detection');local rank=get(c,'mog_rank')
    if type(owner)~='string' or owner=='' or not same_owner(get(rank,'owner'),owner) or not same_owner(get(q,'evidence_owner'),owner) then return nil end
    return saved,entries,q,rank
end
local function raw_explicit(record)
    local done=get(record,'done');local h=get(record,'history')
    if type(done)~='table' or get(done,'complete')~=nil and get(done,'complete')~=false or type(h)~='table'then return false end
    local i=1
    while rawget(h,i)~=nil do if get(get(rawget(h,i),'done'),'complete')==true then return true end;i=i+1 end
    return false
end
-- Called through references captured privately by step_detection at module load.
-- Opaque tickets are not settings and cannot be reconstructed from their fields.
function M.prepare_commit(c,owner)
    if type(c)~='table'then return nil end
    if not context_ok(c,owner,generation) or generation>0 and not host_admitted then reject(c);return nil end
    local saved,entries,q,rank=graph(c,owner)
    if not saved or not origin_continues(c,owner,entries)then reject(c);return nil end
    local qs=get(c,'quest_steps');local progress=get(qs,'progress');local plans={}
    for _,key in ipairs(keys)do
        local e=get(entries,key)
        if type(e)=='table' and not get(e,'applied') and get(e,'rejected')==false and get(e,'explicit_uncheck')==true and same_owner(get(e,'owner'),owner) and not (denied[c] and denied[c][key])then
            plans[#plans+1]={key=key,entry=e,suppress=raw_explicit(get(progress,key))}
        end
    end
    if #plans==0 then return nil end
    local token={};local rows={}
    for _,key in ipairs(keys)do
        rows[key]={record=snapshot(get(progress,key)),entry=snapshot(get(entries,key)),
            observation=snapshot(get(get(q,'observations'),key)),override=snapshot(get(get(q,'manual_overrides'),key))}
    end
    tickets[token]={config=c,owner=owner,generation=generation,origin=origins[c],capture=captures[c],saved=saved,entries=entries,q=q,rank=rank,qs=qs,progress=progress,
        observations=get(q,'observations'),overrides=get(q,'manual_overrides'),rows=rows}
    return token,q,plans
end
-- Early core authority rejection has no token yet. It must still revoke the
-- current host context so subsequent normalizers cannot remint permission.
-- Never-host-bound standalone calls keep their existing bind/retry behavior.
function M.reject_host_authority(c)
    if generation>0 and type(c)=='table'then reject(c)end
end
function M.abort_commit(token)
    local t=type(token)=='table' and tickets[token]
    if t then tickets[token]=nil;reject(t.config)end
end
function M.validate_commit(token,c,owner)
    if type(token)~='table'then return false end
    local t=tickets[token];tickets[token]=nil
    if not t or not rawequal(t.config,c) or not same_owner(t.owner,owner) then return false end
    if not context_ok(c,owner,t.generation) or not rawequal(captures[c],t.capture) or not rawequal(origins[c],t.origin)then reject(c);return false end
    local saved,entries,q,rank=graph(c,owner)
    if not saved or not origin_continues(c,owner,entries)then reject(c);return false end
    local qs=get(c,'quest_steps');local progress=get(qs,'progress')
    if not rawequal(saved,t.saved) or not rawequal(entries,t.entries) or not rawequal(q,t.q) or not rawequal(rank,t.rank) or
        not rawequal(qs,t.qs) or not rawequal(progress,t.progress) or not rawequal(get(q,'observations'),t.observations) or
        not rawequal(get(q,'manual_overrides'),t.overrides)then reject(c);return false end
    for _,key in ipairs(keys)do local row=t.rows[key]
        if not matches(get(progress,key),row.record) or not matches(get(entries,key),row.entry) or
            not matches(get(get(q,'observations'),key),row.observation) or not matches(get(get(q,'manual_overrides'),key),row.override)then
            reject(c);return false
        end
    end
    return true
end
return M
