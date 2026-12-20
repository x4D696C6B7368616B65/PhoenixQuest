-- One continuous scroll surface. Only visible rows submit draw commands.
local Atlas=require('job_tree_trait_atlas')
local Menu=require('task_menu_ui')
local Help=require('ui_help')
local Tree=require('job_tree')
local Icon=require('job_tree_icons')
local M={}
local bg={.030,.048,.080}
local card={.068,.103,.161}
local select_fill={.09,.17,.23}
local frame={.25,.34,.46}
local white={.91,.95,.99}
local soft={.68,.77,.86}
local dim={.51,.62,.72}
local mint={.41,.88,.67}
local lilac={.72,.65,1}
local gold={.96,.76,.43}
local tone={active=mint,inactive=soft,unknown=dim}
local status={active='Active',inactive='Inactive',unknown='Set not confirmed'}
local leaf={set=mint,missing=dim,level=gold,unknown=dim}
local function color(c,a)
    return math.floor(c[1]*255)+math.floor(c[2]*255)*256+math.floor(c[3]*255)*65536+math.floor((a or 1)*255)*16777216
end
local function xy(a,b)
    if type(a)=='number' then return a,b end
    if a then return a.x or a[1], a.y or a[2] end
end
local function width(i,s)
    local n=i.CalcTextSize and xy(i.CalcTextSize(s))
    return type(n)=='number' and n or #s*Menu.font(i)*.55
end
local function literal(i,s,c)
    i.PushStyleColor(0,{c[1],c[2],c[3],1});Help.literal(i,s,true);i.PopStyleColor()
end
local function line(d,x1,y1,x2,y2,c,a,t)
    d:AddLine({x1,y1},{x2,y2},color(c,a),t or 1)
end
local function rect(d,x,y,w,h,c,a,round)
    d:AddRectFilled({x,y},{x+w,y+h},color(c,a),round or 0)
end
local function label(d,x,y,s,c)
    d:AddText({x,y},color(c),s)
end
local function pip(d,x,y,c,lit)
    if d.AddCircleFilled then d:AddCircleFilled({x,y},lit and 3.6 or 2.5,color(c),8)
    else rect(d,x-2,y-2,4,4,c)end
end
local function wrap(i,s,w)
    local txt=Menu.wrap(i,s,w)
    local lines={}
    for l in txt:gmatch('[^\n]+')do lines[#lines+1]=l end
    return lines
end
local function spell_width(i,model)
    local key=Menu.font(i)
    if M.last_font==key then return M.widest end
    local largest=0
    for _,link in pairs(model.by_spell)do
        for _,spell in ipairs(link.route.spells)do largest=math.max(largest,width(i,spell.name))end
    end
    M.last_font=key;M.widest=largest
    return largest
end
local function layout(i,m,model,width_px)
    -- Bucket width down so dragging the window does not rebuild the atlas for
    -- every subpixel. Layout stays stable when BLU changes spells.
    local w=math.max(208,math.floor((width_px-32)/12)*12)
    local f=Menu.font(i)
    local stamp=w..'/'..f
    if m.atlas_layout and m.atlas_layout.stamp==stamp then return m.atlas_layout end
    local out={stamp=stamp,rows={},section_pos={},route_pos={},w=w,f=f,line=f+5}
    local span=w-48
    local cols=math.max(1,math.min(4,math.floor(span/math.max(292,17*f))))
    local gutter=12
    local card_w=(span-(cols-1)*gutter)/cols
    local leaf_cols=card_w>2*(spell_width(i,model)+26)+20 and 2 or 1
    out.card_w,out.gutter,out.leaf_cols=card_w,gutter,leaf_cols
    out.title_lines=#wrap(i,'Build 999 / Set not confirmed',card_w-18)
    local leaf_w=(card_w-14)/leaf_cols
    out.spell_labels={};local cost_labels={}
    local y=8
    local function push(row,h)
        row.y=y;row.h=h;row.bottom=y+h
        out.rows[#out.rows+1]=row;y=y+h
    end
    for _,section in ipairs(model.groups)do
        out.section_pos[section.category]=y
        local detail=wrap(i,Tree.combo_effect(section.group),w-68)
        push({kind='trait',section=section,detail=detail},(2+#detail)*out.line+14)
        for _,tier in ipairs(section.ranks)do
            push({kind='rank',section=section,tier=tier},(#section.ranks>1 and 2 or 1)*out.line+9)
            local n=1
            while n<=#tier.routes do
                local pack={kind='routes',section=section,tier=tier,cards={}}
                local maxh=0
                for c=n,math.min(n+cols-1,#tier.routes)do
                    local r=tier.routes[c]
                    local route={route=r,cells={},x=38+(c-n)*(card_w+gutter)}
                    local cost=('Lv %d  /  %d set points  /  %d spells'):format(r.level,r.cost,#r.spells)
                    if not cost_labels[cost] then cost_labels[cost]=wrap(i,cost,card_w-18)end
                    route.cost_lines=cost_labels[cost]
                    local cell_y=(out.title_lines+#route.cost_lines)*out.line+12
                    local row_h=0
                    for j,s in ipairs(r.spells)do
                        local k=(j-1)%leaf_cols
                        local spell_lines=out.spell_labels[s.id]
                        if not spell_lines then
                            spell_lines=wrap(i,s.name,leaf_w-22)
                            out.spell_labels[s.id]=spell_lines
                        end
                        local leaf_h=#spell_lines*(f+3)
                        route.cells[#route.cells+1]={x=k*leaf_w,y=cell_y,spell=s,lines=spell_lines}
                        row_h=math.max(row_h,leaf_h)
                        if k==leaf_cols-1 or j==#r.spells then cell_y=cell_y+row_h+3;row_h=0 end
                    end
                    route.h=cell_y+7
                    maxh=math.max(maxh,route.h)
                    pack.cards[#pack.cards+1]=route;out.route_pos[r.id]=y
                end
                push(pack,maxh+14);n=n+cols
            end
        end
        push({kind='gap',section=section},13)
    end
    out.h=y+10
    m.atlas_layout=out
    return out
end
local function first_visible(rows,top)
    local a,b=1,#rows
    while a<=b do
        local k=math.floor((a+b)/2)
        if rows[k].bottom<top then a=k+1 else b=k-1 end
    end
    return a
end
local function section_at(l,y)
    local row=l.rows[math.min(#l.rows,first_visible(l.rows,y+10))]
    return row and row.section
end
local function status_for_rank(section,tier,set)
    local v,_,weight=Atlas.trait_state(section,set)
    return weight and weight>=tier.need and 'active' or v=='unknown' and 'unknown' or 'inactive'
end
local function route_hint(i,r,tier,section,set,stat,count)
    if not i.IsItemHovered or not i.IsItemHovered() then return end
    local info=status[stat]
    if set and stat=='inactive' then info=('Inactive: %d of %d required spells set'):format(count,#r.spells) end
    local t={section.name..' / '..tier.title,info,
        ('BLU Lv %d / %d set points / %d trait points'):format(r.level,r.cost,r.weight)}
    for _,s in ipairs(r.spells)do
        local st=Atlas.spell_state(s,set)
        local word=({set='Set',missing='Not set',level='Above current level',unknown='Set not known'})[st]
        t[#t+1]=s.name..'  /  '..word
    end
    Help.tip(i,table.concat(t,'\n'))
end
local function draw_rows(i,d,l,y0,x0,bx,by,m,set,model,sy,h)
    local f,gap=l.f,l.line
    local first=first_visible(l.rows,math.max(0,sy-8))
    local drew=0
    for n=first,#l.rows do
        local row=l.rows[n]
        if row.y>sy+h+8 then break end
        drew=drew+1
        local g,t=row.section,row.tier
        local y=y0+row.y
        local rail=x0+16
        if row.kind=='trait' then
            local st,current=Atlas.trait_state(g,set)
            local state=status[st]..(current and #g.ranks>1 and (' / '..current.title) or '')
            rect(d,x0+7,y,l.w-19,row.h-4,card,.85,7)
            rect(d,x0+7,y,3,row.h-4,tone[st],.88,2)
            local icon,ink=Icon.resolve('BLU',{row={name=g.name,lane=3}})
            local ix,iy=x0+29,y+19
            if d.AddCircleFilled then
                d:AddCircleFilled({ix,iy},12,color(tone[st],.82),16)
                d:AddCircleFilled({ix,iy},10.5,color(bg),16)
            end
            Icon.draw(d,icon,ix,iy,8,color(ink),1.2)
            label(d,x0+50,y+5,g.name,white)
            label(d,x0+50,y+5+gap,state..('  /  %d %s'):format(g.total,g.total==1 and 'build' or 'builds'),tone[st])
            for k,one in ipairs(row.detail)do label(d,x0+50,y+5+(k+1)*gap,one,soft)end
            line(d,rail,y+row.h-4,rail,y+row.h,lilac,.44,1.5)
        elseif row.kind=='rank' then
            local st=status_for_rank(g,t,set)
            line(d,rail,y,rail,y+row.h,lilac,.44,1.5)
            line(d,rail,y+11,rail+12,y+11,tone[st],.72,1.4)
            pip(d,rail,y+11,tone[st],st=='active')
            local multi=#g.ranks>1
            label(d,x0+34,y+1,(multi and t.title..' / ' or '')..t.need..' trait points needed',lilac)
            if multi then label(d,x0+34,y+1+gap,status[st],tone[st])end
        elseif row.kind=='routes' then
            line(d,rail,y,rail,y+row.h,lilac,.36,1.4)
            for _,tile in ipairs(row.cards)do
                local r=tile.route
                local st,count=Atlas.route_state(r,set)
                local on=st=='active'
                local x=x0+tile.x
                local top=y+7
                local marked=m.atlas_focus==r.id
                line(d,rail,y+3,x+12,y+3,on and mint or lilac,on and .85 or .33,on and 1.6 or 1)
                line(d,x+12,y+3,x+12,top,on and mint or lilac,on and .85 or .33,on and 1.6 or 1)
                rect(d,x,top,l.card_w,tile.h+2,on and mint or marked and lilac or frame,on and .85 or marked and .75 or .46,6)
                rect(d,x+1,top+1,l.card_w-2,tile.h,on and select_fill or card,1,6)
                local title='Build '..r.number..' / '..status[st]
                for k,v in ipairs(wrap(i,title,l.card_w-18))do label(d,x+9,top+5+(k-1)*gap,v,tone[st])end
                for k,v in ipairs(tile.cost_lines)do label(d,x+9,top+5+(l.title_lines+k-1)*gap,v,soft)end
                for _,c in ipairs(tile.cells)do
                    local st_leaf=Atlas.spell_state(c.spell,set)
                    local tx,ty=x+9+c.x,top+c.y
                    pip(d,tx+4,ty+f*.50,leaf[st_leaf],st_leaf=='set')
                    for ix,txt in ipairs(c.lines)do label(d,tx+13,ty+(ix-1)*(f+3),txt,st_leaf=='set' and white or soft)end
                end
                i.SetCursorPos({bx+tile.x,by+row.y+7})
                if i.InvisibleButton then
                    if i.InvisibleButton('##pq_blu_route:'..r.id,{l.card_w,tile.h})then
                        m.atlas_focus=marked and nil or r.id
                    end
                    route_hint(i,r,t,g,set,st,count)
                end
            end
        end
    end
    m.atlas_visible_rows=drew
end
local function find_start(model,q)
    q=q:gsub('^%s+',''):gsub('%s+$',''):lower()
    if q=='' then return nil end
    for _,section in ipairs(model.groups)do
        if section.name:lower():find(q,1,true)then return section.category end
    end
    local chosen
    for _,v in pairs(model.by_spell)do
        for _,s in ipairs(v.route.spells)do
            if s.name:lower():find(q,1,true) and (not chosen or v.section.index<chosen.section.index or
                v.section.index==chosen.section.index and v.route.id<chosen.route.id)then chosen=v end
        end
    end
    return chosen and chosen.section.category,chosen and chosen.route.id
end
local function controls(i,m,s,model)
    local set=s.equipped
    local active=0
    if set then
        for _,section in ipairs(model.groups)do if Atlas.trait_state(section,set)=='active' then active=active+1 end end
    end
    literal(i,('%d traits / %d ranks / %d builds'):format(#model.groups,model.ranks,model.routes),white)
    if set then
        literal(i,('%d active from your BLU set. Extra spells are fine.'):format(active),active>0 and mint or soft)
    else
        literal(i,s.equip_reason or 'Waiting for your BLU spell set.',dim)
    end
    local w=Menu.region(i,380,300)
    local current=m.atlas_section or model.groups[1]
    local function go(index)
        local section=model.groups[(index-1)%#model.groups+1]
        m.atlas_jump=section.category;m.atlas_route=nil;m.atlas_focus=nil
    end
    if i.SmallButton('Top##pq_blu_top')then go(1)end
    if w>230 then i.SameLine()end
    if i.SmallButton('Next trait##pq_blu_next')then go(current.index+1)end
    if active>0 then
        if w>280 then i.SameLine()end
        if i.SmallButton('Next active##pq_blu_active')then
            for delta=1,#model.groups do
                local n=(current.index+delta-1)%#model.groups+1
                if Atlas.trait_state(model.groups[n],set)=='active'then go(n);break end
            end
        end
    end
    if type(i.InputText)=='function' or type(i.InputTextWithHint)=='function' then
        if w>570 then i.SameLine()end
        m.atlas_query=m.atlas_query or {''}
        local avail=Menu.region(i,360,300)
        if i.SetNextItemWidth then i.SetNextItemWidth(math.max(80,math.min(220,avail-62))) end
        local changed
        if type(i.InputTextWithHint)=='function' then
            changed=i.InputTextWithHint('##pq_blu_find','Find trait or spell',m.atlas_query,80)
        else
            changed=i.InputText('##pq_blu_find',m.atlas_query,80)
        end
        i.SameLine()
        if i.SmallButton('Jump##pq_blu_jump') or changed then
            local cat,id=find_start(model,m.atlas_query[1] or '')
            if cat then m.atlas_jump=cat;m.atlas_route=id;m.atlas_focus=id;m.atlas_no_match=nil
            else m.atlas_no_match=(m.atlas_query[1] or '')~='' or nil end
        end
        Help.tip(i,'Jump to a trait or spell without hiding any other builds.')
        if m.atlas_no_match then literal(i,'No matching trait or spell.',dim) end
    end
end
function M.draw(i,ctx,m,s)
    local model=Atlas.catalog()
    controls(i,m,s,model)
    local w,h=Menu.region(i,400,360)
    i.PushStyleColor(3,{bg[1],bg[2],bg[3],1})
    if i.BeginChild('Traits##pq_blu_atlas',{w,h},1,2048) then
        local d=i.GetWindowDrawList and i.GetWindowDrawList()
        local x,y,bx,by
        if i.GetCursorScreenPos then x,y=xy(i.GetCursorScreenPos()) end
        if i.GetCursorPos then bx,by=xy(i.GetCursorPos()) end
        if d and d.AddLine and d.AddRectFilled and d.AddText and x and y and bx and by and i.SetCursorPos and i.Dummy then
            local l=layout(i,m,model,w)
            local sy=i.GetScrollY and i.GetScrollY() or 0
            local anchor=section_at(l,sy)
            if not m.atlas_jump and m.atlas_last and m.atlas_last~=l and m.atlas_section then
                m.atlas_jump=m.atlas_section.category;m.atlas_route=m.atlas_anchor_route
            end
            if m.atlas_jump and m.atlas_last==l then
                local spot=m.atlas_route and l.route_pos[m.atlas_route] or l.section_pos[m.atlas_jump]
                if spot and i.SetScrollY then i.SetScrollY(math.max(0,spot-4))end
                if i.SetScrollX then i.SetScrollX(0)end
                m.atlas_jump=nil;m.atlas_route=nil
            end
            m.atlas_section=anchor;m.atlas_last=l
            local ar=l.rows[math.min(#l.rows,first_visible(l.rows,sy+10))]
            m.atlas_anchor_route=ar and ar.cards and ar.cards[1] and ar.cards[1].route.id or nil
            draw_rows(i,d,l,y,x,bx,by,m,s.equipped,model,sy,h)
            i.SetCursorPos({bx+l.w,by+l.h})
            i.Dummy({1,1})
        else
            literal(i,'This client cannot draw the trait tree. Use Equipped to see your set.',soft)
        end
    end
    i.EndChild();i.PopStyleColor()
end
return M
