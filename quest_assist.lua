-- Accepted-share visibility and optional helper checklists. Own quest history is separate.
local Guides=require('quest_guides')
local Catalog=require('catalog')
local M={}
-- Runtime journal identity is supplied only by local callers, never an invite.
local states=setmetatable({},{__mode='k'})
function M.can_help(c,state,key)
    if state then states[c]=state else state=states[c] end
    local owner=c.quest_shares and c.quest_shares.owner
    if type(owner)~='string' or owner=='' or not state or state.owner~=owner
        or state.bound_config~=c then return false end
    if type(key)~='string' then return false end
    local p,id=key:match('^(%d+):(%d+)$');p,id=tonumber(p),tonumber(id)
    local D=require('detector')
    if not D.valid(p,id) or D.flag(state,'completed',p,id)~=true then return false end
    local g=Guides[key]
    local r=c.quest_steps and c.quest_steps.progress and c.quest_steps.progress[key] or {}
    if g and g.repeatable and r.repeat_run and not r.manual_complete then return false end
    local tail=require('quest_reward_tail').view(c,state,key,g,r.done or {},r.repeat_run)
    return not (tail and tail.active)
end
function M.unbind(c) states[c]=nil end
function M.ensure(c)
    if type(c.quest_shares)~='table' then c.quest_shares={} end
    if type(c.quest_shares.sessions)~='table' then c.quest_shares.sessions={} end
    return c.quest_shares.sessions
end
function M.session(c,key,observed_at)
    local r=M.ensure(c)[key]
    if type(r)~='table' or r.active~=true or r.cancelled or r.declined
        or (r.expires_at and (type(r.expires_at)~='number' or r.expires_at<=(observed_at or os.time())))
        or not Catalog[key] then return end
    if r.mode=='quest' then return r end
    if r.mode=='help' and r.sender~=nil and (type(r.sender)~='string' or r.invitation_id~=r.sender:lower()..':'..key) then return end
    if r.mode=='help' and r.version==2 and r.owner==c.quest_shares.owner
        and M.can_help(c,nil,key) then return r end
end
function M.helping(c,key,observed_at)
    local r=M.session(c,key,observed_at);return r and r.mode=='help' or false
end
function M.visible(c,state,key)
    M.can_help(c,state,key)
    local r=M.session(c,key)
    return r~=nil and (r.mode=='help' or not require('quest_steps').status(c,state,key).completed)
end
function M.start(c,state,key,mode,sender,anchor,invitation_id)
    if not Catalog[key] or (mode~='quest' and mode~='help') then return false end
    M.ensure(c);states[c]=state
    local status=require('quest_steps').status(c,state,key)
    if mode=='help' and not M.can_help(c,state,key) then return false end
    if mode=='help' and sender~=nil and (type(sender)~='string' or invitation_id~=sender:lower()..':'..key) then return false end
    local old=M.session(c,key)
    if old and old.mode==mode and old.sender==sender then return true end -- Repeated acceptance never resets a run.
    local invited=type(sender)=='string' and type(invitation_id)=='string'
        and invitation_id==sender:lower()..':'..key
    local r={active=true,mode=mode,sender=sender,done={},history={},completion_label=status.label,
        version=2,owner=c.quest_shares.owner,invitation_id=invited and invitation_id or nil}
    M.ensure(c)[key]=r
    -- Sender position is a helper cursor, never evidence or prechecked progress.
    local a=mode=='help' and invited and require('share_targets').anchor(key,anchor)
    if a then r.start_step=a.step;r.start_index=a.index;r.focus_step=a.step end
    return true
end
function M.finish(c,key)
    local r=M.session(c,key);if not r then return false end
    if r.mode=='help' then require('mog_rank').help(c,key,'quest',r,(Guides[key] or {}).steps or {})end
    r.active=false;return true
end
function M.refresh(c,state)
    states[c]=state
    local changed=false
    for key,r in pairs(M.ensure(c))do
        if type(r)=='table' and r.active and r.mode=='help' and not M.session(c,key) then
            r.active=false;changed=true
        end
        if type(r)=='table' and r.active and r.mode=='quest' and require('quest_steps').status(c,state,key).completed then
            r.active=false;changed=true
        end
    end
    return changed
end
function M.view(c,state,key)
    states[c]=state
    local s=require('quest_steps').status(c,state,key)
    if not M.helping(c,key) then return s end
    local r=M.session(c,key);local out={}
    for k,v in pairs(s)do out[k]=v end
    out.helping=true;out.personal=s;out.completed=false;out.done=0;out.next_step=nil;out.next_index=nil
    -- A completed personal repeat may help on the original route. Never mix its
    -- two-row denominator with the helper session's canonical first-run rows.
    if require('quest_checklist_view').supported(key) then
        out.guide=require('quest_steps').effective_guide(c,key,'helper')
        out.total=#(out.guide and out.guide.steps or {});out.repeat_run=false
    end
    out.label='HELPING | '..r.completion_label
    for index,step in ipairs((out.guide or {}).steps or {})do
        if (r.done or {})[step.id] then out.done=out.done+1
        elseif not out.next_step then out.next_step=step;out.next_index=index end
    end
    if r.focus_step then
        for index,step in ipairs((out.guide or {}).steps or {})do
            if step.id==r.focus_step then out.next_step=step;out.next_index=index;break end
        end
    end
    return out
end
function M.focus(c,key,step_id)
    if not M.helping(c,key) then return false end
    for _,step in ipairs((Guides[key] or {}).steps or {})do
        if step.id==step_id then M.session(c,key).focus_step=step_id;return true end
    end
    return false
end
function M.mark(c,key,step_id,done)
    if type(done)~='boolean' or not M.helping(c,key) then return false end
    local found=false;for _,s in ipairs((Guides[key] or {}).steps or {})do if s.id==step_id then found=true;break end end
    if not found then return false end
    local r=M.session(c,key);r.done=r.done or {};r.history=r.history or {}
    if (r.done[step_id]==true)==done then return false end
    r.history[#r.history+1]={id=step_id,done=r.done[step_id]==true,focus_step=r.focus_step}
    while #r.history>20 do table.remove(r.history,1)end
    r.done[step_id]=done or nil
    if done and r.focus_step==step_id then
        r.focus_step=nil
        local after=false
        for _,step in ipairs((Guides[key] or {}).steps or {})do
            if after and not r.done[step.id] then r.focus_step=step.id;break end
            if step.id==step_id then after=true end
        end
    end
    if done and not (r.seeded or {})[step_id]then r.help_work=true;require('mog_rank').step(c,key,'quest',step_id,nil,true)end
    -- Leave the final checked step visible until the user chooses Finish helping.
    return true
end
function M.undo(c,key)
    local r=M.session(c,key);if not r or r.mode~='help' then return false end
    local prior=table.remove(r.history or {});if not prior then return false end
    r.done[prior.id]=prior.done or nil;r.focus_step=prior.focus_step
    if key=='128:5' and prior.blu_split_identify~=nil then r.done['identify-offering']=prior.blu_split_identify or nil end
    return true
end
function M.title(c,key,title)
    return M.helping(c,key) and ('<* HELPING *> '..title) or title
end
return M
