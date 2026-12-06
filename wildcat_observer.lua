-- Observe conversation + client finish + server response. Never send, modify
-- or block packets. Private server checklist bits are not read.
local Steps=require('quest_steps')
local Detection=require('step_detection')
local Packet=require('packet_event')
local M={rules=require('wildcat_data'),quest_rules=require('quest_conversation_data'),by_id={},pending=nil,owner=nil,trace={}}
local identities={}
M.npcs={}
for _,set in ipairs({M.rules,M.quest_rules}) do for _,r in ipairs(set) do
    M.by_id[r.id]=r;identities[r.npc..':'..r.zone..':'..r.event]=r
    r.steps=r.steps or {r.step}
    r.reason=r.reason or ('Finished the mapped Wildcat conversation with '..r.name..'; server response observed.')
    if r.family~='quest' then
        M.npcs[r.npc..':'..r.zone]=r
        M.by_id[r.id..'-badge']={id=r.id..'-badge',key=r.key,reason='Your badge flashed brightly while speaking to '..r.name..'.'}
    end
end end
local function settings(c,name)
    if type(c[name])~='table' then c[name]={} end
    local p=c[name]
    if type(p.automatic)~='table' or type(p.automatic[1])~='boolean' then p.automatic={true} end
    if type(p.observed)~='table' then p.observed={} end
    return p
end
function M.ensure(c) return settings(c,'wildcat_detection') end
function M.ensure_quests(c) return settings(c,'quest_conversation_detection') end
local function config_for(c,r) return r.family=='quest' and M.ensure_quests(c) or M.ensure(c) end
function M.reset() M.pending=nil;M.owner=nil;M.trace={};M.actor=nil end
local function note(s)
    M.trace[#M.trace+1]=s;while #M.trace>8 do table.remove(M.trace,1) end
end
local function reject(s) M.pending=nil;note(s);return false end
local function u16(s,o) local a,b=s:byte(o+1,o+2);return a+b*256 end
local function u32(s,o) local a,b,c,d=s:byte(o+1,o+4);return a+b*256+c*65536+d*16777216 end
local function bytes(e,id,size)
    if not e or e.id~=id then return nil,'event shape' end
    if e.injected or e.blocked then return nil,'injected/blocked' end
    local s=e.data
    if type(s)~='string' then return nil,'missing bytes' end
    if #s~=size or e.size~=nil and e.size~=size then return nil,'size '..tostring(e.size)..' / bytes '..#s end
    if e.data_modified~=nil and e.data_modified~=s then return nil,'modified bytes' end
    local h=u16(s,0)
    if h%512~=id or math.floor(h/512)*4~=size then return nil,string.format('header %04X',h) end
    return s
end
local function ready(c,now)
    if M.owner~=c then M.reset();M.owner=c end
    if type(now)~='number' or now~=now or now%1~=0 or now<0 or now>4102444800 then M.pending=nil;return false end
    if Detection.ensure(c).mode[1]==0 then M.pending=nil;return false end
    local p=M.pending
    if p and not config_for(c,p.rule).automatic[1] then M.pending=nil end
    if p and (now<p.started or now-p.started>900 or p.finished and now-p.finished>30) then reject('Conversation expired; no step checked') end
    return true
end
local function eligible(c,state,r)
    local progress=Steps.record(c,r.key);local cfg=config_for(c,r)
    if not cfg.automatic[1] then return false,'automatic detection Off' end
    if progress.repeat_run or Steps.status(c,state,r.key).completed then return false,'quest marked complete / repeat checklist' end
    if cfg.observed[r.id] then return false,'already observed; undo preserved' end
    for _,step in ipairs(r.steps) do
        local prior=Detection.ensure(c).observations[r.key]
        prior=type(prior)=='table' and prior[step]
        local corrected=prior and (prior.status=='applied' or prior.status=='dismissed')
        if not progress.done[step] and not cfg.observed[r.key..':'..step] and not corrected then return true end
    end
    return false,'step already checked or corrected; earlier manual checks are OK'
end
local function parameters(s,r,plain)
    if plain then return r.params==nil end
    for i=0,7 do
        local v=u32(s,8+i*4);local range=r.params and r.params[i]
        if range then if v<range[1] or v>range[2] then return false end
        elseif v~=0 then return false end
    end
    return true
end
function M.incoming(c,state,e,now)
    e=Packet.read(e)
    if not ready(c,now) or not e then return false end
    if e.id==0x00A or e.id==0x00B then
        M.actor=nil
        if M.pending then reject('Zone change; unfinished conversation discarded') end
        return false
    end
    if e.id==0x032 or e.id==0x034 then
        local plain=e.id==0x032
        local s,err=bytes(e,e.id,plain and 20 or 52)
        if not s then return reject('Scene rejected: '..err) end
        local o=plain and 8 or 40
        local npc,idx,zone,event=u32(s,4),u16(s,o),u16(s,o+2),u16(s,o+4)
        local actor=M.npcs[npc..':'..zone]
        M.actor=actor and idx==actor.index and {rule=actor,seen_at=now} or nil
        local r=identities[npc..':'..zone..':'..event]
        local label=string.format('%s NPC %d idx %d zone %d event %d',e.source_type or 'table',npc,idx,zone,event)
        if not r then return reject('Unmapped scene: '..label) end
        if idx~=r.index or u16(s,o+6)~=(plain and 0 or 8) or u16(s,o+8)~=zone or u16(s,o+10)~=0 then
            return reject('Scene layout: '..label..' flags '..u16(s,o+6)..' zone2 '..u16(s,o+8)..' flags2 '..u16(s,o+10))
        end
        if not parameters(s,r,plain) then return reject('Scene parameters: '..label) end
        local allowed,why=eligible(c,state,r)
        if not allowed then return reject(r.name..': '..why) end
        local sequence=u16(s,2)
        if not M.pending or M.pending.rule.id~=r.id or M.pending.sequence~=sequence then
            M.pending={rule=r,sequence=sequence,started=now,updates=0}
            note('Scene matched: '..r.name..' | '..label)
        end
        return false -- Opening the dialogue never checks the current step off.
    end
    if e.id~=0x052 or not M.pending then return false end
    local s,err=bytes(e,0x052,8)
    if not s then return reject('Response rejected: '..err) end
    local mode=u32(s,4)
    if mode%256==2 then return reject('Server cancelled conversation') end
    if mode~=1 then note('Server response mode '..mode..'; waiting for finish response');return false end
    local p=M.pending
    if p.updates>0 then p.updates=p.updates-1;note('Menu update acknowledged');return false end
    if not p.finished then note('Response before client finish; not completed');return false end
    M.pending=nil
    local r=p.rule;local allowed,why=eligible(c,state,r)
    if not allowed then note(r.name..': '..why);return false end
    local cfg=config_for(c,r);local seen=cfg.observed;local progress=Steps.record(c,r.key)
    local evidence={rule_id=r.id,seen_at=now}
    -- Only Wildcat's mapped accepted-only scene proves acceptance as well.
    if r.family~='quest' and not seen[r.key..':accept'] then
        if not progress.done.accept and not require('wildcat_start_history').denied(c,r.key,'accept') then Steps.mark_detected(c,r.key,'accept',evidence) end
        seen[r.key..':accept']=true
    end
    local changed=false
    for _,step in ipairs(r.steps) do
        local prior=Detection.ensure(c).observations[r.key]
        prior=type(prior)=='table' and prior[step]
        if not progress.done[step] and not seen[r.key..':'..step] and not (prior and (prior.status=='applied' or prior.status=='dismissed')) then
            if Steps.mark_detected(c,r.key,step,evidence) then
                changed=true;seen[r.key..':'..step]=true
                if prior then prior.status='applied' end
            end
        end
    end
    if changed then
        seen[r.id]={seen_at=now};cfg.last=r.id
        note('Checked: '..r.name..' / '..table.concat(r.steps,', '));return true,r
    end
    return false
end
function M.outgoing(c,e,now)
    e=Packet.read(e)
    if not ready(c,now) or not e or not M.pending or e.id~=0x05B then return false end
    local s,err=bytes(e,0x05B,20)
    if not s then return reject('Finish rejected: '..err) end
    local p=M.pending;local r=p.rule
    if u32(s,4)~=r.npc or u16(s,12)~=r.index or u16(s,16)~=r.zone or u16(s,18)~=r.event then
        return reject(string.format('Finish mismatch: NPC %d idx %d zone %d event %d',u32(s,4),u16(s,12),u16(s,16),u16(s,18)))
    end
    local option=u32(s,8)
    if option==0x40000000 then return reject('Client cancelled conversation') end
    local mode=u16(s,14)
    if mode==1 and not p.finished then
        p.updates=p.updates+1;note('Menu update '..option..'; not a completed step')
        if p.updates>32 then return reject('Too many pending menu responses') end
    elseif mode==0 then
        if r.options and not r.options[option] then return reject(r.name..': final option '..option..' does not advance this step') end
        p.finished=p.finished or now;note('Client finished '..r.name..' option '..option..'; waiting for server')
    else return reject('Unexpected client event mode '..mode) end
    return false
end
function M.summary(c)
    local cfg=M.ensure(c)
    if not cfg.automatic[1] or Detection.ensure(c).mode[1]==0 then return 'Wildcat detection: Off (Settings > Quest step detection)' end
    local pending=M.owner==c and M.pending
    if pending then return pending.rule.name..' | '..(pending.finished and 'waiting for server response' or 'waiting for dialogue finish') end
    local last=M.by_id[cfg.last]
    return 'Wildcat: On | '..(last and ('last detected: '..last.name) or 'no completed conversation observed yet')
end
-- The client-visible badge line is a second, independent Wildcat signal.
-- It can recover from unmapped scene layouts without guessing the next row.
function M.badge(c,state,context,now)
    if not ready(c,now) or type(context)~='table' then return false end
    local r=context.npc and M.npcs[context.npc..':'..tostring(context.zone)]
    if r and context.index~=r.index then r=nil end
    local actor=M.actor
    if actor and (now<actor.seen_at or now-actor.seen_at>120 or actor.rule.zone~=context.zone) then actor=nil end
    if actor and context.npc and context.npc>0 and context.npc~=actor.rule.npc then note('Badge seen; target and scene disagree');return false end
    r=r or (actor and actor.rule)
    if not r then note('Badge seen; no mapped conversation NPC identified');return false end
    local allowed,why=eligible(c,state,r)
    if not allowed then note(r.name..': '..why);return false end
    local cfg=M.ensure(c);local progress=Steps.record(c,r.key)
    local evidence={rule_id=r.id..'-badge',seen_at=now}
    if not cfg.observed[r.key..':accept'] then
        if not progress.done.accept and not require('wildcat_start_history').denied(c,r.key,'accept') then Steps.mark_detected(c,r.key,'accept',evidence) end
        cfg.observed[r.key..':accept']=true
    end
    local changed=Steps.mark_detected(c,r.key,r.step,evidence)
    if changed then
        cfg.observed[r.id]={seen_at=now};cfg.observed[r.key..':'..r.step]=true;cfg.last=r.id
        if M.pending and M.pending.rule.id==r.id then M.pending=nil end
        note('Badge confirmed: '..r.name);return true,r
    end
    return false
end
function M.diagnostics(c)
    local out={M.summary(c)}
    if #M.quest_rules>0 then out[#out+1]='Other quest conversations: '..(M.ensure_quests(c).automatic[1] and 'On' or 'Off')end
    local initial=#out
    for _,line in ipairs(M.owner==c and M.trace or {}) do out[#out+1]=line end
    if #out==initial then out[#out+1]='No conversation trace this session. Finish a new quest conversation, then run /pq wildcat again.' end
    return out
end
return M
