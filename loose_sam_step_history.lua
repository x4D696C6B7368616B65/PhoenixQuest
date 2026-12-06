-- Denial-only history for exact Loose/SAM/Tenshodo/Honey/Rock Bottom checkpoint IDs. Never restores a
-- checked step, pending observation or authority to Apply. Raw migrations are
-- retained separately by legacy_step_recovery before ownership is rebound.
local M={}
local rules={}
local function add(id,key,steps)rules[id]={key=key,steps={}};for _,step in ipairs(steps)do rules[id].steps[step]=true end end
local loose={'accept','tracks','report-tracks','hantileon','report-hantileon'}
add('loose-accepted-journal','104:92',{'accept'})
add('loose-tracks-reminder','104:92',{'accept','tracks'})
add('loose-report-reminder','104:92',{'accept','tracks','report-tracks'})
add('loose-hantileon-reminder','104:92',{'accept','tracks','report-tracks','hantileon'})
add('loose-final-report-reminder','104:92',loose)
add('loose-legacy-retained','104:92',loose)
for id,step in pairs({['chocobo-loose-accept']='accept',['chocobo-loose-tracks']='tracks',['chocobo-loose-report']='report-tracks',['chocobo-loose-hantileon']='hantileon',['chocobo-loose-wait-start']='report-hantileon'})do add(id,'104:92',{step})end
add('sam-materials-ready-reminder','120:129',{'materials','wait'})
add('sam-reminder-legacy-retained','120:129',{'accept','materials','wait'})
add('sam-active-journal','120:129',{'accept'});add('sam-accepted','120:129',{'accept'});add('sam-forging','120:129',{'materials'});add('sam-ready','120:129',{'materials','wait'});add('sam-materials-finish','120:129',{'materials'})
add('tenshodo-application-owned','104:17',{'application'})
add('tenshodo-membership-confirmed','104:17',{'route','membership'})
add('tenshodo-jabbar-inquiry','104:17',{'route'})
add('tenshodo-silver-owl-inquiry','104:17',{'route'})
add('tenshodo-inquiry','104:17',{'route'})
add('tenshodo-form-jabbar','104:17',{'application'})
add('tenshodo-form-silver-owl','104:17',{'application'})
add('tenshodo-legacy-retained','104:17',{'route','application','membership'})
add('honey-accepted-journal','128:12',{'accept'})
add('honey-accept-legacy-retained','128:12',{'accept'})
add('bounded-journal-128-20-accepted','128:20',{'accept'})
add('rock-bottom-accept-legacy-retained','128:20',{'accept'})
-- Keep the existing serialized ledger name for backward-compatible recovery.
local keys={['128:20']={'accept'},['128:12']={'accept'},['104:92']=loose,['120:129']={'accept','materials','wait'},['104:17']={'route','application','membership'}}
local retained={['128:20']='rock-bottom-accept-legacy-retained',['128:12']='honey-accept-legacy-retained',['104:92']='loose-legacy-retained',['120:129']='sam-reminder-legacy-retained',['104:17']='tenshodo-legacy-retained'}
local function owner(v)return type(v)=='string' and v~='' end
local function at(t,k)return type(t)=='table' and t[k] or nil end
local function q(c)return type(c.step_detection)=='table' and c.step_detection or {}end
local function record(c,key)return at(at(c.quest_steps,'progress'),key)end
local function row(v,key,step)local r=type(v)=='table' and rules[v.rule_id];return r and r.key==key and r.steps[step]==true end
local function identity(c)local r=at(c.mog_rank,'owner');return owner(r) and r or q(c).evidence_owner end
local function source_owner(c,e)
    if type(e)=='table' and rules[e.rule_id] and rules[e.rule_id].key=='128:20' then return owner(e.owner) and e.owner or nil end
    return owner(e.owner) and e.owner or identity(c)
end
local function saved(c,who,key,step)return owner(who) and at(at(at(at(q(c).loose_sam_history,'owners'),who),key),step)end
local function each(c,key,step,fn,history)
    local d=q(c);local r=record(c,key)
    fn(at(at(d.observations,key),step));fn(at(at(d.historical_steps,key),step));fn(at(at(r,'detected'),step))
    if history then for _,snap in pairs(type(at(r,'history'))=='table' and r.history or {})do fn(at(at(snap,'detected'),step))end end
end
local function store(c,who,key,step,suppressed)
    if not owner(who)then return false end
    if type(c.step_detection)~='table'then c.step_detection={loose_sam_previous=c.step_detection}end
    local d=q(c);local changed=false
    if type(d.loose_sam_history)~='table' or type(d.loose_sam_history.owners)~='table'then d.loose_sam_history={owners={},previous=d.loose_sam_history};changed=true end
    local all=d.loose_sam_history.owners
    if type(all[who])~='table'then all[who]={previous=all[who]};changed=true end
    if type(all[who][key])~='table'then all[who][key]={previous=all[who][key]};changed=true end
    local prior=all[who][key][step]
    if not row(prior,key,step)then all[who][key][step]={rule_id=retained[key],no_xp=true,previous=prior};changed=true end
    if suppressed and all[who][key][step].suppressed~=true then all[who][key][step].suppressed=true;changed=true end
    return changed
end
-- A real owner's manual acceptance check that was already denied XP keeps
-- that denial across retirement; this creates no check or detector authority.
function M.remember_manual(c,key,step)
    local who=at(c.mog_rank,'owner')
    if key~='128:20' or step~='accept' or not owner(who) or q(c).evidence_owner~=who then return false end
    return store(c,who,key,step,true)
end
function M.capture(c,key)
    if key~=nil and not keys[key]then return false end
    local prior=identity(c);local d=q(c);local current=owner(d.evidence_owner) and d.evidence_owner or prior;local changed=false
    for k,steps in pairs(keys)do if key==nil or key==k then for _,step in ipairs(steps)do
        each(c,k,step,function(e)if row(e,k,step)then
            local who=source_owner(c,e)
            local trusted=k~='128:20' or at(c.mog_rank,'owner')==who and d.evidence_owner==who
            changed=store(c,who,k,step,trusted and e.status=='dismissed') or changed
        end end,true)
        if at(at(d.manual_overrides,k),step)==true and row(saved(c,current,k,step),k,step) and (k~='128:20' or at(c.mog_rank,'owner')==current and d.evidence_owner==current)then changed=store(c,current,k,step,true) or changed end
    end end end
    return changed
end
function M.historical(c,key,step)
    if not keys[key]then return false end
    local who=identity(c)
    if row(saved(c,who,key,step),key,step)then return true end
    local found=false
    each(c,key,step,function(e)if row(e,key,step)then found=true end end,true)
    if found then M.capture(c,key)end
    return found
end
function M.suppress(c,key,step)
    if not keys[key]then return false end
    M.capture(c,key)
    local d=q(c);local who=identity(c)
    if not row(saved(c,who,key,step),key,step)then return false end
    store(c,who,key,step,true);return true
end
local function clone(v,seen)
    if type(v)~='table'then return v end
    seen=seen or {};if seen[v]then return seen[v]end
    local out={};seen[v]=out;for k,x in pairs(v)do out[k]=clone(x,seen)end;return out
end
local function archive(c,key,who)
    local old=c.loose_sam_owner_recovery
    if type(old)~='table' or old.version~=1 or type(old.entries)~='table'then old={version=1,entries={},previous=old};c.loose_sam_owner_recovery=old end
    local d=q(c)
    old.entries[#old.entries+1]={target_owner=who,evidence_owner=d.evidence_owner,rank_owner=at(c.mog_rank,'owner'),key=key,
        record=clone(record(c,key)),observations=clone(at(d.observations,key)),historical_steps=clone(at(d.historical_steps,key)),manual_overrides=clone(at(d.manual_overrides,key))}
end
local bound=setmetatable({},{__mode='k'})
function M.reset()bound=setmetatable({},{__mode='k'})end
function M.invalidate(c)bound[c]=nil end
local function foreign_row(c,e,key,step,who)
    if not row(e,key,step)then return false end
    local own=source_owner(c,e);return owner(own) and own~=who
end
local function direct_foreign(c,who)
    local d=q(c)
    for key,steps in pairs(keys)do
        local r=record(c,key);local observations=at(d.observations,key);local history=at(d.historical_steps,key);local detected=at(r,'detected')
        for _,step in ipairs(steps)do
            if foreign_row(c,at(observations,step),key,step,who) or foreign_row(c,at(history,step),key,step,who) or foreign_row(c,at(detected,step),key,step,who)then return true end
        end
    end
    return false
end
function M.before_bind(c,who)
    if not owner(who)then return false end
    local prior=bound[c];local d=q(c)
    if prior and prior.owner==who and prior.q==c.step_detection and d.evidence_owner==who and not direct_foreign(c,who)then return false end
    local changed=M.capture(c)
    bound[c]={owner=who,q=c.step_detection,restore=true}
    if not owner(who)then return changed end
    for key,steps in pairs(keys)do
        local r=record(c,key);local archived=false
        for _,step in ipairs(steps)do
            local foreign=false
            each(c,key,step,function(e)if row(e,key,step) and owner(source_owner(c,e)) and source_owner(c,e)~=who then foreign=true end end,true)
            if foreign and key~='128:20' then
                if not archived then archive(c,key,who);archived=true end
                local function clear(v)
                    if type(v)~='table'then return end
                    local proof=at(v.detected,step)
                    if row(proof,key,step) and source_owner(c,proof)==who then return end
                    if type(v.done)=='table' and v.done[step]~=nil then v.done[step]=nil;changed=true end
                    if type(v.detected)=='table' and v.detected[step]~=nil then v.detected[step]=nil;changed=true end
                end
                clear(r);for _,snap in pairs(type(at(r,'history'))=='table' and r.history or {})do clear(snap)end
                for _,field in ipairs({'observations','historical_steps'})do
                    local rows=at(d[field],key)
                    if foreign_row(c,at(rows,step),key,step,who)then rows[step]=nil;changed=true end
                end
            end
        end
    end
    return changed
end
function M.after_bind(c,who)
    local state=bound[c]
    if not state or not state.restore or not owner(who) or q(c).evidence_owner~=who then return false end
    state.restore=false;local d=q(c);local changed=false
    for key,steps in pairs(keys)do for _,step in ipairs(steps)do
        local old=saved(c,who,key,step)
        if row(old,key,step)then
            d.historical_steps=type(d.historical_steps)=='table' and d.historical_steps or {}
            d.historical_steps[key]=type(d.historical_steps[key])=='table' and d.historical_steps[key] or {}
            local r=d.historical_steps[key][step]
            local distinct=key=='128:20' and type(r)=='table' and type(r.rule_id)=='string' and r.rule_id~='' and not row(r,key,step)
            if not distinct and (not row(r,key,step) or r.owner~=who or r.no_xp~=true)then d.historical_steps[key][step]={rule_id=retained[key],owner=who,no_xp=true};changed=true end
            if old.suppressed then
                d.manual_overrides=type(d.manual_overrides)=='table' and d.manual_overrides or {}
                d.manual_overrides[key]=type(d.manual_overrides[key])=='table' and d.manual_overrides[key] or {}
                if d.manual_overrides[key][step]~=true then d.manual_overrides[key][step]=true;changed=true end
            end
        end
    end end
    return changed
end
return M
