-- Explicit required post-journal rewards only. Never changes journal/checklists,
-- awards XP, reads server-only variables, or treats absent items as payment.
local D=require('detector')
local M={}
function M.reset() M.config=nil;M.owner=nil;M.before={};M.live={} end
M.reset()
local function owner(c,state)
    local value=c.mog_rank and c.mog_rank.owner
    if type(value)=='string' and value~='' and state and state.owner==value then return value end
end
local function policy(g)
    local p=g and g.required_reward_tail
    if g and g.repeatable~=true and type(p)=='table' and type(p.steps)=='table' and #p.steps>0 then
        local first=#g.steps-#p.steps+1
        if first<1 then return end
        for n,id in ipairs(p.steps) do if g.steps[first+n-1].id~=id then return end end
        return p,first
    end
end
local function record(c,state,key)
    local who=owner(c,state);local q=c.quest_steps
    if who and q and q.reward_tail_owner==who then return q.reward_tails and q.reward_tails[key] end
end
local function put(c,state,key,status,proof)
    local who=owner(c,state);if not who then return false end
    c.quest_steps=c.quest_steps or {};local q=c.quest_steps
    if q.reward_tail_owner~=who then q.reward_tail_owner=who;q.reward_tails={} end
    q.reward_tails=q.reward_tails or {}
    local r=q.reward_tails[key]
    if r and r.state==status and r.proof==proof then return false end
    q.reward_tail_revision=(q.reward_tail_revision or 0)+1
    q.reward_tails[key]={state=status,proof=proof,token=q.reward_tail_revision}
    return true
end
local function flag(state,key,kind)
    if type(state)~='table' or type(state[kind])~='table' then return end
    local p,id=key:match('^(%d+):(%d+)$');p,id=tonumber(p),tonumber(id)
    if D.valid(p,id) then return D.flag(state,kind,p,id),state.saved and state.saved[p] end
end
-- This runs on the existing one-second ready-player scan. Cache the tiny opted-in
-- policy set by guide identity, not a full guide scan in a per-frame status call.
local function policies(guides)
    if M.guides~=guides then
        M.guides=guides;M.policies={}
        for key,g in pairs(guides) do local p=policy(g);if p then M.policies[key]=p end end
    end
    return M.policies
end
function M.refresh(c,state,core,context,guides)
    local who=owner(c,state)
    if not who or not context or context.owner~=who then M.reset();return false end
    local ok,player=pcall(function()
        local p=core:GetMemoryManager():GetPlayer();local level=p:GetMainJobLevel()
        if p:GetIsZoning()==0 and type(level)=='number' and level%1==0 and level>=1 and level<=99 then return p end
    end)
    if not ok or not player then M.reset();return false end
    if M.config~=c or M.owner~=who then M.reset();M.config=c;M.owner=who end
    local changed=false
    for key,p in pairs(policies(guides)) do
        local complete,saved=flag(state,key,'completed');local active=flag(state,key,'active')
        local progress=c.quest_steps and c.quest_steps.progress and c.quest_steps.progress[key]
        local r=record(c,state,key);local before=M.before[key]
        local held
        if p.pending_key_item then
            local success,value=pcall(function()return player:HasKeyItem(p.pending_key_item)end)
            if success and type(value)=='boolean' then held=value end
        end
        M.live[key]={held=held}
        if complete==true and not saved and not (progress and progress.repeat_run) and not (r and (r.state=='received' or r.state=='blocked')) then
            if held==true then
                changed=put(c,state,key,'pending','live_key_item') or changed
            elseif p.pending_key_item and r and r.state=='pending' then
                changed=put(c,state,key,'unknown','key_item_not_verified') or changed
            elseif (p.pending_key_item or p.journal_transition==true) and before and before.complete==false and before.active==true then
                changed=put(c,state,key,p.pending_key_item and 'unknown' or 'pending','journal_transition') or changed
            end
        end
        -- An active-section update may clear acceptance immediately before the
        -- completed section arrives. Keep the witnessed unfinished run until then.
        if not saved and complete==false then
            if active==true then M.before[key]={complete=false,active=true} end
        else M.before[key]=nil end
    end
    return changed
end
-- Observe relevant journal transitions atomically with the existing decoder,
-- before UI, shared-session and completion-hold consumers can see them. Only
-- opted-in regions are read twice; irrelevant packets never scan these policies.
function M.ingest(c,state,e,core,context,guides)
    if (e.id==0x00A or e.id==0x00B) and not e.injected and not e.blocked then M.reset() end
    local relevant=false
    if e.id==0x056 and not e.injected and not e.blocked and type(e.data)=='string' and #e.data>=0x28
        and (e.size==nil or type(e.size)=='number' and e.size%1==0 and e.size>=0x28 and e.size<=#e.data) then
        local a,b=e.data:byte(0x25,0x26);local section=a+b*256
        for key in pairs(policies(guides)) do
            local port=tonumber(key:match('^(%d+):'))
            if section==port or section==D.logs[port].completed then relevant=true;break end
        end
    end
    local changed=relevant and M.refresh(c,state,core,context,guides) or false
    local updated=D.ingest(state,e)
    if relevant and updated then changed=M.refresh(c,state,core,context,guides) or changed end
    return updated,changed
end
-- Host journal admission samples native reward facts before its final owner
-- check. Handles contain no caller-supplied authority and are single-use phases.
local prepared=setmetatable({},{__mode='k'})
local function sample(c,state,core,context,guides)
    local who=owner(c,state)
    if not who or not context or context.owner~=who then return {reset=true} end
    local ok,player=pcall(function()
        local p=core:GetMemoryManager():GetPlayer();local level=p:GetMainJobLevel()
        if p:GetIsZoning()==0 and type(level)=='number' and level%1==0 and level>=1 and level<=99 then return p end
    end)
    if not ok or not player then return {reset=true} end
    local result={owner=who,rows={}}
    for key,p in pairs(policies(guides)) do
        local held
        if p.pending_key_item then
            local success,value=pcall(function()return player:HasKeyItem(p.pending_key_item)end)
            if success and type(value)=='boolean' then held=value end
        end
        result.rows[#result.rows+1]={key=key,policy=p,held=held}
    end
    return result
end
local function apply_sample(c,state,observation)
    if observation.reset then M.reset();return false end
    local who=observation.owner
    if M.config~=c or M.owner~=who then M.reset();M.config=c;M.owner=who end
    local changed=false
    for _,row in ipairs(observation.rows) do
        local key,p,held=row.key,row.policy,row.held
        local complete,saved=flag(state,key,'completed');local active=flag(state,key,'active')
        local progress=c.quest_steps and c.quest_steps.progress and c.quest_steps.progress[key]
        local r=record(c,state,key);local before=M.before[key]
        M.live[key]={held=held}
        if complete==true and not saved and not (progress and progress.repeat_run) and not (r and (r.state=='received' or r.state=='blocked')) then
            if held==true then
                changed=put(c,state,key,'pending','live_key_item') or changed
            elseif p.pending_key_item and r and r.state=='pending' then
                changed=put(c,state,key,'unknown','key_item_not_verified') or changed
            elseif (p.pending_key_item or p.journal_transition==true) and before and before.complete==false and before.active==true then
                changed=put(c,state,key,p.pending_key_item and 'unknown' or 'pending','journal_transition') or changed
            end
        end
        if not saved and complete==false then
            if active==true then M.before[key]={complete=false,active=true} end
        else M.before[key]=nil end
    end
    return changed
end
function M.prepare_journal(c,state,e,core,context,guides)
    local relevant=false
    if e.id==0x056 and not e.injected and not e.blocked and type(e.data)=='string' and #e.data>=0x28
        and (e.size==nil or type(e.size)=='number' and e.size%1==0 and e.size>=0x28 and e.size<=#e.data) then
        local a,b=e.data:byte(0x25,0x26);local section=a+b*256
        for key in pairs(policies(guides)) do
            local port=tonumber(key:match('^(%d+):'))
            if section==port or section==D.logs[port].completed then relevant=true;break end
        end
    end
    if not relevant then return nil end
    local before=sample(c,state,core,context,guides)
    local updated=D.ingest(D.new(),e)
    local after=updated and sample(c,state,core,context,guides) or nil
    local handle={}
    prepared[handle]={config=c,state=state,before=before,after=after,phase='prepared'}
    return handle
end
function M.apply_journal_before(handle)
    local p=prepared[handle]
    if not p then return false end
    if p.phase~='prepared' then prepared[handle]=nil;return false end
    p.phase='before'
    return apply_sample(p.config,p.state,p.before)
end
function M.apply_journal_after(handle,updated)
    local p=prepared[handle]
    if not p then return false end
    prepared[handle]=nil -- Also revoke unused/rejected or out-of-order handles.
    if p.phase~='before' then return false end
    return updated and p.after and apply_sample(p.config,p.state,p.after) or false
end
function M.view(c,state,key,g,done,repeat_run)
    local p,first=policy(g);if not p or repeat_run then return end
    local complete=flag(state,key,'completed');if complete~=true then return end
    local r=record(c,state,key)
    local v={state=r and r.state or 'unverified',proof=r and r.proof,token=r and r.token,
        active=r~=nil and r.state~='received',first=first,policy=p}
    if v.state=='received' then
        v.label='Reward received (manual)';v.note='Receipt confirmed by you. Checklist edits keep this acknowledgement.'
    elseif v.state=='blocked' then
        v.label='Reward blocked (manual)';v.note=p.blocked_note
    elseif v.state=='unverified' then
        v.label='Reward unverified';v.note='Receipt unverified. Track only if this reward still needs attention.'
    else
        if p.pending_key_item and not (M.config==c and M.owner==owner(c,state) and M.live[key] and M.live[key].held==true) then v.state='unknown' end
        if v.state=='pending' then
            for index=first,#g.steps do if not done[g.steps[index].id] then v.next_step=g.steps[index];v.next_index=index;break end end
        end
        if v.next_step then
            v.label='Required reward pending'..(v.proof=='manual_tracking' and ' (manual)' or '')
            v.note=p.pending_note
        else
            v.state='unknown';v.label='Reward receipt unconfirmed';v.note=p.unknown_note
        end
    end
    return v
end
-- Only the dialogue observer calls this after its exact owner, fresh
-- completed journal, actor/scene and parameter checks. This is not payment.
function M.truth_offer(c,state)
    local key='112:80'
    local who=owner(c,state)
    if not who or state.bound_config~=c or flag(state,key,'completed')~=true then return false end
    local prog=c.quest_steps and c.quest_steps.progress and c.quest_steps.progress[key]
    if prog and (prog.manual_complete or prog.repeat_run) then return false end
    if require('quest_assist').helping(c,key) then return false end
    if c.step_detection and c.step_detection.mode and c.step_detection.mode[1]==0 then return false end
    local r=record(c,state,key);if r then return false end
    return put(c,state,key,'pending','exact_post_journal_offer')
end
-- Direct, explicit personal acknowledgements. Independent of mark/undo/reset and
-- of manual quest completion; no rank, notification, sharing or game API calls.
function M.set(c,state,key,g,action)
    local p=policy(g);local r=record(c,state,key)
    local progress=c.quest_steps and c.quest_steps.progress and c.quest_steps.progress[key]
    if not p or flag(state,key,'completed')~=true or not owner(c,state) or progress and progress.repeat_run then return false end
    if action=='received' then return put(c,state,key,'received','manual_receipt') end
    if action=='blocked' then return put(c,state,key,'blocked','manual_delivery_problem') end
    if action=='track' and (not r or r.state=='unknown' and r.proof=='manual_correction') then return put(c,state,key,p.pending_key_item and 'unknown' or 'pending','manual_tracking') end
    if action=='correct' and r and (r.state=='received' or r.state=='blocked') then return put(c,state,key,'unknown','manual_correction') end
    return false
end
return M
