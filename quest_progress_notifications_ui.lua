local N=require('quest_progress_notifications');local Theme=require('theme')
local M={}
local function pair(a,b)
    if type(a)=='number' then return a,b end
    local ok,x,y=pcall(function()return a.x or a[1],a.y or a[2]end)
    if ok then return x,y end
end
local function call(i,name,...)
    if type(i[name])~='function' then return end
    local ok,a,b=pcall(i[name],...);if ok then return a,b end
end
local function viewport(i)
    local io=call(i,'GetIO')
    if io then local ok,size=pcall(function()return io.DisplaySize end);if ok then return pair(size)end end
end
local function layout(i,p,model)
    local line=call(i,'GetTextLineHeight');line=type(line)=='number' and line>0 and line or 16
    local function measure(s)
        local x=pair(call(i,'CalcTextSize',s));return type(x)=='number' and x>=0 and x or #s*line*.6
    end
    local vw,vh=viewport(i);local pad,gap,frame=12,6,5
    local close=math.max(line+10,measure('x')+18)
    local wanted=math.max(measure(model.label)+close+gap,measure(model.title))+pad*2
    local width=math.min(p.width[1],math.max(180,wanted))
    if type(vw)=='number' and vw>0 then width=math.max(1,math.min(width,vw-16))end
    local function content(reserve)
        local inner=math.max(1,width-pad*2-reserve)
        local function wrap(text,w)return require('tracker_layout').lines(text,math.max(1,w or inner),measure)end
        local header=wrap(model.label,inner-close-gap)
        local out={width=width,inner=inner,close=close,header=table.concat(header,'\n'),texts={},buttons={}}
        local y=10+math.max(#header*line,close)+gap
        for _,part in ipairs({{text=model.title},{text=model.detail,muted=true},{text=model.location,muted=true}})do
            if type(part.text)=='string' and part.text~=''then
                local lines=wrap(part.text);out.texts[#out.texts+1]={text=table.concat(lines,'\n'),y=y,muted=part.muted}
                y=y+#lines*line+gap
            end
        end
        -- Separate vertically wrapped actions stay usable even at narrow widths.
        for _,action in ipairs({{text=model.open,kind='open'},{text=model.pin,kind='pin'}})do
            if action.text then
                local lines=wrap(action.text,inner-18);local h=#lines*line+frame*2
                out.buttons[#out.buttons+1]={text=table.concat(lines,'\n')..(action.text=='Add to journal' and '##quest_progress' or '##quest_progress_'..action.kind),
                    y=y,w=math.min(inner,measure(action.text)+18),h=h,kind=action.kind}
                y=y+h+gap
            end
        end
        out.height=y-gap+10;return out
    end
    local out=content(0)
    if type(vh)=='number' and vh>0 and out.height>vh-16 then out=content(16);out.height=math.max(1,vh-16)end
    out.x=math.max(0,p.x[1]);out.y=math.max(0,p.y[1])
    if type(vw)=='number' and vw>0 then out.x=math.max(0,math.min(out.x,vw-width))end
    if type(vh)=='number' and vh>0 then out.y=math.max(0,math.min(out.y,vh-out.height))end
    return out
end
function M.settings(i,ctx)
    local p=N.ensure(ctx.config)
    if i.Checkbox('Quest / mission progress popup',p.enabled)then
        require('progression_handoff_host').control_saved(ctx.config)
        if not p.enabled[1] and N.live then N.live.queue={};N.hide(ctx.config)end
        ctx.save()
    end
    require('ui_help').tip(i,'Shows quest starts, checked steps, fresh mission changes, reviewed ready-to-continue quests, and owned recorded wait clocks. Time elapsed means check the NPC, not quest availability. First sync is silent. Checklist updates are not server completion. Open and Pin act only when clicked.')
    if i.Checkbox('Progress popup sound (one shot)',p.sound)then ctx.save()end
    require('ui_help').tip(i,'Plays once when a popup is first shown.')
    if i.SliderInt then
        for _,v in ipairs({{'Duration (seconds)','seconds',3,30},{'Popup width','width',220,480},{'Popup X','x',0,3840},{'Popup Y','y',0,2160}})do
            i.TextUnformatted(v[2]=='seconds' and 'Duration' or v[2]=='width' and 'Width' or v[2]:upper())
            if i.SetNextItemWidth then i.SetNextItemWidth(-1)end
            if i.SliderInt('##quest_progress_'..v[2],p[v[2]],v[3],v[4])then ctx.save()end
            require('ui_help').tip(i,v[2]=='seconds' and 'Seconds before dismissal. Closing dismisses the popup; hidden queued notices expire.' or v[2]=='width' and 'Maximum width in pixels; short notices fit their content. Drag the popup to move it.' or 'Popup position in pixels. You can also drag it.')
        end
    end
end
function M.draw(i,ctx,blocked)
    local row,first=N.current(ctx.config,ctx.state,blocked);if not row then return false end
    local model=N.presentation(ctx.config,ctx.state,row,ctx.catalog,ctx.counts);if not model then return false end
    local p=N.ensure(ctx.config)
    local scope=Theme.push(i,ctx.config)
    local fit=layout(i,p,model)
    -- Stable geometry independent of inherited theme spacing; colors remain themed.
    i.PushStyleVar(2,{12,10});i.PushStyleVar(14,{8,6});i.PushStyleVar(11,{9,5})
    i.SetNextWindowSize({fit.width,fit.height})
    if i.SetNextWindowPos and (M.position_config~=ctx.config or M.x~=p.x[1] or M.y~=p.y[1] or fit.x~=p.x[1] or fit.y~=p.y[1])then
        i.SetNextWindowPos({fit.x,fit.y},1)
    end
    M.position_config=ctx.config;M.x=p.x[1];M.y=p.y[1]
    local visible={true}
    -- NoTitleBar | NoResize | AlwaysAutoResize | NoSavedSettings |
    -- NoFocusOnAppearing | NoBringToFrontOnFocus. Ordinary non-modal window.
    local drawn=i.Begin('Progress###pq_quest_progress',visible,1+2+64+256+4096+8192)
    if drawn then
        if not row.shown then
            row.shown=true
            if p.sound[1] then require('quest_progress_sound').play()end
        end
        i.SetCursorPos({12+fit.inner-fit.close,10})
        if i.Button('x##quest_progress',{fit.close,fit.close})then visible[1]=false end
        i.SetCursorPos({12,10})
        i.TextColored(Theme.colors.muted or Theme.colors.accent,fit.header)
        for _,part in ipairs(fit.texts)do
            i.SetCursorPos({12,part.y})
            if part.muted then i.TextColored(Theme.colors.muted or Theme.colors.accent,part.text)
            else i.TextUnformatted(part.text)end
        end
        for _,action in ipairs(fit.buttons)do
            i.SetCursorPos({12,action.y})
            if i.Button(action.text,{action.w,action.h}) and visible[1]then
                if action.kind=='open'then N.open(ctx,row)
                elseif N.pin(ctx.config,ctx.state,row)then ctx.save()end
            end
        end
        if i.GetWindowPos then
            local x,y=i.GetWindowPos()
            if type(x)=='table' then y=x.y or x[2];x=x.x or x[1]end
            if type(x)=='number' and type(y)=='number' and (x~=p.x[1] or y~=p.y[1])then
                p.x[1]=math.max(0,x);p.y[1]=math.max(0,y);M.x=p.x[1];M.y=p.y[1];M.moved=true
            end
            if M.moved and (not i.IsMouseDown or not i.IsMouseDown(0))then M.moved=nil;ctx.save()
            end
        end
    end
    i.End();i.PopStyleVar(3);Theme.pop(i,scope)
    if not visible[1]then N.hide(ctx.config)end
    return drawn
end
return M
