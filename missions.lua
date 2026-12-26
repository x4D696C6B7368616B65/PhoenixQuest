-- Passive mission journal snapshots; never infer city completion from rank/order.
local Data=require('mission_data')
local Steps=require('mission_steps')
local M={data=Data}
local nations={[0]='sandoria',[1]='bastok',[2]='windurst'}
local cop_alias={[335]=325,[341]=325,[543]=530,[552]=530,[560]=530,[568]=530}
local function integer(v,hi) return type(v)=='number' and v==v and v%1==0 and v>=0 and v<=hi end
local function u32(d,o)
    local a,b,c,e=d:byte(o+1,o+4);return a+b*256+c*65536+e*16777216
end
local function bit(data,id)
    if not data then return nil end
    return math.floor(data:byte(math.floor(id/8)+1)/2^(id%8))%2==1
end
function M.new() return {current={},completed={},postponed={},seen={},rejected=0,saved={}} end
function M.ingest(s,e)
    if e.injected or e.blocked then return false end
    if e.id~=0x056 then return false end
    local d=e.data
    if type(d)~='string' or #d<40 or (e.size and (not integer(e.size,#d) or e.size<40)) then
        s.rejected=s.rejected+1;return false
    end
    local a,b=d:byte(37,38);local section=a+b*256
    if section==0xFFFF then
        local nation,city,roz,cop=u32(d,4),u32(d,8),u32(d,12),u32(d,16)
        if nation>2 or city>65535 or roz>65535 or cop>65535 then s.rejected=s.rejected+1;return false end
        -- A nation switch must not leave an old nation's current mission behind.
        for _,key in pairs(nations) do s.current[key]=nil end
        s.nation=nation;s.current[nations[nation]]=city
        s.current.zilart=roz;s.current.cop=cop;s.cop_branches=u32(d,20)
        local postponed=d:byte(27)
        s.postponed.zilart=postponed%2==1;s.postponed.cop=math.floor(postponed/8)%2==1
        local canonical=(cop==0 or cop==101) and 110 or cop_alias[cop] or cop
        s.completion_progress=Data.by_key['cop:'..canonical] and canonical or nil
        s.saved.cop=nil
    elseif section==0xD0 then
        for index,key in ipairs({'sandoria','bastok','windurst','zilart'}) do
            s.completed[key]=d:sub(5+(index-1)*8,12+(index-1)*8)
            s.saved[key]=nil
        end
    elseif section==0x80 then
        local id=u32(d,24) -- first 16 payload bytes belong to quests; then Assault, then ToAU
        if id>65535 then s.rejected=s.rejected+1;return false end
        s.current.toau=id
    elseif section==0xD8 then
        s.completed.toau=d:sub(5,12) -- next eight bytes belong to Wings of the Goddess
        s.saved.toau=nil
    else return false end
    s.seen[section]=(s.seen[section] or 0)+1;return true
end
function M.ensure(c)
    c.missions=type(c.missions)=='table' and c.missions or {}
    local p=c.missions
    if p.campaign~='nation' and not Data.campaign_by_key[p.campaign] then p.campaign='nation' end
    if not ({all=true,current=true,completed=true,pinned=true})[p.filter] then p.filter='all' end
    if not Data.by_key[p.selected] then p.selected=nil end
    c.mission_pins=type(c.mission_pins)=='table' and c.mission_pins or {}
    return p
end
local function live(state) return state and state.missions or M.new() end
function M.campaign(c,state)
    local p=M.ensure(c)
    return p.campaign=='nation' and (nations[live(state).nation] or 'sandoria') or p.campaign
end
function M.current(state,group)
    local s=live(state);local raw=s.current[group];local id=raw
    if Data.campaign_by_key[group] and Data.campaign_by_key[group].nation~=nil and raw and raw>=6 and raw<=9 then id=5 end
    if group=='cop' then id=(raw==0 or raw==101) and 110 or cop_alias[raw] or raw end
    return id and Data.by_key[group..':'..id] or nil,raw
end
function M.status(state,key)
    local r=Data.by_key[key]
    if not r then return {label='UNKNOWN',unknown=true} end
    local s=live(state);local current,raw=M.current(state,r.group)
    local done
    if r.group=='cop' then
        -- CoP uses progress, not completion bits. Compare canonical chapters;
        -- branch IDs must not complete their containing mission prematurely.
        if current then done=current.id>r.id
        elseif s.completion_progress then done=s.completion_progress>r.id
        elseif raw and raw<110 and not s.postponed.cop then done=false end
    else done=bit(s.completed[r.group],r.id) end
    local active=current and current.key==key or false
    if done and Data.campaign_by_key[r.group].nation==nil then active=false end
    local initial=active and not done and ((r.id==0 and (r.group=='zilart' or r.group=='toau')) or (r.group=='cop' and raw<110))
    local postponed=active and s.postponed[r.group]==true
    if initial or postponed then active=false end
    local skipped=false
    if r.optional and done==false and not active then
        -- Bypassed is a display classification, never a completion bit.
        skipped=current~=nil and current.id>r.id
        if not skipped then
            for _,later in ipairs(Data.by_group[r.group]) do
                if later.id>r.id and bit(s.completed[r.group],later.id)==true then skipped=true;break end
            end
        end
    end
    local label=active and (done and 'CURRENT / completed before' or 'CURRENT')
        or done and 'COMPLETED'
        or postponed and 'START POSTPONED'
        or initial and 'START NOT CONFIRMED'
        or skipped and 'SKIPPED / OPTIONAL'
        or r.optional and done==false and 'OPTIONAL / not completed'
        or done==false and 'NOT COMPLETED' or 'UNKNOWN'
    return {label=label,current=active,completed=done,initial=initial,postponed=postponed,
        unknown=done==nil and not active and not initial,raw=raw,by_progress=r.group=='cop' and done==true,saved=s.saved and s.saved[r.group]==true,
        optional=r.optional,skipped=skipped}
end
function M.rows(c,state,group,filter,query)
    M.ensure(c);local out={};query=(query or ''):lower()
    for _,r in ipairs(Data.by_group[group] or {}) do
        local s=M.status(state,r.key)
        local match=filter=='all' or filter=='current' and (s.current or s.initial or (s.postponed and r==M.current(state,group)))
            or filter=='completed' and s.completed or filter=='pinned' and c.mission_pins[r.key]==true
        if match and (r.number..' '..r.name):lower():find(query,1,true) then out[#out+1]={mission=r,status=s} end
    end
    return out
end
function M.branches(state,key)
    local s=live(state);local r=Data.by_key[key];local current=M.current(state,'cop')
    if not r or not current or current.key~=key or not s.cop_branches then return {} end
    local paths=r.id==325 and {{"San d'Oria",0},{'Windurst',1}}
        or r.id==530 and {{'Louverance',2},{'Tenzen',3},{'Ulmia',4}} or {}
    local out={}
    for _,p in ipairs(paths) do
        local value=math.floor(s.cop_branches/16^p[2])%16
        out[#out+1]={name=p[1],done=value==14,label=value==14 and 'Path complete' or value==0 and 'Not started' or 'In progress'}
    end
    return out
end
function M.hint(r)
    local guide=Steps.guides[r.key]
    local first=type(guide)=='table' and type(guide.steps)=='table' and guide.steps[1]
    return type(first)=='table' and first.text or 'Open mission details.'
end
function M.set_pinned(c,state,key,value)
    return require('mission_chain').set_pinned(c,state,key,value)
end
function M.tracker_rows(c,state)
    M.ensure(c);local out={}
    for key,pinned in pairs(c.mission_pins) do
        local r=Data.by_key[key]
        if pinned==true and r then
            local s=M.status(state,key)
            local assist=require('mission_assist');local helping=assist.helping(c,key)
            local waiting=not helping and require('mission_chain').waiting_city(c,state,key)
            if waiting then
                local v=Steps.view(c,key);local names={}
                for _,choice in ipairs(waiting)do names[#names+1]=choice.number..' '..choice.name end
                local objective='Accept the next city mission when ready'
                local detail='Choose at your mission guard or designated story NPC: '..table.concat(names,' / ')..'. Rank and rank points may be required; no next mission is assumed active.'
                local location=Data.campaign_by_key[r.group].name
                -- Coming of Age explicitly gates Lightbringer behind a real
                -- post-log timed city scene. Keep that step visible instead
                -- of telling the player to seek a still-blocked new mission.
                if key=='sandoria:20' and v and not v.checked.followup then
                    for _,step in ipairs(v.steps)do if step.id=='followup' then
                        objective=step.title;detail=step.text..' Check the step in mission details after the scene.'
                        location=require('step_locations').format(step);break
                    end end
                elseif #waiting==1 then
                    local guide=Steps.guides[waiting[1].key];local start=guide and guide.steps[1]
                    if start then
                        objective='Next: '..names[1]..' — '..start.title
                        location=require('step_locations').format(start) or location
                        detail=(start.text or detail)..' The journal will switch the pin only once this assignment is actually current.'
                    end
                end
                out[#out+1]={id='mission:'..key,key=key,kind='mission',title=r.number..' '..r.name,
                    detail=detail,objective=objective,location=location,progress='COMPLETED | Awaiting next accepted mission',waiting_city=true}
            elseif helping or not s.completed or s.current then
                local model=helping and assist or Steps
                local v=model.view(c,key);local objective,location,progress,step
                if v then objective,location,progress,step=model.objective(c,key) end
                -- Keep the final checkpoint reachable for undo after every
                -- local check is ticked; only server completion removes a row.
                local anchor=v and not v.needs_route and (step or v.steps[#v.steps])
                out[#out+1]={id='mission:'..key,key=key,kind='mission',skipped=s.skipped,title=(helping and '<* HELPING *> ' or '')..r.number..' '..r.name,
                    helping=helping,shared=assist.visible(c,state,key),badge=helping and '* MISSION GUIDE *' or nil,step_id=anchor and anchor.id or nil,
                    detail=step and step.text,hint=step and step.hint,objective=objective or M.hint(r),location=location or Data.campaign_by_key[r.group].name,
                    progress=(helping and 'HELPING' or s.label)..(progress and ' | '..progress or '')}
            end
        end
    end
    return out
end
return M
