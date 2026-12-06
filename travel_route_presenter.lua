-- Display-only route shorthand. The planner owns all routes, access and timing.
local P=require('travel_planner')
local T=require('travel')
local Theme=require('theme')
local Help=require('ui_help')
local M={}
M.labels={walk='Walk',chocobo='Chocobo',rent='Rent chocobo',dismount='Dismount',ferry='Ferry',airship='Airship',mog='Mog exit',wildcat='Wildcat warp',warp='Home Point warp',teleport='Teleport',outpost='Outpost warp',ring='Olduum Ring',ef='EF dispatch',['return']='Return warp'}
local function name(id)return (P.data.nodes[id] or {}).name or T.routes.zone_names[id] or ('Zone '..tostring(id))end
local function valid(n)return type(n)=='number' and n==n and n>=0 and n<math.huge end
function M.estimate(r)
    if not valid(r.low) or not valid(r.high) or r.high<r.low then return 'Time unknown' end
    return '~'..P.minutes(r.low,r.high):gsub('%-','–')
end
function M.tokens(r)
    local out={};local steps=r.steps or {}
    if steps[1] then out[1]={text=name(steps[1].edge.a),mode='origin'} end
    for index,s in ipairs(steps)do
        local e=s.edge;local label=M.labels[s.mode] or tostring(s.mode or 'Travel')
        out[#out+1]={text=label..(e.a~=e.b and ': '..name(e.b) or ''),mode=s.mode,step=index}
    end
    return out
end
function M.summary(r)
    local out={};for _,token in ipairs(M.tokens(r))do out[#out+1]=token.text end
    return (#out>0 and table.concat(out,' → ')..' | ' or '')..M.estimate(r)
end
-- Interaction identity never includes eligibility, group, rank or live wording.
function M.identity(r)
    local out={'path'}
    for _,s in ipairs(r.steps or {})do
        local e=s.edge
        out[#out+1]=table.concat({tostring(e.id),tostring(s.mode),tostring(e.a),tostring(e.b)},':')
    end
    return table.concat(out,'|')
end
function M.requirement_text(r)
    local prefix=r.status=='met' and 'Verified' or r.status=='missing' and 'Missing' or 'Needs confirmation'
    return prefix..': '..r.label
end
function M.warnings(r)
    local out={}
    for _,requirement in ipairs(r.requirements or {})do
        if requirement.status~='met' then out[#out+1]=M.requirement_text(requirement)end
    end
    return out
end
local function component(v,key,index,fallback)
    if type(v)=='number'then return v end
    local ok,n=pcall(function()return v[key] or v[index]end)
    return ok and type(n)=='number' and n or fallback
end
local function font(i)return type(i.GetFontSize)=='function' and i.GetFontSize() or 16 end
local function measure(i,s)
    return type(i.CalcTextSize)=='function' and component(i.CalcTextSize(s),'x',1,#s*font(i)*.6) or #s*font(i)*.6
end
local function remove_last(s)
    local n=#s
    while n>1 and s:byte(n)>=128 and s:byte(n)<192 do n=n-1 end
    return s:sub(1,n-1)
end
local function fit(i,s,width)
    if measure(i,s)<=width then return s end
    local endmark='...'
    if measure(i,endmark)>width then return '' end
    while s~='' and measure(i,s..endmark)>width do s=remove_last(s)end
    return s..endmark
end
function M.color(mode)
    local c=Theme.colors
    if mode=='walk' or mode=='origin'then return c.muted end
    if mode=='chocobo' or mode=='rent'then return c.green end
    if mode=='teleport' or mode=='warp' or mode=='ring' or mode=='wildcat'then return c.optional end
    if mode=='outpost' or mode=='ef' or mode=='return'then return c.amber end
    return c.accent
end
-- Whole words move to the next line. Oversized words are ellipsized, never
-- split into one-character columns; the full chain remains in hover/details.
function M.layout(i,parts,width)
    width=math.max(1,width)
    local rows,x={{}},0;local truncated=false
    local space=measure(i,' ')
    for _,part in ipairs(parts)do
        for word in part.text:gmatch('%S+')do
            local shown=fit(i,word,width);truncated=truncated or shown~=word
            local w=measure(i,shown)
            if x>0 and x+space+w>width then rows[#rows+1]={};x=0 end
            if x>0 then x=x+space end
            if shown~='' then rows[#rows][#rows[#rows]+1]={text=shown,x=x,width=w,color=part.color};x=x+w end
        end
    end
    return {rows=rows,line=font(i)+2,truncated=truncated,width=width}
end
local function position(i)
    local a,b=i.GetCursorPos()
    return component(a,'x',1,0),type(a)=='number' and b or component(a,'y',2,0)
end
local function paint(i,plan,x,y)
    local wrap=type(i.PushTextWrapPos)=='function'
    if wrap then i.PushTextWrapPos(-1)end
    for row,parts in ipairs(plan.rows)do
        for _,part in ipairs(parts)do
            i.SetCursorPos({x+part.x,y+(row-1)*plan.line})
            i.PushStyleColor(0,part.color);i.TextUnformatted(part.text);i.PopStyleColor()
        end
    end
    if wrap then i.PopTextWrapPos()end
end
function M.text(i,s,color)
    local width=component(i.GetContentRegionAvail(),'x',1,400)
    local plan=M.layout(i,{{text=s,color=color}},width)
    i.BeginGroup()
    local x,y=position(i);paint(i,plan,x,y)
    -- A real item advances layout after the positioned text, including clipping.
    i.SetCursorPos({x,y+#plan.rows*plan.line});i.Dummy({0,0})
    i.EndGroup()
    if plan.truncated then Help.tip(i,s)end
end
-- At most two compact warning lines per status. Full exact requirements and
-- provenance live in the bounded details panel, not an always-open text wall.
local function notice(i,prefix,rows,color)
    if #rows==0 then return end
    local labels={};for _,r in ipairs(rows)do labels[#labels+1]=r.label end
    local full=prefix..' ('..#rows..'): '..table.concat(labels,'; ')
    local width=math.max(1,component(i.GetContentRegionAvail(),'x',1,400))
    local plan=M.layout(i,{{text=full,color=color}},width)
    if #plan.rows>2 then
        plan.rows={plan.rows[1],plan.rows[2]};plan.truncated=true
        local row=plan.rows[2];local tail='...'
        while #row>0 and row[#row].x+row[#row].width+measure(i,' '..tail)>width do table.remove(row)end
        local x=#row>0 and row[#row].x+row[#row].width+measure(i,' ') or 0
        if measure(i,tail)<=width then row[#row+1]={text=tail,x=x,width=measure(i,tail),color=color}end
    end
    i.BeginGroup();local x,y=position(i);paint(i,plan,x,y)
    i.SetCursorPos({x,y+#plan.rows*plan.line});i.Dummy({0,0});i.EndGroup()
    local hover={prefix..':'}
    for n=1,math.min(3,#rows)do hover[#hover+1]=rows[n].label end
    if #rows>3 then hover[#hover+1]='+'..(#rows-3)..' more requirements' end
    hover[#hover+1]='Tap the route for every requirement and its source.'
    Help.tip(i,table.concat(hover,'\n'))
end
function M.details(i,r)
    local c=Theme.colors
    -- Explicit numeric child/window flags are required by the Ashita binding.
    local open=i.BeginChild('Route details###travel_details_'..M.identity(r),{0,math.min(420,(font(i)+2)*17)},1,0)
    if open then
        for n,s in ipairs(r.steps or {})do
            M.text(i,n..'. '..(M.labels[s.mode] or s.mode)..' | '..M.estimate(s),M.color(s.mode))
            M.text(i,name(s.edge.a)..(s.edge.b~=s.edge.a and (' → '..name(s.edge.b)) or ''),c.text)
            M.text(i,s.edge.detail or 'No further directions supplied.',c.muted)
        end
        if #(r.requirements or {})>0 then
            i.Separator();M.text(i,'REQUIREMENTS / SOURCES',c.accent)
            for _,requirement in ipairs(r.requirements)do
                M.text(i,M.requirement_text(requirement),requirement.status=='met' and c.green or c.amber)
                local source=(requirement.leg and 'Step '..requirement.leg..' | ' or '')..'Source: '..(requirement.provenance or 'Not observed')
                if requirement.note then source=source..' | '..requirement.note..' (not proof)' end
                M.text(i,source,c.muted)
            end
        end
        if r.boundary then i.Separator();M.text(i,r.boundary,c.muted)end
    end
    i.EndChild()
end
function M.draw(i,r,index,conditional,selected)
    local c=Theme.colors;local width=math.max(1,component(i.GetContentRegionAvail(),'x',1,400))
    local padding=type(i.GetStyle)=='function' and i.GetStyle().FramePadding
    local px=math.min(width*.12,math.max(6,component(padding,'x',1,8)))
    local py=math.max(4,component(padding,'y',2,5))
    local inner=math.max(1,width-2*px)
    local ready=r.eligibility=='ready'
    local state=r.eligibility=='missing' and 'Missing requirements' or not ready and 'Needs confirmation' or index==1 and 'Fastest found' or 'Alternative '..index
    local heading=(selected and '[-] ' or '[+] ')..state
    local title=M.layout(i,{{text=heading,color=ready and c.green or c.amber}},inner)
    local parts={}
    for n,token in ipairs(M.tokens(r))do
        if n>1 then parts[#parts+1]={text='→',color=c.muted}end
        parts[#parts+1]={text=token.text,color=M.color(token.mode)}
    end
    local estimate=M.estimate(r)
    if estimate=='Time unknown' and measure(i,'unknown')>inner then estimate='Time ?' end
    -- Keep both numeric bounds readable even in a very narrow/large-font card.
    for word in estimate:gmatch('%S+')do
        if measure(i,word)>inner then estimate=estimate:gsub('–',' – ');break end
    end
    parts[#parts+1]={text='| '..estimate,color=c.text}
    local chain=M.layout(i,parts,inner)
    local height=2*py+(#title.rows+#chain.rows)*chain.line+2
    local x,y=position(i)
    i.PushStyleVar(11,{0,0})
    local hit=i.Button('###travel_route_'..M.identity(r),{width,height})
    i.PopStyleVar()
    local nextx,nexty=position(i)
    Help.tip(i,(selected and 'Tap to close directions.\n' or 'Tap to expand directions and requirements.\n')..M.summary(r))
    paint(i,title,x+px,y+py)
    paint(i,chain,x+px,y+py+#title.rows*title.line+2)
    i.SetCursorPos({nextx,nexty});i.Dummy({0,0})
    notice(i,'Missing',r.missing or {},c.amber)
    notice(i,'Needs confirmation',r.unconfirmed or {},c.amber)
    return hit
end
return M
