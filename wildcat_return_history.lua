-- Four Wildcat return endpoints only. This ledger denies automatic replay/XP;
-- it can never create a checkbox, observation, receipt, or current ownership.
-- The legacy badge observer, all20 NPC rows and their earned XP stay untouched.
local M={keys={['104:90']='bounded-journal-104-90-completed',
    ['88:84']='bounded-journal-88-84-completed',['80:113']='bounded-journal-80-113-completed',
    ['96:94']='bounded-journal-96-94-completed'}}
local bound=setmetatable({},{__mode='k'})
local rank_sources=setmetatable({},{__mode='k'})
local function at(t,k)return type(t)=='table' and t[k] or nil end
local function owner(v)return type(v)=='string' and v~='' end
local function q(c)return type(c.step_detection)=='table' and c.step_detection or {}end
local function record(c,key)return at(at(c.quest_steps,'progress'),key)end
local function exact(e,key)return type(e)=='table' and e.rule_id==M.keys[key] end
local function valid_row(e,key,kind)
    if not exact(e,key) or not owner(e.owner)then return false end
    if kind=='historical'then return e.no_xp==true end
    local t=e.seen_at
    if type(t)~='number' or t~=t or t%1~=0 or t<0 or t>4102444800 then return false end
    return kind~='observation' or e.no_xp==true and (e.status=='pending' or e.status=='applied' or e.status=='dismissed')
end
function M.manages(key)return M.keys[key]~=nil end
function M.registration(rule)
    if not M.manages(rule.key)then return true end
    return rule.id==M.keys[rule.key] and type(rule.steps)=='table' and #rule.steps==1 and rule.steps[1]=='return'
        and rule.no_xp==true and rule.journal_confirmation=='completed' and rule.prior_state_confirmation==nil
end
local function identity(c)
    local a=at(c.mog_rank,'owner');local b=q(c).evidence_owner
    -- Legacy unowned notes/claims need their original rank binding. An already
    -- rebound detector, absent rank owner or conflict cannot authenticate them.
    if owner(a) and (b==nil or b==a)then return a end
end
local function rank_source(c)
    local rank=c.mog_rank;if type(rank)~='table'then return nil end
    local old=rank_sources[rank]
    if old==nil then old=identity(c) or false;rank_sources[rank]=old end
    -- Generic detector bind precedes rank.bind. Never reinterpret an already
    -- authenticated claim during that transient mismatch, or after an in-place
    -- owner-field change; rank.bind replaces the container for a new owner.
    return old~=false and old or nil
end
local function malformed(row)
    return row~=nil and (type(row)~='table' or row.no_xp~=nil and row.no_xp~=true or row.suppressed~=nil and row.suppressed~=true)
end
local function ledger(c)
    local old=c.wildcat_return_history
    if type(old)=='table' and old.version==1 and type(old.owners)=='table' and type(old.uncertain)=='table' and type(old.archives)=='table' and type(old.legacy_seen)=='table'then
        local changed=false
        for key in pairs(M.keys)do
            local bad=malformed(old.uncertain[key])
            for who,rows in pairs(old.owners)do local r=at(rows,key);if r~=nil and (not owner(who) or malformed(r))then bad=true end end
            if bad and not (at(old.uncertain[key],'suppressed')==true and at(old.uncertain[key],'no_xp')==true)then
                old.uncertain[key]={suppressed=true,no_xp=true,previous=old.uncertain[key]};changed=true
            end
        end
        return old,changed
    end
    local a=at(c.mog_rank,'owner');local b=q(c).evidence_owner
    local quarantine={}
    if type(old)=='table'then
        -- A changed/malformed saved schema cannot authenticate an owner or
        -- erase represented denial. Quarantine only explicitly present keys.
        for key in pairs(M.keys)do
            local found=at(old.uncertain,key)~=nil
            for _,rows in pairs(type(old.owners)=='table' and old.owners or {})do if at(rows,key)~=nil then found=true end end
            if found then quarantine[key]={suppressed=true,no_xp=true}end
        end
    end
    c.wildcat_return_history={version=1,owners={},uncertain=quarantine,archives={},legacy_seen={},
        original_owner=owner(a) and a or false,original_evidence_owner=owner(b) and b or false,previous=old}
    return c.wildcat_return_history,true
end
local function entry(c,who,key,no_xp,suppressed)
    local d,changed=ledger(c);local rows
    if owner(who)then
        if type(d.owners[who])~='table'then d.owners[who]={};changed=true end
        rows=d.owners[who]
    else rows=d.uncertain end
    local old=rows[key]
    if type(old)~='table'then rows[key]={previous=old};old=rows[key];changed=true end
    if no_xp and old.no_xp~=true then old.no_xp=true;changed=true end
    if suppressed and old.suppressed~=true then old.suppressed=true;changed=true end
    return changed
end
local function stored(c,who,key)
    local d=c.wildcat_return_history
    if type(d)~='table' or d.version~=1 then return end
    return owner(who) and at(at(d.owners,who),key) or nil
end
local function uncertain(c,key)
    local d=c.wildcat_return_history
    return type(d)=='table' and d.version==1 and at(d.uncertain,key) or nil
end
local function each(c,key,fn,history)
    local d=q(c);local r=record(c,key)
    fn(at(at(d.observations,key),'return'),'observation');fn(at(at(d.historical_steps,key),'return'),'historical');fn(at(at(r,'detected'),'return'),'detected')
    if history then for _,s in pairs(type(at(r,'history'))=='table' and r.history or {})do fn(at(at(s,'detected'),'return'),'detected')end end
end
function M.capture(c,key)
    if key~=nil and not M.keys[key]then return false end
    local changed=false;local who=identity(c);local paid_owner=rank_source(c);local d=q(c)
    for k in pairs(M.keys)do if key==nil or key==k then
        local r=record(c,k);local unchecked=at(at(r,'done'),'return')~=true
        each(c,k,function(e,kind)
            if exact(e,k)then
                local own=valid_row(e,k,kind) and e.owner or nil
                changed=entry(c,own,k,true,not own or e.status=='dismissed' or unchecked and e.status=='applied') or changed
            elseif e~=nil then
                -- Unknown/malformed return provenance is not adopted or erased.
                -- It quarantines this endpoint only, never any badge/NPC row.
                changed=entry(c,nil,k,at(e,'no_xp')==true,true) or changed
            end
        end,true)
        local paid=at(at(c.mog_rank,'steps'),'quest:'..k..':return')==true
        local removed=at(at(d.manual_overrides,k),'return')==true
        local h
        if r~=nil or paid or removed then
            local made;h,made=ledger(c);changed=made or changed
        end
        if unchecked and h and not h.legacy_seen[k] then
            for _,s in pairs(type(at(r,'history'))=='table' and r.history or {})do
                -- An exact source-owned snapshot is accounted for above; do
                -- not relabel foreign automatic proof as an unowned manual note.
                if at(at(s,'done'),'return')==true and not exact(at(at(s,'detected'),'return'),k)then removed=true end
            end
        end
        -- Snapshot-only manual intent is captured once under the original
        -- saved identity. Retained history must not be reassigned on A→B→A.
        if h and not h.legacy_seen[k]then h.legacy_seen[k]={owner=who or false};changed=true end
        if paid then changed=entry(c,paid_owner,k,true,unchecked) or changed end
        if removed then changed=entry(c,who,k,false,true) or changed end
    end end
    return changed
end
function M.historical(c,key,step)
    if step~='return' or not M.keys[key]then return false end
    M.capture(c,key)
    local e=stored(c,identity(c),key);local u=uncertain(c,key)
    if at(e,'no_xp')==true or at(u,'no_xp')==true then return true end
    -- Cold credit/import can precede bind. A directly represented exact new
    -- source row denies credit even when its owner is foreign/unknown.
    local found=false;each(c,key,function(r)if exact(r,key)then found=true end end,true)
    return found
end
function M.denied(c,key,step)
    if step~='return' or not M.keys[key]then return false end
    local u=uncertain(c,key);if malformed(u) or at(u,'suppressed')==true then return true end
    local who=at(bound[c],'owner') or identity(c);local e=stored(c,who,key)
    return malformed(e) or at(e,'suppressed')==true
end
function M.overridden(c,key,step)
    if step~='return' or not M.keys[key]then return false end
    M.capture(c,key);return M.denied(c,key,step)
end
function M.suppress(c,key,step)
    if step~='return' or not M.keys[key]then return false end
    local changed=M.capture(c,key);local e=at(at(record(c,key),'detected'),'return')
    local who=exact(e,key) and owner(e.owner) and e.owner or identity(c)
    return entry(c,who,key,false,true) or changed
end
local function clone(v,seen)
    if type(v)~='table'then return v end
    seen=seen or {};if seen[v]then return seen[v]end
    local out={};seen[v]=out;for k,x in pairs(v)do out[k]=clone(x,seen)end;return out
end
local function stamp(e)return {value=e,rule=at(e,'rule_id'),owner=at(e,'owner'),status=at(e,'status'),seen_at=at(e,'seen_at'),no_xp=at(e,'no_xp')}end
local function unchanged(s,e)return s and s.value==e and s.rule==at(e,'rule_id') and s.owner==at(e,'owner') and s.status==at(e,'status') and s.seen_at==at(e,'seen_at') and s.no_xp==at(e,'no_xp')end
local function same(c,who)
    local old=bound[c];local d=q(c)
    if not old or old.owner~=who or old.q~=c.step_detection or old.rank~=c.mog_rank or old.rank_owner~=at(c.mog_rank,'owner') or old.evidence_owner~=d.evidence_owner or old.ledger~=c.wildcat_return_history then return false end
    for key in pairs(M.keys)do
        local r=record(c,key);local s=old[key]
        if not s or s.record~=r or s.history~=at(r,'history') or s.done~=at(at(r,'done'),'return') or s.paid~=at(at(c.mog_rank,'steps'),'quest:'..key..':return') or s.override~=at(at(d.manual_overrides,key),'return') or
            not unchanged(s.detected,at(at(r,'detected'),'return')) or not unchanged(s.observation,at(at(d.observations,key),'return')) or not unchanged(s.historical,at(at(d.historical_steps,key),'return'))then return false end
    end
    return true
end
local function cache(c,who)
    local d=q(c);local old={owner=who,q=c.step_detection,rank=c.mog_rank,rank_owner=at(c.mog_rank,'owner'),evidence_owner=d.evidence_owner,ledger=c.wildcat_return_history}
    for key in pairs(M.keys)do local r=record(c,key);old[key]={record=r,history=at(r,'history'),done=at(at(r,'done'),'return'),paid=at(at(c.mog_rank,'steps'),'quest:'..key..':return'),override=at(at(d.manual_overrides,key),'return'),
        detected=stamp(at(at(r,'detected'),'return')),observation=stamp(at(at(d.observations,key),'return')),historical=stamp(at(at(d.historical_steps,key),'return'))}end
    bound[c]=old
end
function M.invalidate(c)bound[c]=nil end
function M.before_bind(c,who)
    if same(c,who)then return false end
    local changed=M.capture(c)
    if not owner(who)then cache(c,who);return changed end
    local d=q(c)
    for key in pairs(M.keys)do
        local r=record(c,key);local archived=false
        local function foreign(e,kind)return valid_row(e,key,kind) and e.owner~=who end
        local function archive()
            if archived then return end
            local h=ledger(c);h.archives[#h.archives+1]={key=key,target_owner=who,evidence_owner=d.evidence_owner,rank_owner=at(c.mog_rank,'owner'),
                record=clone(r),observations=clone(at(d.observations,key)),historical_steps=clone(at(d.historical_steps,key)),manual_overrides=clone(at(d.manual_overrides,key))};archived=true
        end
        local function clear(rec)
            if type(rec)=='table' and foreign(at(rec.detected,'return'),'detected')then
                archive();if type(rec.done)=='table'then rec.done['return']=nil end;rec.detected['return']=nil;changed=true
            end
        end
        clear(r);for _,s in pairs(type(at(r,'history'))=='table' and r.history or {})do clear(s)end
        for _,field in ipairs({'observations','historical_steps'})do
            local rows=at(d[field],key)
            if foreign(at(rows,'return'),field=='observations' and 'observation' or 'historical')then archive();rows['return']=nil;changed=true end
        end
    end
    cache(c,who);return changed
end
function M.after_bind(c,who)cache(c,who);return false end
return M
