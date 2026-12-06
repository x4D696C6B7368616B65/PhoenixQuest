-- Opt-in, session-only metadata. Never serializes config, chat, packets or owners.
-- This is instrumentation, not a detector and never authorizes an application.
local M={capacity=96,line_limit=300}
local enabled,config,owner,filter=false,nil,nil,nil
local ring,head,count,sequence,revision={},0,0,0,0
local current,last_by_step,applied_by_step,unmatched=nil,{},{},{}
local window={}
local acceptance_index
local packets={[0x032]=true,[0x034]=true,[0x056]=true,[0x00A]=true,[0x00B]=true,[0x02A]=true,[0x037]=true,[0x055]=true,[0x05B]=true,[0x036]=true}
local reasons={off=true,owner_mismatch=true,helper=true,invalid_time=true,manual_complete=true,repeat_run=true,
    already_checked=true,manual_override=true,dismissed=true,already_applied=true,suggest_mode=true,
    no_pending_observation=true,invalid_rule=true,missing_guide=true,missing_checkpoint=true,
    apply_no_change=true,observed=true,applied=true,host_rejected=true,no_rule_match=true}
local function clean(v,n)
    if type(v)~='string' then return '-' end
    return v:gsub('[%c]',' '):sub(1,n or 72)
end
local function token(v,n)
    return type(v)=='string' and v:match('^[%w_:%.%-]+$') and #v<=(n or 96) and v or '-'
end
local function clear()
    ring={};head=0;count=0;sequence=0;revision=0;current=nil;last_by_step={};applied_by_step={};unmatched={};window={}
end
function M.reset()enabled=false;config=nil;owner=nil;filter=nil;acceptance_index=nil;clear()end
local function active(c)
    return enabled and c==config
end
function M.enabled(c)return active(c)end
local function push(row)
    head=head%M.capacity+1
    local old=ring[head]
    if old and old.lookup and last_by_step[old.lookup]==old then last_by_step[old.lookup]=nil end
    if old and old.lookup and applied_by_step[old.lookup]==old then applied_by_step[old.lookup]=nil end
    if old and unmatched[old.source]==old then unmatched[old.source]=nil end
    sequence=sequence+1;row.sequence=sequence;ring[head]=row;count=math.min(count+1,M.capacity)
    return row
end
local function each(fn)
    for n=1,count do local row=ring[(head-count+n-1)%M.capacity+1];fn(row)end
end
local function unrecognized(row)
    -- Coalesce unrelated ingress by bounded source. It must not evict a selected
    -- quest's useful history once per packet or once per chat message.
    local prior=unmatched[row.source]
    if prior then prior.occurrences=math.min(1000000,(prior.occurrences or 1)+1);prior.reason=row.reason;return end
    row.key=filter or '-';row.name='-';row.checkpoint='-';row.confidence='unrecognized'
    row.advanced=false;row.persistence='not_applicable';row.ui='unknown';row.matched=false;row.occurrences=1
    unmatched[row.source]=push(row)
end
function M.finish(c)
    if not active(c) then return end
    if current and current.ingress and not current.matched then unrecognized(current)end
    current=nil
end
-- owner is compared in memory only; it never appears in a trace row or output.
function M.ingress(c,e,direction,accepted,scope_owner)
    if not enabled then return end
    if c~=config or scope_owner~=owner then M.reset();return end
    M.finish(c)
    local id=type(e)=='table' and e.id
    if type(id)~='number' or id%1~=0 or id<0 or id>511 then id=nil end
    if id and not packets[id] then return end
    local source=(direction=='out' and 'packet_out/' or 'packet_in/')..(id and string.format('0x%03X',id) or 'unknown')
    current={source=source,ingress=true,reason=accepted and 'no_rule_match' or 'host_rejected'}
    if accepted and id==0x056 and type(e.data)=='string' and #e.data==40 then
        local a,b=e.data:byte(37,38);current.journal_section=a+b*256
    end
end
function M.source(c,source)
    if not active(c) then return end
    M.finish(c)
    -- Refresh has no ingress record: no receipt must be invented for a poll.
    if source=='refresh' then current={source='refresh'} end
end
function M.text(c,scope_owner)
    if not enabled then return end
    if c~=config or scope_owner~=owner then M.reset();return end
    unrecognized({source='text_in',reason='no_rule_match'})
end
local function accepted_endpoints()
    if not acceptance_index then
        acceptance_index={}
        for _,rule in pairs(require('step_events').by_id)do
            if rule.journal_confirmation=='accepted' then acceptance_index[rule.key]=true end
        end
    end
    return acceptance_index
end
function M.registered(rule)
    if acceptance_index and rule.journal_confirmation=='accepted' then acceptance_index[rule.key]=true end
end
-- Hooked into the existing changed-section Quest started recognition. There is
-- no extra journal/catalog scan; only this key and the cached rule index are read.
function M.journal_started(c,state,key)
    if not active(c) or filter and filter~=key or not current or current.source~='packet_in/0x056' or
        current.reason=='host_rejected' or state.owner~=owner or state.bound_config~=c then return end
    local port=tonumber(key:match('^(%d+):%d+$'))
    if port~=current.journal_section then return end
    current.matched=true
    if accepted_endpoints()[key] then return end -- Existing mapped observations supply their own outcome.
    local guide=require('quest_steps').guides[key]
    local row=push({key=token(key),name=clean(guide and guide.name or require('catalog')[key]),
        source='packet_in/0x056:quest_start',checkpoint='journal-accepted',confidence='journal_started',
        advanced=false,reason=guide and 'missing_acceptance_mapping' or 'missing_guide',
        persistence='not_applicable',ui='unknown',matched=true,occurrences=1})
    row.lookup=key..'/journal-accepted';last_by_step[row.lookup]=row
end
function M.matched(c,rule,step,reason)
    if not active(c) or type(rule)~='table' then return end
    local key=token(rule.key);if filter and key~=filter then return end
    local checkpoint=token(step or rule.steps and rule.steps[1])
    local guide=require('quest_steps').guides[key]
    local missing=not guide and 'missing_guide' or nil
    if guide and checkpoint~='-' then
        local found=false;for _,s in ipairs(guide.steps or {})do if s.id==checkpoint then found=true;break end end
        if not found then missing='missing_checkpoint' end
    end
    local source=current and current.source or 'step_detection'
    local why=missing or reasons[reason] and reason or 'observed'
    local lookup=key..'/'..checkpoint
    local prior=last_by_step[lookup]
    if current then current.matched=true end
    if prior and not prior.advanced and prior.source==source and prior.reason==why then
        prior.occurrences=math.min(1000000,(prior.occurrences or 1)+1);return prior
    end
    local row=push({source=source,persistence='not_applicable',ui='unknown',occurrences=1})
    row.rule_id=token(rule.id);row.key=key;row.name=clean(guide and guide.name or require('catalog')[key]);row.checkpoint=checkpoint
    row.confidence=rule.journal_confirmation=='accepted' and 'journal_accepted' or rule.journal_confirmation=='completed' and 'journal_completed' or rule.prior_state_confirmation==true and 'prior_state_confirmed' or 'mapped_rule'
    row.reason=why;row.advanced=false;row.matched=true
    row.lookup=lookup;last_by_step[lookup]=row
    return row
end
function M.applied(c,key,step,changed)
    if not active(c) then return end
    local row=last_by_step[token(key)..'/'..token(step)]
    if not row then return end
    row.advanced=changed==true;row.reason=changed and 'applied' or 'apply_no_change'
    if changed then revision=revision+1;row.revision=revision;row.persistence='save_not_observed';row.ui='render_not_observed';applied_by_step[row.lookup]=row end
end
function M.save_request(c)
    if not active(c) then return nil end
    local ticket={config=c,window=window,rows={}}
    each(function(row)
        if row.advanced and row.persistence~='save_returned_unverified' then
            local progress=type(c.quest_steps)=='table' and type(c.quest_steps.progress)=='table' and c.quest_steps.progress[row.key]
            local evidence=type(progress)=='table' and type(progress.detected)=='table' and progress.detected[row.checkpoint]
            if type(progress)=='table' and type(progress.done)=='table' and progress.done[row.checkpoint]==true and
                type(evidence)=='table' and evidence.rule_id==row.rule_id then
                row.persistence='save_requested';ticket.rows[#ticket.rows+1]=row
            else row.persistence='superseded_before_save' end
        end
    end)
    return ticket
end
function M.save_result(c,ticket,ok)
    if not active(c) or type(ticket)~='table' or ticket.config~=c or ticket.window~=window then return end
    for _,row in ipairs(ticket.rows)do
        if row.persistence=='save_requested' then row.persistence=ok==true and 'save_returned_unverified' or 'save_failed' end
    end
end
-- Called only after the actual checkbox was submitted with this checked value.
-- A d3d_present tick or generic window draw is deliberately not a render receipt.
function M.rendered(c,key,step,checked)
    if not active(c) or checked~=true then return end
    local row=applied_by_step[token(key)..'/'..token(step)]
    if row and row.advanced and row.ui~='checkbox_submitted' then
        row.ui='checkbox_submitted';row.render_revision=row.revision
    end
end
local function category(row)
    if not row.matched then return 2 end
    if row.reason=='missing_guide' or row.reason=='missing_checkpoint' or row.reason=='missing_acceptance_mapping' then return 3 end
    if not row.advanced then return 4 end
    if row.persistence~='save_returned_unverified' then return 5 end
    if not row.render_revision then return 6 end
    return 0
end
function M.snapshot(c)
    if config and c~=config then return {enabled=false,rows={}} end
    local out={enabled=enabled,count=count,capacity=M.capacity,revision=revision,filter=filter,rows={}}
    each(function(row)
        local copy={};for key,value in pairs(row)do if key~='lookup' then copy[key]=value end end
        copy.category=category(row);out.rows[#out.rows+1]=copy
    end)
    return out
end
function M.lines(c,limit)
    M.finish(c)
    local s=M.snapshot(c);local out={}
    out[1]='Quest trace '..(s.enabled and 'ON' or 'OFF')..' | '..#s.rows..'/'..M.capacity..' retained | session only; no payloads or player names.'
    if #s.rows==0 then
        out[#out+1]=s.enabled and '1: No observation in enabled trace window. This does not prove the game event never occurred.' or 'Use /pq questtrace on [port:id] before reproducing; /pq questtrace off stops and retains this session.'
        return out
    end
    out[#out+1]='C2: observed here without a recognized mapping; C3: mapping missing; C4: no automatic advance; C5: advance without save success; C6: save returned, checkbox render not observed.'
    out[#out+1]='Persistence reports settings.save return only; disk flush unknown. UI reports checkpoint checkbox submission, not proof the user saw it. Other UI refresh unknown.'
    limit=math.max(1,math.min(20,math.floor(tonumber(limit) or 5)))
    for n=math.max(1,#s.rows-limit+1),#s.rows do
        local r=s.rows[n]
        local line=string.format('#%d C%d %s %s | %s | step=%s confidence=%s x%d',
            r.sequence,r.category,r.key,r.name,r.source,r.checkpoint,r.confidence,r.occurrences or 1)
        out[#out+1]=line:sub(1,M.line_limit)
        out[#out+1]=string.format('  advanced=%s reason=%s persistence=%s durability=unknown ui=%s render_revision=%s',
            tostring(r.advanced),r.reason,r.persistence,r.ui,tostring(r.render_revision or 'unknown')):sub(1,M.line_limit)
    end
    return out
end
function M.command(c,scope_owner,op,arg)
    if config and (c~=config or scope_owner~=owner) then M.reset()end
    if op=='on' then
        if arg and not arg:match('^%d+:%d+$') then return {'Use /pq questtrace on [port:id], e.g. /pq questtrace on 128:6.'} end
        if arg and #arg>24 then return {'Quest ID is too long.'} end
        clear();acceptance_index=nil;enabled=true;config=c;owner=scope_owner;filter=arg;accepted_endpoints()
        return {'Quest trace ON'..(filter and ' for '..filter or '')..'. Reproduce once, then /pq questtrace status. Memory only; maximum 96 rows.'}
    elseif op=='off' then M.finish(c);enabled=false;current=nil;return {'Quest trace OFF. Session rows retained until clear, re-enable, settings change or unload.'}
    elseif op=='clear' then clear();return {'Quest trace cleared. '..(enabled and 'Still ON.' or 'Still OFF.')}
    elseif op==nil or op=='status' then return M.lines(c,arg)
    else return {'Use /pq questtrace on [port:id] | off | clear | status [1-20].'} end
end
return M
