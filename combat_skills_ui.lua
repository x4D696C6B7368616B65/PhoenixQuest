local K=require('combat_skills');local S=require('mastery');local T=require('theme');local H=require('ui_help')
local M={}
local function width(v)return type(v)=='number'and v or v and(v.x or v[1])or 0 end
local function text(i,color,s)i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor()end
local groups={{name='Weapons',first=1,last=27},{name='Defensive',first=28,last=31},{name='Magic',first=32,last=43},{name='Automaton',first=22,last=24}}
local function rows(c,b,snapshot)
    local out={};local history=S.ensure(c).combat
    for _,g in ipairs(groups)do
        local list={name=g.name,items={}}
        for id=g.first,g.last do
            local name=K.data.skills[id]
            local pet=id>=22 and id<=24
            if name and(pet==(g.name=='Automaton'))then
                local obs=snapshot and snapshot.values[id]
                local confirmed=history[tostring(id)];if not S.integer(confirmed,0,276)then confirmed=nil end
                local current=pet and '?'or not obs and '?'or tostring(obs.value)..(obs.capped and '*'or '')
                list.items[#list.items+1]={id=id,name=name,current=current,cap='?',capped=obs and obs.capped,
                    detail=(pet and 'Automaton skills are not carried by the normal skill-menu packet.'or 'Current: server-reported working skill, with job limits and possible gear/merit bonuses. * = server blue/capped flag; it does not establish job availability or trained skill.')
                    ..'\nNumeric cap and job availability are unverified for this server configuration. Every received skill value is shown, including zero and bonus-only values.'
                    ..'\nHighest confirmed base: '..(confirmed and tostring(confirmed)or 'unknown')..'. Confirmed base history is retained across jobs; current values do not award XP.'}
            end
        end
        if #list.items>0 then out[#out+1]=list end
    end
    return out
end
local function cell(i,x,y,w,color,s)
    i.SetCursorPosX(x);i.SetCursorPosY(y);i.PushTextWrapPos(x+w);text(i,color,s);i.PopTextWrapPos()
    return i.GetCursorPosY()
end
local function row(i,layout,name,current,cap,color)
    i.BeginGroup()
    local x,y=i.GetCursorPosX(),i.GetCursorPosY();local bottom
    if layout.wide then
        bottom=cell(i,x,y,layout.name,T.colors.text,name)
        bottom=math.max(bottom,cell(i,x+layout.name+layout.gap,y,layout.current,color,current))
        bottom=math.max(bottom,cell(i,x+layout.name+layout.current+2*layout.gap,y,layout.cap,T.colors.muted,cap))
    else
        bottom=cell(i,x,y,layout.width,T.colors.text,name)
        local half=(layout.width-layout.gap)/2
        local next_y=bottom
        bottom=math.max(cell(i,x,next_y,half,color,current),cell(i,x+half+layout.gap,next_y,half,T.colors.muted,cap))
    end
    i.SetCursorPosX(x);i.SetCursorPosY(bottom);i.Dummy({0,0});i.EndGroup()
end
function M.draw(i,ctx)
    local c=ctx.config;local b,snapshot=K.active(c);local owner=c.mog_rank and c.mog_rank.owner
    if M.config~=c or M.owner~=owner then M.config=c;M.owner=owner;M.cache=nil end
    local setup=b and(K.data.jobs[b.main_job]..' '..b.main_level..(b.sub_job>0 and(' / '..K.data.jobs[b.sub_job]..' '..b.sub_level)or ''))or 'Job setup unavailable'
    text(i,T.colors.accent,setup)
    local available=math.max(1,width(i.GetContentRegionAvail()))
    local font=type(i.GetFontSize)=='function'and i.GetFontSize()or 16
    if not snapshot then text(i,T.colors.muted,b and 'Open the game Skills menu to load current values.'or 'Waiting for a ready character and job setup.')end
    local cache=M.cache
    if not cache or cache.revision~=K.revision or cache.history~=S.ensure(c).combat then
        cache={revision=K.revision,history=S.ensure(c).combat,rows=rows(c,b,snapshot)};M.cache=cache
    end
    local w=available;local gap=font*.6
    local current=math.max(width(i.CalcTextSize('Current')),width(i.CalcTextSize('32767*')))
    local cap=math.max(width(i.CalcTextSize('Cap')),width(i.CalcTextSize('276')))
    local layout={width=w,gap=gap,wide=w>=current+cap+gap*2+font*8,current=current,cap=cap}
    layout.name=w-current-cap-gap*2
    row(i,layout,'Skill','Current','Cap',T.colors.muted)
    for _,g in ipairs(cache.rows)do
        i.Separator();text(i,T.colors.accent,g.name)
        for _,r in ipairs(g.items)do
            row(i,layout,r.name,r.current,r.cap,r.capped and T.colors.accent or T.colors.text)
            H.tip(i,r.detail)
        end
    end
    if snapshot then text(i,T.colors.muted,'* Server blue/capped flag')end
    if i.CollapsingHeader((available<font*15 and 'History' or 'Confirmed base history')..'##combat_history')then
        local any=false;local history=S.ensure(c).combat
        for id=1,43 do local n=history[tostring(id)]
            if K.data.skills[id]and S.integer(n,0,276)then any=true;text(i,T.colors.text,K.data.skills[id]..': '..n)end
        end
        if not any then text(i,T.colors.muted,'No base skill level-up confirmations recorded yet.')end
        text(i,T.colors.muted,string.format('%d combat skill XP. Base history records server level-up confirmations, never menu values.',S.ensure(c).xp.combat or 0))
    end
end
return M
