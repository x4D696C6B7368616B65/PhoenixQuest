-- Independent floating Job Tree. Actual edges are tagged in the graph model.
-- Canvas uses normal ImGui child scrolling; no render hooks or game inputs.
local Tree=require('job_tree')
local G=require('job_tree_graph')
local Icon=require('job_tree_icons')
local SpellDetails=require('job_tree_spell_details')
local Acquisition=require('job_tree_spell_acquisition')
local Cards=require('item_catalog_ui')
local Menu=require('task_menu_ui')
local Help=require('ui_help')
local Theme=require('theme')
local M={visible={false}}

local rgb={bg={.026,.040,.074},floor={.065,.100,.165},paper={.075,.113,.181},grid={.34,.45,.56},
    white={.90,.95,.99},soft={.66,.75,.83},muted={.46,.54,.62},
    blue={.28,.72,.97},gold={.96,.73,.36},mint={.42,.85,.66},learned_dim={.49,.70,.62},violet={.70,.62,.99}}
local lanes={[0]=rgb.soft,rgb.blue,rgb.gold,rgb.violet}
local ink={green=rgb.mint,accent=rgb.blue,muted=rgb.muted,amber=rgb.gold,learned_dim=rgb.learned_dim}
-- Scoped navy controls; never inherit Ashita's saturated button colors.
local chrome={.053,.084,.121,.99}
local inspect_color={surface={.066,.100,.153,1},accent={.61,.79,.97,1},
    title={.94,.96,.99,1},muted={.65,.74,.82,1},text={.87,.91,.96,1}}
local skin={
    {2,chrome},{4,inspect_color.surface},{5,{.20,.28,.38,.78}},
    {7,{.104,.147,.213,1}},{8,{.16,.224,.313,1}},{9,{.21,.30,.410,1}},
    {10,chrome},{11,chrome},{12,chrome},
    {21,{.113,.164,.233,1}},{22,{.174,.258,.365,1}},{23,{.226,.340,.466,1}},
    {26,{.113,.164,.233,1}},{27,{.174,.258,.365,1}},{28,{.226,.340,.466,1}}
}
local job_tint={NIN=rgb.violet,BLU=rgb.blue,RDM={1,.51,.55},BLM=rgb.gold}
local jobs_combo=table.concat(Tree.picker,'\0')..'\0\0'
local levels={'1-15','16-30','31-45','46-60','61-75'}
local zooms={.70,.82,1,1.18,1.38}
local scroll_short={inventory='In bag',stored='Stored',partial='Partial',missing='No scroll',unknown='Bags ?',unmapped='Unmapped'}
local scroll_long={inventory='Scroll in Inventory: %d.',stored='Scroll in storage: %d. Move it to Inventory to use it.',
    partial='Scroll not in Inventory. Some other bags could not be checked.',missing='Scroll not found in checked bags.',
    unknown='Scroll ownership unknown. Waiting for current bag data.',unmapped='No inventory item is mapped for this scroll.'}
local function scale(i,step)
    return math.max(zooms[step],(4*(Menu.font(i)+2)+8)/(G.card_height-54))
end

local function owner(c)return type(c.mog_rank)=='table' and c.mog_rank.owner or nil end
local function rgba(c,a)
    return math.floor(c[1]*255)+math.floor(c[2]*255)*256+math.floor(c[3]*255)*65536+math.floor((a or 1)*255)*16777216
end
local function text(i,c,s)
    i.PushStyleColor(0,{c[1],c[2],c[3],c[4] or 1});Help.literal(i,s,true);i.PopStyleColor()
end
local function point(a,b)
    if type(a)=='number' then return a,b end
    if a then return a.x or a[1],a.y or a[2] end
end
local function line(d,x,y,x2,y2,c,a,w)
    d:AddLine({x,y},{x2,y2},rgba(c,a),w or 1)
end
local function fill(d,x,y,x2,y2,c,a,r)
    d:AddRectFilled({x,y},{x2,y2},rgba(c,a),r or 0)
end
local function dot(d,x,y,col,a,r)
    if d.AddCircleFilled then d:AddCircleFilled({x,y},r,rgba(col,a),12)
    else fill(d,x-r,y-r,x+r,y+r,col,a,r) end
end
local function font_text(d,x,y,s,c,a) d:AddText({x,y},rgba(c,a),s) end
local function width(i,v)
    local a=i.CalcTextSize and point(i.CalcTextSize(v))
    return type(a)=='number' and a or #v*Menu.font(i)*.55
end
-- Keep whole labels. Measure at the current UI font and actual on-screen card width.
local labels,label_count={},0
local function lines(i,s,w)
    w=math.max(1,math.floor(w))
    local key=s..'\0'..w..'\0'..Menu.font(i)
    local cached=labels[key]
    if cached then return cached end
    local wrapped=Menu.wrap(i,s,w)
    local out={}
    for part in wrapped:gmatch('[^\n]+')do out[#out+1]={part,width(i,part)} end
    if label_count>=2048 then labels={};label_count=0 end
    labels[key]=out;label_count=label_count+1
    return out
end
local function min_column_scale(i,g)
    local f=Menu.font(i)
    if g.measure_font==f and g.min_x_scale then return g.min_x_scale end
    local needed,best={},0
    for _,n in ipairs(g.nodes)do
        local name=n.row and n.row.name or n.tag=='trait' and g.group.name or 'Spell combination'
        for word in name:gmatch('%S+')do
            local pixels=needed[word]
            if not pixels then pixels=width(i,word);needed[word]=pixels end
            best=math.max(best,(pixels+12)/n.w)
        end
    end
    g.measure_font=f;g.min_x_scale=best
    return best
end
local function row_scale(i,g,z,zx)
    if g.group then return z end
    local f=Menu.font(i)
    -- Test the longest state strings, not just today's state. Learning a spell
    -- must not change the layout mid-scroll. Bucket width down during resize.
    local bucket=math.floor(zx*128)/128
    local key=f..':'..z..':'..bucket
    if g.row_layout_key==key then return g.row_layout_scale end
    local needed=.74*z
    local by_width={}
    for _,n in ipairs(g.nodes)do
        local label_width=n.w*bucket-10
        local meta=by_width[n.w]
        if not meta then
            meta=1
            for _,v in ipairs({'Lv 75 / Learned','Lv 75 / Set spells','Lv 75 / Unlock avatar','Lv 75 / Not learned',
                'Lv 75 / Pact: Ward','Lv 75 / Die required','Lv 75 / Astral Flow','Lv 75 / Quest unlock',
                'Lv 75 / Learnable','Lv 75 / Need +247 skill','Lv 75 / Skill ?'})do
                meta=math.max(meta,#lines(i,v,label_width))
            end
            by_width[n.w]=meta
        end
        local count=#lines(i,n.row.name,label_width)+meta
        needed=math.max(needed,(n.rad*z+10+count*(f+2))/(n.h-(n.cy-n.y)))
    end
    g.row_layout_key=key;g.row_layout_scale=needed
    return needed
end
local function center(i,d,x,y,s,c,a)
    font_text(d,x-width(i,s)*.5,y,s,c,a)
end
local function diamond(d,x,y,r,c,a)
    if d.AddQuadFilled then
        d:AddQuadFilled({x-r,y},{x,y-r},{x+r,y},{x,y+r},rgba(c,a))
    else
        line(d,x-r,y,x,y-r,c,a,1.5);line(d,x,y-r,x+r,y,c,a,1.5)
        line(d,x+r,y,x,y+r,c,a,1.5);line(d,x,y+r,x-r,y,c,a,1.5)
    end
end
local function starfield(d,X,Y,left,top,right,bottom,g,tint)
    for gy=math.max(0,math.floor(top/39)),math.floor(math.min(bottom+9,g.h)/39) do
        for gx=math.max(0,math.floor(left/66)),math.floor(math.min(right+9,g.w)/66) do
            local code=(gx*977+gy*491+gx*gy*11)%313
            if code%6<2 then
                local x,y=X(gx*66+4+code%52),Y(gy*39+3+code%28)
                dot(d,x,y,code%9==0 and tint or rgb.soft,code%9==0 and .51 or .20,code%11==0 and 1.4 or .72)
            end
        end
    end
end
local function orb(i,d,n,m,g,nx,ny,nw,nh,z,X,Y,name,meta,progress,selected)
    local x,y=X(n.cx),Y(n.cy)
    local r=n.rad*z
    local key,c=Icon.resolve(m.job,n,g)
    local bright=progress==rgb.mint
    local dim=progress==rgb.learned_dim
    local waiting=progress==rgb.muted or dim
    local large=n.tag=='gate' or n.tag=='trait'
    local palette=selected and c or bright and rgb.mint or c
    if selected or large then
        dot(d,x,y,palette,selected and .11 or .08,r+11)
        dot(d,x,y,palette,selected and .25 or .14,r+6)
    elseif bright then dot(d,x,y,palette,.17,r+4)end
    dot(d,x,y,palette,selected and .98 or bright and .85 or waiting and .45 or .68,r+1)
    dot(d,x,y,rgb.bg,1,r-.5)
    dot(d,x,y,c,waiting and .29 or .45,r-3)
    dot(d,x,y,rgb.paper,1,r-4.5)
    dot(d,x-r*.17,y-r*.14,c,waiting and .085 or .13,r*.65)
    if selected then
        line(d,x-r-7,y,x-r-2,y,palette,1,1.6)
        line(d,x+r+2,y,x+r+7,y,palette,1,1.6)
        line(d,x,y-r-7,x,y-r-2,palette,1,1.6)
        line(d,x,y+r+2,x,y+r+7,palette,1,1.6)
    end
    Icon.draw(d,key,x,y,r*.61,rgba(c,waiting and .64 or .98),math.max(1,1.65*z))
    if bright or dim then
        local px,py=x+r*.77,y+r*.65
        dot(d,px,py,rgb.bg,1,6.5*z);dot(d,px,py,progress,1,5.2*z)
        line(d,px-2.4*z,py,px-.6*z,py+1.6*z,rgb.bg,1,1.3)
        line(d,px-.6*z,py+1.6*z,px+2.5*z,py-1.9*z,rgb.bg,1,1.3)
    elseif progress==rgb.gold then diamond(d,x+r*.78,y+r*.65,3.5*z,rgb.gold,.9) end
    local f=Menu.font(i)+2
    local label_y=y+r+5
    local title=lines(i,name,nw-10)
    local status=lines(i,meta,nw-10)
    if selected then
        local label_w=0
        for _,label in ipairs(title)do label_w=math.max(label_w,label[2])end
        label_w=math.min(nw,label_w+10)
        fill(d,x-label_w*.5,label_y-1,x+label_w*.5,label_y+#title*f,c,.15,4)
    end
    for k,label in ipairs(title)do
        font_text(d,x-label[2]*.5,label_y+(k-1)*f,label[1],waiting and rgb.soft or rgb.white)
    end
    for k,label in ipairs(status)do
        font_text(d,x-label[2]*.5,label_y+(#title+k-1)*f, label[1],progress)
    end
end
local function job(state,j)
    state.job=j;state.view=j=='BLU' and 2 or 1
    state.atlas_jump=2;state.atlas_route=nil;state.atlas_focus=nil;state.atlas_last=nil
    state.focus=nil;state.focus_target=nil;state.band=nil;state.jump='initial';state.axis_reset=true
    state.ws_mode=1;state.ws_weapon=nil;state.ws_selected=nil;state.ws_scroll=true
end
local function view(state,n)
    if state.view~=n then state.view=n;state.focus=nil;state.focus_target=nil;state.jump='initial';state.axis_reset=true end
end
local function jump_to(state,band)
    state.band=band;state.focus_target=nil;state.jump=band;state.axis_reset=true
end
local function route(state,category,spell_id)
    local atlas=require('job_tree_trait_atlas').catalog()
    local link=spell_id and atlas.by_spell[spell_id]
    local section=link and link.section or atlas.by_cat[category]
    if not section then return end
    view(state,2)
    state.atlas_jump=section.category
    state.atlas_route=link and link.route.id
    state.atlas_focus=state.atlas_route
end
function M.open(c,j)
    if j and not Tree.is_job(j) then return false end
    if not M.state or M.state.config~=c or M.state.owner~=owner(c)then
        M.state={config=c,owner=owner(c),zoom=2}
    end
    if j and M.state.job~=j then job(M.state,j) end
    M.visible[1]=true;M.state.raise=true
    return true
end
function M.close()M.visible[1]=false;M.state=nil end

local function toolbar(i,ctx,m)
    local c=Theme.colors
    local blue=m.job=='BLU'
    local names=blue and {'Level map','Trait builds','Equipped','Weapon skills'} or {'Level map','Weapon skills'}
    local active=blue and m.view or (m.view==4 and 2 or 1)
    local picked=Cards.controls(i,ctx,names,active,'job_graph_view')
    if picked then view(m,(not blue and picked==2) and 4 or picked) end
    if m.view==4 then return 'weapons' end
    if m.view==3 then return 'equipped' end
    if m.view==2 then return 'traits' end
    local g=G.overview(m.job)
    local picked=Cards.controls(i,ctx,levels,m.band,'job_graph_bands')
    if picked then jump_to(m,picked) end
    local smaller=i.SmallButton('-##job_graph_zoom_out')
    i.SameLine();local bigger=i.SmallButton('+##job_graph_zoom_in')
    i.SameLine()
    local fit_window=i.SmallButton('Fit##job_graph_fit')
    local n=math.max(1,math.min(#zooms,m.zoom+(smaller and -1 or bigger and 1 or 0)))
    if fit_window then
        local avail=Menu.region(i,400,300)-20
        for k=1,#zooms do
            if k==1 or g.w*math.max(scale(i,k),min_column_scale(i,g))<=avail then n=k end
        end
        m.axis_reset=true
        if n==m.zoom then m.previous_zoom=zooms[m.zoom] end
    end
    if n~=m.zoom then m.previous_zoom=zooms[m.zoom];m.zoom=n end
    i.SameLine()
    if i.SmallButton(math.floor(scale(i,m.zoom)*100+.5)..'%##job_graph_reset_zoom') and m.zoom~=2 then
        m.previous_zoom=zooms[m.zoom];m.zoom=2
    end
    local w=Menu.region(i,400,300)
    if w>=485 then i.SameLine() end
    if m.job=='BLU' then
        text(i,c.muted,'Lv = cast level. Learnable = current Blue Magic skill meets requirement; not guaranteed.')
    else text(i,c.muted,'A dim check means learned before this job can cast it.') end
    return g
end

local function set_example(s,g)
    if not s.equipped or not g.combo then return false end
    for _,r in ipairs(g.combo.spells)do
        local x=s.equipped.by_id[r.spell_id]
        if not x or not x.level_ok then return false end
    end
    return true
end
local function copy_for_node(ctx,s,g,n)
    if n.tag=='gate' then
        return set_example(s,g) and 'IN YOUR SET' or 'SET TOGETHER',g.weight..' / '..g.group.needed..' trait weight',
            set_example(s,g) and rgb.mint or rgb.gold,'All linked spells must be set together. Set-point cost is separate.'
    end
    if n.tag=='trait' then
        local confirmed=set_example(s,g)
        return g.group.name,confirmed and 'Granted by set' or 'Trait result',confirmed and rgb.mint or rgb.violet,
            confirmed and 'Your reported BLU set includes this combination.' or 'Projected result of the example, not a claim that it is active.'
    end
    local r=n.row
    local label,color,_,known,learning=Tree.status(ctx,r,s)
    local status,count
    if known==false then status,count=Tree.scroll(ctx,r,s,false)end
    local suffix=({['Merit required']='Merit',['Main job only']='Main only'})[label] or label
    if status then suffix=scroll_short[status] end
    local meta=n.cost and ('Lv '..r.level..' / +'..n.weight..' weight') or ('Lv '..r.level..' / '..suffix)
    local set=r.spell and r.spell.kind=='blue' and s.equipped and s.equipped.by_id[r.spell.spell_id]
    if set and set.level_ok then
        color='green'
        meta=n.cost and ('SET / +'..n.weight..' weight') or 'Lv '..r.level..' / SET'
        label='Equipped in BLU set'
    end
    local secondary=learning
    if status then secondary=scroll_long[status]:format(count or 0) end
    return r.name,meta,ink[color] or lanes[r.lane],nil,known,secondary
end
local function ability_type(r)
    if r.spell then
        return r.spell.kind=='blue' and 'BLUE MAGIC' or r.spell.kind=='song' and 'SONG' or (r.spell.role or 'SPELL'):upper()
    end
    if r.specialty=='pact' then return 'BLOOD PACT' end
    if r.specialty=='roll' then return 'PHANTOM ROLL' end
    if r.specialty=='frame' then return 'AUTOMATON' end
    return r.lane==3 and 'TRAIT' or 'ABILITY'
end
local function spell_meta(v)
    if not v then return nil end
    local text=v[2]
    if v[3] then text=text..'  /  '..v[3] end
    if v[4] then text=text..'  /  '..v[4]..' MP' end
    return text
end
local function node_hint(i,n,name,meta,tip,secondary)
    if not i.IsItemHovered or not i.IsItemHovered() then return end
    if tip then Help.tip(i,name..'\n'..meta..'\n'..tip);return end
    local r=n.row
    local v=r.spell and SpellDetails[r.spell.spell_id]
    local lines={name,meta}
    if v then lines[#lines+1]=spell_meta(v);lines[#lines+1]=v[1]
    elseif r.detail then lines[#lines+1]=r.detail end
    if secondary then lines[#lines+1]=secondary end
    Help.tip(i,table.concat(lines,'\n'))
end
local function hit(i,key,w,h)
    if i.InvisibleButton then return i.InvisibleButton(key,{w,h})end
    for _,v in ipairs({0,21,22,23})do i.PushStyleColor(v,{0,0,0,0})end
    local pressed=i.Button(key,{w,h})
    i.PopStyleColor(4);return pressed
end
local function canvas(i,ctx,m,s,g,w,h)
    i.PushStyleColor(3,{rgb.bg[1],rgb.bg[2],rgb.bg[3],1})
    local do_draw=i.BeginChild('Canvas##pq_job_graph',{w,h},1,2048) -- horizontal scrollbar
    if do_draw then
        local d=i.GetWindowDrawList and i.GetWindowDrawList()
        local x,y,bx,by
        if i.GetCursorScreenPos then x,y=point(i.GetCursorScreenPos()) end
        if i.GetCursorPos then bx,by=point(i.GetCursorPos()) end
        if not d or not (d.AddLine and d.AddRectFilled and d.AddText) or not x or not y or not bx or not by or not i.SetCursorPos or not i.Dummy then
            text(i,Theme.colors.muted,'This UI does not expose canvas drawing. The searchable Goals list is still available.')
        else
            local z=scale(i,m.zoom)
            local sx=i.GetScrollX and i.GetScrollX() or 0
            local sy=i.GetScrollY and i.GetScrollY() or 0
            local vw,vh=w,h
            if i.GetWindowSize then vw,vh=point(i.GetWindowSize()) end
            vw=math.max(1,(vw or w)-32);vh=math.max(1,(vh or h)-16)
            -- Zoom keeps the vertical rhythm. Extra window width grows every
            -- column instead of leaving a dead gutter or keeping fixed label widths.
            local zx=math.max(z,vw/g.w,min_column_scale(i,g))
            local zy=row_scale(i,g,z,zx)
            local left,top=sx/zx,sy/zy
            local right,bottom=(sx+vw)/zx,(sy+vh)/zy
            if m.previous_zoom then
                local ratio=zy/(m.last_zy or zy)
                if not m.jump then
                    if i.SetScrollX then i.SetScrollX(m.axis_reset and 0 or math.max(0,(sx+vw*.5)*(zx/(m.last_zx or zx))-vw*.5))end
                    if i.SetScrollY then i.SetScrollY(math.max(0,(sy+vh*.45)*ratio-vh*.45))end
                end
                m.previous_zoom=nil
                if not m.jump then m.axis_reset=nil end
            end
            if not m.jump and not m.focus_target and m.last_graph==g and m.last_vw~=vw then
                if i.SetScrollY and sy>0 and m.last_zy~=zy then i.SetScrollY(sy*zy/m.last_zy) end
            end
            if m.focus_target and g.by_id[m.focus_target] and (m.last_graph==g) then
                local spot=g.by_id[m.focus_target]
                if i.SetScrollY then i.SetScrollY(math.max(0,spot.y*zy-vh*.24)) end
                if i.SetScrollX then i.SetScrollX(math.max(0,spot.x*zx-vw*.20)) end
                m.focus_target=nil;m.jump=nil;m.axis_reset=nil
            end
            if m.jump then
                local dest=m.jump=='initial' and (m.view==1 and m.band or nil) or m.jump
                -- Leave the column labels visible when jumping to the first band.
                local band=g.bands[dest]
                local offset=band and dest~=1 and (band.y-4)*zy or 0
                -- Defer the first jump until the virtual canvas was submitted once;
                -- ImGui computes scroll limits from the preceding frame.
                if (m.last_graph==g) then
                    if i.SetScrollY then i.SetScrollY(offset)end
                    if m.axis_reset and i.SetScrollX then i.SetScrollX(0)end
                    m.jump=nil;m.axis_reset=nil
                end
            end
            local function X(v)return x+v*zx end
            local function Y(v)return y+v*zy end
            local function in_view(xx,yy,ww,hh)
                return G.intersects(xx,yy,ww,hh,left,top,right,bottom,16/z)
            end
            local tint=job_tint[m.job] or rgb.blue
            starfield(d,X,Y,left,top,right,bottom,g,tint)
            if g.group then
                local budget=g.combo.cost..' SET PTS  /  '..#g.combo.spells..' SLOTS'
                if in_view(270,51,240,22)then
                    center(i,d,X(394),Y(51),budget,rgb.soft)
                end
            end
            for k,b in ipairs(g.bands)do
                if in_view(0,b.y,g.w,b.bottom-b.y)then
                    local current=s.level and s.level>=b.lo and s.level<=b.hi
                    local reached=s.level and s.level>=b.lo
                    local chosen=m.band==k
                    local active=current and rgb.gold or reached and tint or rgb.muted
                    if k<#g.bands then line(d,X(31),Y(b.y+20),X(31),Y(b.bottom+20),active,reached and .64 or .22,reached and 2.1 or 1)end
                    if in_view(0,b.y,g.w,37)then
                        fill(d,X(13),Y(b.y),X(g.w-12),Y(b.y+36),rgb.floor,chosen and .96 or .60,7)
                        line(d,X(48),Y(b.y+34),X(g.w-29),Y(b.y+34),active,chosen and .53 or .21,1)
                        if current or chosen then dot(d,X(31),Y(b.y+18),active,.21,9)end
                        diamond(d,X(31),Y(b.y+18),4.6,active,.93)
                        font_text(d,X(52),Y(b.y+18)-Menu.font(i)*.50,'LEVEL '..b.label,chosen and rgb.white or rgb.soft)
                        if current then font_text(d,X(230),Y(b.y+18)-Menu.font(i)*.50,(s.level_source=='your level note' and 'LEVEL NOTE  ' or 'YOUR LEVEL  ')..s.level,rgb.gold)end
                    end
                end
            end
            for _,l in ipairs(g.labels)do
                if in_view(l.x,l.y,185,20)then font_text(d,X(l.x),Y(l.y),l.name,lanes[l.lane],l.kind=='eyebrow' and 1 or .74) end
            end
            local current_set=set_example(s,g)
            for _,e in ipairs(g.edges)do
                if in_view(e.x,e.y,e.w,e.h)then
                    local active=(e.a and e.a==m.focus) or (e.b and e.b==m.focus) or e.kind=='set' and m.focus~=nil
                    local col=e.kind=='set' and (current_set and rgb.mint or rgb.gold) or e.kind=='rank' and rgb.violet or lanes[e.lane]
                    local thin=e.kind=='guide'
                    for n=1,#e.xy-2,2 do
                        local x1,y1,x2,y2=X(e.xy[n]),Y(e.xy[n+1]),X(e.xy[n+2]),Y(e.xy[n+3])
                        if active and not thin then line(d,x1,y1,x2,y2,col,.18,6)end
                        line(d,x1,y1,x2,y2,col,thin and (active and .64 or .22) or (active and 1 or .70),thin and 1 or 2)
                    end
                    if not thin then dot(d,X(e.xy[#e.xy-1]),Y(e.xy[#e.xy]),col,active and 1 or .73,2.8)end
                end
            end
            for _,n in ipairs(g.nodes)do
                if in_view(n.x,n.y,n.w,n.h)then
                    local nx,ny,nw,nh=X(n.x),Y(n.y),n.w*zx,n.h*zy
                    local name,meta,col,tip,_,secondary=copy_for_node(ctx,s,g,n)
                    orb(i,d,n,m,g,nx,ny,nw,nh,z,X,Y,name,meta,col,m.focus==n.id)
                    i.SetCursorPos({bx+n.x*zx,by+n.y*zy})
                    if hit(i,'##pq_job_graph_node:'..m.job..':'..n.id,nw,nh)then m.focus=n.id end
                    node_hint(i,n,name,meta,tip,secondary)
                end
            end
            -- ImGui gets one full-size scroll extent even when the visible
            -- subset was culled (including all gap/rail areas).
            i.SetCursorPos({bx+g.w*zx,by+g.h*zy})
            i.Dummy({1,1});m.last_graph=g;m.last_zy=zy;m.last_zx=zx;m.last_vw=vw
        end
    end
    i.EndChild();i.PopStyleColor()
end
local function inspector(i,ctx,m,s,g,n)
    local c=inspect_color
    if not n then return end
    local r=n.row
    local name,meta,col,tip,learned,secondary=copy_for_node(ctx,s,g,n)
    local kind=r and ability_type(r) or n.tag=='gate' and 'COMBINATION' or 'TRAIT BUILD'
    local w=Menu.region(i,300,220)
    text(i,c.accent,kind)
    if w>=width(i,kind)+width(i,'Close')+36 then i.SameLine() end
    if i.SmallButton('Close##job_graph_clear')then m.focus=nil;m.focus_target=nil;return end
    text(i,c.title,name)
    local accent={col[1],col[2],col[3],1}
    text(i,accent,meta)
    if n.tag=='gate' or n.tag=='trait' then
        text(i,c.text,n.tag=='gate' and tip or Tree.combo_effect(g.group))
        text(i,c.muted,g.combo.cost..' set points / '..#g.combo.spells..' slots / BLU Lv '..g.combo.level)
        if set_example(s,g) then text(i,c.accent,'This combination is in your reported set.') end
        return
    end
    if not r then return end
    local details=r.spell and SpellDetails[r.spell.spell_id]
    if details then
        text(i,c.accent,spell_meta(details))
        text(i,c.text,details[1])
        if details[5] then text(i,c.muted,details[5]) end
    elseif r.detail then text(i,c.text,r.detail) end
    if r.usage and r.usage~=r.detail then text(i,c.muted,r.usage) end
    if secondary then text(i,c.muted,secondary) end
    if r.spell and r.spell.kind=='blue' then
        text(i,c.muted,require('blue_learning_sources').summary(r.spell))
        if i.CollapsingHeader then require('blue_learning_sources_ui').draw(i,c,r.spell,'job_tree')end
        if n.cost then text(i,c.muted,n.cost..' set pts / +'..n.weight..' trait weight') end
    elseif r.spell and r.spell.method=='avatar' and learned~=true then
        text(i,c.muted,r.key=='spell:296' and 'Carbuncle comes with the Summoner unlock.' or 'Recruit this avatar through its quest or trial.')
    elseif r.merit and learned~=true then text(i,c.muted,'Requires a job merit unlock at level 75.')
    elseif r.main and not r.merit then text(i,c.muted,'Main job only.') end

    local used=0
    local function button(name,id)
        local needed=width(i,name)+18
        if used>0 and used+needed<=w then i.SameLine();used=used+needed
        else used=needed end
        return i.SmallButton(name..'##'..id)
    end
    if s.job=='THF' and (name=='Sneak Attack' or name=='Trick Attack' or name=='Assassin') and
        button('See weapon skill combos','job_graph_ws_combo')then
        view(m,4);m.ws_mode=1;m.ws_scroll=true
    end
    if r.spell and r.spell.kind=='blue' then
        if m.view==1 then
            local atlas=require('job_tree_trait_atlas').catalog()
            if atlas.by_spell[r.spell.spell_id] and button('Trait tree','job_graph_node_combo')then
                route(m,nil,r.spell.spell_id)
            end
        elseif button('Find on level map','job_graph_node_map')then
            view(m,1);m.focus=r.key;jump_to(m,Tree.band(r.level));m.focus_target=r.key
        end
    elseif r.combo and button('Trait tree','job_graph_node_combos')then
        route(m,tonumber(r.key:match('^combo:(%d+)$')))
    end
    if r.spell and not r.merit then
        local config=ctx.config.progression
        local pinned=type(config)=='table' and type(config.tracked)=='table' and config.tracked[r.key]
        if s.owner and (pinned or learned~=true) and button(pinned and 'Unpin' or 'Pin goal','job_graph_pin')then
            if require('progression').edit(ctx.config,r.key,'pin',s.job) and ctx.save then ctx.save()end
        end
        if r.spell.item_id and (ctx.open_item_source or ctx.open_item) and button('All item sources','job_graph_item')then
            if ctx.open_item_source then ctx.open_item_source(r.spell.item_id,nil,nil,nil)
            else if ctx.config.visible then ctx.config.visible[1]=true end;ctx.open_item(r.spell.item_id)end
            return
        end
    end
    if r.spell and r.spell.method=='scroll' and r.spell.item_id then
        local a=Acquisition.get(r.spell)
        i.Separator();text(i,c.accent,'HOW TO GET THE SCROLL')
        if a.acquisition==0 then text(i,c.muted,'Acquisition source not mapped. This does not establish exclusivity.') end
        text(i,c.muted,'Mapped references, not guarantees. NPC prices / stock and loot rates may vary.')
        local count=#a.rows
        if a.battles>0 then text(i,c.muted,a.battles..' verified fight reward source(s)')end
        local expanded=count<=4 or (i.CollapsingHeader and i.CollapsingHeader('Show all '..count..' acquisition references##jt_acquire_'..a.item_id))
        local preview,seen_types={},{};local shown=0
        for j,source in ipairs(a.rows)do
            local typ=source.kind=='battle' and 'battle' or source.source_kind
            if shown<4 and not seen_types[typ] then seen_types[typ]=true;preview[j]=true;shown=shown+1 end
        end
        for j=1,count do if shown>=4 then break end;if not preview[j]then preview[j]=true;shown=shown+1 end end
        for j,source in ipairs(a.rows)do
            if preview[j] or expanded then
                local typ=source.kind=='battle' and source.group:upper() or source.source_kind
                text(i,c.accent,(typ or 'Source')..': '..(source.name or 'Unknown'))
                local detail=require('source_notes_ui').compact(source.detail)
                local loc=source.location or source.zone or ''
                if loc~='' or detail~='' then text(i,c.muted,loc..(loc~='' and detail~='' and ' | ' or '')..detail)end
                local label=source.kind=='battle' and 'Open fight in Atlas' or source.source_kind=='Vendor' and 'Open vendor detail' or
                    (source.source_kind=='Monster' or source.source_kind=='NM') and 'Open monster drops' or 'Open source details'
                local cb=source.kind=='battle' and ctx.open_battle_reward or source.kind=='item' and (ctx.open_item_source or ctx.open_item)
                if cb and i.SmallButton(label..'##jt_source_'..a.item_id..'_'..j) then Acquisition.open(ctx,source);return end
            end
        end
    end
end
local stat_labels={[2]='Max HP',[5]='Max MP',[8]='STR',[9]='DEX',[10]='VIT',[11]='AGI',[12]='INT',[13]='MND',[14]='CHR'}
local stat_order={2,5,8,9,10,11,12,13,14}
local trait_bonuses={[1]='defense',[23]='attack',[24]='ranged attack',[25]='accuracy',[26]='ranged accuracy',
    [28]='magic attack',[29]='magic defense',[68]='evasion',[71]='resting MP',[73]='Store TP',
    [369]='MP/tick',[370]='HP/tick',[1095]='max HP',[1096]='max MP'}
local trait_order={370,369,1095,1096,23,24,1,25,26,28,29,68,71,73}
local function trait_value(trait)
    local out={}
    for _,id in ipairs(trait_order)do
        local value=trait.mods[id]
        if value and value~=0 then out[#out+1]=('%+d %s'):format(value,trait_bonuses[id]) end
    end
    return #out>0 and table.concat(out,' / ') or trait.effect
end
local function stats(values)
    local bits={}
    for _,id in ipairs(stat_order)do
        local v=values[id]
        if v and v~=0 then bits[#bits+1]=('%s %+d'):format(stat_labels[id],v) end
    end
    return table.concat(bits,'   ')
end
local function equipped_panel(i,ctx,m,s)
    local c=Theme.colors
    local set=s.equipped
    if not set then
        text(i,c.muted,s.equip_reason or 'Waiting for Blue Magic set data.')
        return
    end
    local w,h=Menu.region(i,400,340)
    if i.BeginChild('Equipped##pq_job_graph',{w,h},1,0) then
        text(i,c.accent,('%d SPELLS SET  /  %d %sSET POINTS'):format(#set.ids,set.points,set.unmapped>0 and 'MAPPED ' or ''))
        if set.unmapped>0 or set.gated>0 then
            text(i,c.amber,'Bonuses exclude unmapped and level-gated spells.')
        end
        local totals=stats(set.mods)
        text(i,c.text,totals~='' and totals or 'No mapped flat stat bonuses from set spells.')
        i.Separator()
        text(i,c.accent,'TRAITS FROM THIS SET')
        if #set.traits==0 then text(i,c.muted,'No mapped trait threshold reached.') end
        for _,trait in ipairs(set.traits)do
            local effect=trait_value(trait)
            local rank=trait.rank>1 and (' '..trait.rank) or ''
            text(i,c.green,trait.name..rank..'   |   '..effect)
        end
        if #set.traits>0 then text(i,c.muted,'From Blue Magic only. Does not include gear, other jobs, or temporary buffs.')end
        i.Separator()
        text(i,c.accent,'CURRENT SPELLS')
        if #set.ids==0 then text(i,c.muted,'No spells set in the reported loadout.') end
        for _,x in ipairs(set.ids)do
            local r=Tree.by_key.BLU['spell:'..x.id]
            local name=r and r.name or 'Unmapped spell '..x.id
            local detail=x.data and ('  /  '..x.data.cost..' pts') or ''
            if x.data and not x.level_ok then detail=detail..'  /  level gated' end
            if i.SmallButton(name..detail..'##job_graph_equipped_'..x.id) and r then
                view(m,1);m.focus=r.key;jump_to(m,Tree.band(r.level));m.focus_target=r.key
            end
            if x.data then
                local bonus=stats(x.data.mods)
                local trait=G.spell_route(r and r.key)
                local group=trait and G.groups[trait.group]
                if group and x.data.weight>0 then
                    bonus=bonus..(bonus~='' and '  |  ' or '')..group.name..' +'..x.data.weight..' weight'
                end
                if bonus~='' then text(i,x.level_ok and c.text or c.muted,bonus) end
            end
        end
    end
    i.EndChild()
end
function M.draw(i,ctx)
    if not M.visible[1] then return end
    local m=M.state
    if not m or m.config~=ctx.config or m.owner~=owner(ctx.config)then M.close();return end
    if i.SetNextWindowSize then i.SetNextWindowSize({844,546},4)end
    if i.SetNextWindowSizeConstraints then i.SetNextWindowSizeConstraints({385,300},{100000,100000})end
    if m.raise then if i.SetNextWindowFocus then i.SetNextWindowFocus()end;m.raise=false end
    -- Scope the chrome to this popup. Active/inactive/collapsed title and
    -- outline must not inherit the Ashita/rank theme's red.
    for _,rule in ipairs(skin)do i.PushStyleColor(rule[1],rule[2])end
    if i.Begin('Job Tree###pq_job_graph',M.visible,24)then
        local live=Tree.live(ctx)
        if not m.job then job(m,Tree.default_job(live))end
        local selected={Tree.data[m.job].id-1}
        if i.SetNextItemWidth then i.SetNextItemWidth(math.min(Menu.region(i,380,300),math.max(218,15*Menu.font(i)))) end
        if i.Combo('##job_graph_jobs',selected,jobs_combo) and Tree.jobs[selected[1]+1] then
            local chosen=Tree.jobs[selected[1]+1]
            if chosen~=m.job then job(m,chosen)end
        end
        Help.tip(i,'Choose any of the 18 Phoenix jobs.')
        local s=Tree.sample(ctx,m.job,live)
        if m.job=='BLU' then s.equipped,s.equip_reason=require('blue_equipped').current(ctx,live) end
        if not m.band then m.band=Tree.band(s.active or s.level) end
        local line_text=(s.level and ('Lv '..s.level) or 'Level unknown')
        if s.active then line_text=line_text..'  /  Active '..s.slot..' Lv '..s.active end
        text(i,Theme.colors.accent,line_text)
        if m.job=='BLU' and s.slot=='main' then
            text(i,Theme.colors.muted,s.blue_skill and ('Blue Magic skill (last reported): '..s.blue_skill) or 'Blue Magic skill: ? (open game Skills menu)')
        end
        local data=Tree.data[m.job]
        if data.quest and not s.level and ctx.open_quest and i.SmallButton(data.quest_name..'##job_graph_unlock')then
            if ctx.config.visible then ctx.config.visible[1]=true end
            ctx.open_quest(data.quest)
        end
        local g=toolbar(i,ctx,m)
        if g=='weapons' then require('job_tree_ws_ui').draw(i,ctx,m,s)
        elseif g=='equipped' then equipped_panel(i,ctx,m,s)
        elseif g=='traits' then require('job_tree_trait_atlas_ui').draw(i,ctx,m,s)
        elseif g then
            local w,h=Menu.region(i,400,350)
            local dock=m.focus and g.by_id[m.focus]
            local pane_w=math.min(268,w*.30)
            local side=dock~=nil and w>=math.max(980,g.w*scale(i,m.zoom)+pane_w+32)
            local inspect_h=math.min(204,math.max(112,h*.44))
            local canvas_h=not side and dock and math.max(48,h-inspect_h-6) or h
            canvas(i,ctx,m,s,g,side and w-pane_w-6 or w,canvas_h)
            if dock then
                if side then i.SameLine(0,6) end
                i.PushStyleColor(3,inspect_color.surface)
                if i.BeginChild('Inspect##pq_job_graph',{side and pane_w or w,side and h or inspect_h},1,0)then
                    inspector(i,ctx,m,s,g,dock)
                end
                i.EndChild();i.PopStyleColor()
            end
        end
    end
    i.End();i.PopStyleColor(#skin)
end
return M
