local G=require('garden_journal');local D=G.data;local Theme=require('theme')
local A=require('garden_alerts');local R=require('mog_rank')
local M={selected=1}
-- Button backgrounds retain readable white text across all themes.
M.stage_colors={empty={.23,.26,.30,1},growing={.12,.35,.24,1},feedready={.45,.29,.08,1},
    harvest={.78,.53,.09,1},wilt={.48,.13,.17,1},unknown={.29,.23,.36,1}}
M.due_color={.85,.58,1,1}
function M.xp_lines(c,g)
    local rank=R.ensure(c);local level=R.level(rank.xp);local base=R.threshold(level)
    local nextxp=level<75 and R.threshold(level+1) or R.cap+(math.floor(math.max(0,rank.xp-R.cap)/R.merit_cost)+1)*R.merit_cost
    if level==75 then base=nextxp-R.merit_cost end
    local lines={string.format('GARDEN XP -> PHOENIXQUEST RANK | Lifetime %d XP | Today (JP date) %d / 100 XP',g.xp,g.day.xp),
        string.format('Rank total: %d XP | Level %d | %d / %d to next %s',rank.xp,level,rank.xp-base,nextxp-base,level<75 and 'level' or 'merit')}
    local x=g.xp_sources
    if x and type(x.current)=='number' and type(x.history)=='number' and type(x.unattributed)=='number'
        and x.current>=0 and x.history>=0 and x.unattributed>=0 and x.current+x.history+x.unattributed==g.xp then
        lines[#lines+1]=string.format('Recorded attribution: current actions %d XP | planting history %d XP | older attribution unknown %d XP',x.current,x.history,x.unattributed)
    else lines[#lines+1]='Historical/current XP attribution unknown; lifetime total preserved.' end
    lines[#lines+1]='Garden XP is already included in rank total. History raises lifetime rank, not rank daily/weekly XP. Garden Today follows original planting dates.'
    return lines
end
local function safe_name(v)return tostring(v or 'Unknown')end
local function wrap(imgui,color,s)imgui.PushStyleColor(0,color);imgui.TextWrapped(s);imgui.PopStyleColor()end
-- Draw the checkmark as geometry so the host font need not contain U+2713.
local function status_text(imgui,text,wrapped)
    local prefix=text:match('^(.*)✓$')
    local draw=prefix and type(imgui.GetWindowDrawList)=='function' and imgui.GetWindowDrawList()
    if not (draw and type(draw.AddLine)=='function' and type(imgui.GetCursorScreenPos)=='function'
        and type(imgui.Dummy)=='function' and type(imgui.SameLine)=='function') then
        if wrapped then imgui.TextWrapped(text) else imgui.Text(text) end
        return
    end
    if wrapped then imgui.TextWrapped(prefix) else imgui.Text(prefix) end
    imgui.SameLine(0,0)
    local x,y=imgui.GetCursorScreenPos()
    if type(x)=='table' then y=x.y or x[2];x=x.x or x[1] end
    local size=type(imgui.GetFontSize)=='function' and imgui.GetFontSize() or 14
    if type(x)~='number' or type(y)~='number' or type(size)~='number' or size<=0 then imgui.Text('✓');return end
    draw:AddLine({x+size*.12,y+size*.52},{x+size*.40,y+size*.78},4286701430,2)
    draw:AddLine({x+size*.40,y+size*.78},{x+size*.90,y+size*.18},4286701430,2)
    imgui.Dummy({size,size})
end
-- Category counters come from the award ledger, never receipt/count inference.
local categories={{'plant','Planting'},{'examine','Care'},{'feed','Feeding'},{'harvest','Harvest'}}
local function category_ledger(ledger,total)
    local sum=0
    if type(ledger)=='table' then
        for _,key in ipairs({'plant','examine','feed','harvest','unattributed'})do
            local value=ledger[key]
            if type(value)~='number' or value~=value or value<0 or value%1~=0 then return nil end
            sum=sum+value
        end
        if sum==total then return ledger end
    end
    return nil
end
function M.draw_xp_sources(imgui,g)
    local daily=category_ledger(g.day.xp_by_kind,g.day.xp)
    local lifetime=category_ledger(g.xp_by_kind,g.xp)
    local width=Theme.available_width(imgui)
    local paired=width>=520
    local bar_width=paired and (width-12)/2 or -1
    local function bar(value,total,label)
        if type(imgui.ProgressBar)=='function'then
            imgui.ProgressBar(total>0 and math.max(0,math.min(1,value/total)) or 0,{bar_width,18},label)
        else wrap(imgui,Theme.colors.text,label)end
    end
    wrap(imgui,Theme.colors.accent,'XP BY SOURCE | Today: shared 100 XP cap | Lifetime: share of garden XP')
    for _,category in ipairs(categories)do
        local key,label=category[1],category[2]
        local day=daily and daily[key] or 0
        local life=lifetime and lifetime[key] or 0
        bar(day,100,string.format('%s today: %d / 100 XP',label,day))
        if paired then imgui.SameLine(0,12)end
        bar(life,g.xp,string.format('%s lifetime: %d / %d XP',label,life,g.xp))
    end
    wrap(imgui,Theme.colors.muted,string.format('Older / unattributed XP: today %d | lifetime %d',daily and daily.unattributed or g.day.xp,lifetime and lifetime.unattributed or g.xp))
end
local function date(t)return os.date('%m/%d %H:%M',t)end
local feed_windows=D.feed_windows
local function feed_state(p,value,window)
    if type(value)~='number' or value%1~=0 or value<0 or value>8 then return 'Unknown' end
    if value>0 and D.crystals[value] then return D.crystals[value]..' Crystal' end
    if type(p.stage)~='number' or p.stage%1~=0 or p.stage<0 or p.stage>11 then return 'Unknown' end
    if p.stage==0 then return 'Not planted' end
    if p.stage==window then return 'Awaiting crystal (window open)' end
    if p.stage<window then return 'Not fed yet' end
    return 'No crystal recorded (window passed)'
end
function M.feed_label(p)
    local windows=feed_windows[p.seed]
    if windows==1 then return 'Feed 1 of 1: '..feed_state(p,p.feed2,7) end
    if windows==2 then return 'Feed 1: '..feed_state(p,p.feed1,4)..' | Feed 2: '..feed_state(p,p.feed2,7) end
    return 'Feed history unknown'
end
local function text_size(imgui,text)
    if type(imgui.CalcTextSize)=='function' then
        local ok,x,y=pcall(imgui.CalcTextSize,text)
        if ok then
            if type(x)=='table' then y=x[2] or x.y;x=x[1] or x.x end
            if type(x)=='number' and x==x and x>=0 then return x,y end
        end
    end
    local font=type(imgui.GetFontSize)=='function' and imgui.GetFontSize() or 14
    if type(font)~='number' or font~=font or font<=0 then font=14 end
    return #text*font*.5,font
end
local function fitting_text(imgui,choices,width)
    for _,text in ipairs(choices)do if text_size(imgui,text)<=width then return text end end
    return ''
end
local function available_region(imgui)
    if type(imgui.GetContentRegionAvail)=='function' then
        local ok,x,y=pcall(imgui.GetContentRegionAvail)
        if ok then
            if type(x)=='table' then y=x[2] or x.y;x=x[1] or x.x end
            if type(x)=='number' and x==x and type(y)=='number' and y==y then
                return math.max(1,math.min(10000,x)),math.max(0,math.min(10000,y))
            end
        end
    end
    return Theme.available_width(imgui),400
end
function M.draw(imgui,ctx)
    local now=os.time();local g=G.ensure(ctx.config,now);local rows=G.pots(ctx.config,now)
    local Planner=require('garden_planner')
    if Planner.sync(ctx.config,rows) then ctx.save() end
    local xp_lines=M.xp_lines(ctx.config,g)
    -- Inventory is an ownership snapshot, not proof of a planted flowerpot.
    -- Existing planted-state records are maintained by the garden journal.
    local counts=ctx.counts
    local owned=0
    if counts then
        for id=216,221 do owned=owned+(tonumber(counts[id]) or 0) end
    end
    local observer=require('garden_chat_observer')
    local owner=ctx.garden_owner
    local scan=observer.scan_state(owner)
    -- Observed plants have stable journal identities. Loose inventory pots are
    -- placeholders only and are NEVER assigned observed seeds or XP.
    local tiles={}
    for _,p in ipairs(rows) do
        tiles[#tiles+1]={kind='observed',pot=p,label=safe_name(D.pots[p.id]),
            stage=G.status(ctx.config,p,now,ctx.garden_context)}
    end
    -- Ordered scan observations are provisional and never overwrite verified pots.
    local scanRows=scan and scan.records or {}
    -- Keep bag totals visible without pretending their order is a garden slot.
    for i=1,math.max(0,owned-#rows) do
        tiles[#tiles+1]={kind='inventory',label='Owned pot',stage='Unverified',scan=scanRows[i]}
    end
    -- Only this tile viewport is fixed; the details below have their own scroll.
    -- On very short/narrow windows its own overflow remains reachable.
    local width,height=available_region(imgui)
    local _,line_height=text_size(imgui,'XP')
    if type(line_height)~='number' or line_height~=line_height or line_height<=0 then
        line_height=type(imgui.GetFontSize)=='function' and imgui.GetFontSize() or 14
        if type(line_height)~='number' or line_height~=line_height or line_height<=0 then line_height=14 end
    end
    local desired_width=math.max(54,line_height*3.7) -- compact round flowerpot tokens
    local tile_height=math.max(48,line_height*3.3)
    local columns=math.max(1,math.min(5,math.floor((width-16+8)/(desired_width+8))))
    local tile_width=math.max(1,math.min(desired_width,(width-(columns-1)*8-16)/columns))
    tile_height=math.min(tile_height,tile_width) -- circular footprint
    local grid_height=math.min(math.max(tile_height,math.ceil(math.max(1,#tiles)/columns)*(tile_height+8)+8),math.max(1,height*.45))
    if height<4 then return end
    local grid_visible=imgui.BeginChild('GreenhouseTiles',{0,grid_height},0,0)
    if grid_visible~=false then
    if #tiles==0 then
        wrap(imgui,Theme.colors.muted,'No flowerpots discovered. Open storage or examine a plant to refresh observations.')
    else
        if M.selected>#tiles then M.selected=1 end
        for index,t in ipairs(tiles) do
            local pot=t.pot
            local status,due,stale
            if pot then
                status,due,stale=A.state(pot,now,G.live[D.key(pot)])
            else
                status,due,stale='unknown',false,false
            end
            local color=M.stage_colors[status] or M.stage_colors.unknown
            if status=='harvest' then
                local pulse=.5+.5*math.sin(os.clock()*3.2)
                color={.62+.25*pulse,.38+.18*pulse,.055+.045*pulse,1}
            end
            local selected=M.selected==index
            -- A transparent hit target keeps the entire pot clickable without a square tile.
            local x,y
            if type(imgui.GetCursorScreenPos)=='function' then x,y=imgui.GetCursorScreenPos() end
            if type(x)=='table' then y=x.y or x[2];x=x.x or x[1] end
            local draw=type(imgui.GetWindowDrawList)=='function' and imgui.GetWindowDrawList() or nil
            local can_draw=draw and type(draw.AddLine)=='function' and type(draw.AddText)=='function'
                and type(x)=='number' and x==x and math.abs(x)<math.huge
                and type(y)=='number' and y==y and math.abs(y)<math.huge
            if can_draw then
                for _,slot in ipairs({21,22,23}) do imgui.PushStyleColor(slot,{0,0,0,0}) end
                imgui.PushStyleColor(0,{0,0,0,0})
            else
                for _,slot in ipairs({21,22,23}) do imgui.PushStyleColor(slot,color) end
                imgui.PushStyleColor(0,{1,1,1,1})
            end
            local label=''
            if not can_draw then
                local icon=status=='unknown' and '?' or status=='harvest' and '*' or status=='wilt' and '!' or status=='empty' and '.' or '+'
                label=fitting_text(imgui,{string.format('%02d %s%s',index,icon,due and ' D' or ''),
                    string.format('%02d%s',index,due and 'D' or icon),tostring(index)},math.max(0,tile_width-16))
            end
            imgui.PushStyleVar(12,math.max(0,tile_height*.35)) -- FrameRounding (scalar)
            local clicked=imgui.Button(label..'##green_pot_'..index,{tile_width,tile_height})
            imgui.PopStyleVar()
            imgui.PopStyleColor(4)
            if clicked then M.selected=index end
            if can_draw then
                local function rgba(c,a)
                    return math.floor(c[1]*255)+math.floor(c[2]*255)*256+math.floor(c[3]*255)*65536+math.floor((a or 1)*255)*16777216
                end
                local function line(x1,y1,x2,y2,c,w)
                    draw:AddLine({x+x1*tile_width,y+y1*tile_height},{x+x2*tile_width,y+y2*tile_height},rgba(c),w or 2)
                end
                local rim={.92,.79,.58};local outline=selected and {1,.93,.65} or {.19,.15,.13}
                -- Wide flared rim, tapered clay body, flat foot: actual flowerpot silhouette.
                local segments={
                    {.20,.29,.80,.29},{.17,.29,.17,.40},{.17,.40,.83,.40},{.83,.40,.83,.29},
                    {.20,.29,.20,.22},{.20,.22,.80,.22},{.80,.22,.80,.29},
                    {.24,.41,.32,.83},{.32,.83,.68,.83},{.68,.83,.76,.41},
                    {.29,.86,.71,.86}}
                for _,v in ipairs(segments) do line(v[1],v[2],v[3],v[4],outline,5) end
                for _,v in ipairs(segments) do line(v[1],v[2],v[3],v[4],color,2.8) end
                line(.23,.34,.77,.34,rim,2)
                line(.36,.74,.64,.74,color,2)
                if status=='harvest' then
                    line(.43,.13,.50,.05,{1,.85,.24},2)
                    line(.50,.05,.57,.13,{1,.85,.24},2)
                elseif status=='growing' or status=='feedready' then
                    line(.50,.22,.50,.09,{.45,.84,.41},2)
                    line(.50,.15,.40,.10,{.45,.84,.41},2)
                    line(.50,.13,.60,.08,{.45,.84,.41},2)
                end
                local number=string.format('%02d',index)
                if type(draw.AddText)=='function' then
                    draw:AddText({x+tile_width*.34,y+tile_height*.52},rgba({1,1,1}),number)
                end
                if due then line(.76,.08,.87,.08,M.due_color,3) end
            end

            if imgui.IsItemHovered() then
                imgui.BeginTooltip()
                imgui.Text(t.label)
                status_text(imgui,t.stage,false)
                if due then imgui.Text('CHECK DUE: refresh server observation') end
                if stale then imgui.Text('Saved/stale observation; current stage unconfirmed') end
                if t.kind=='inventory' then imgui.Text('Inventory only; planting status unknown');if t.scan then imgui.Text('Order-assigned: '..(t.scan.condition or 'Unknown')) end end
                imgui.EndTooltip()
            end
            if index%columns~=0 and index<#tiles then imgui.SameLine() end
        end
    end
    end
    imgui.EndChild()
    -- One unwrapped line only; the full rank/accounting explanation is in Help.
    local _,remaining=available_region(imgui)
    if remaining>=line_height+4 then
        local strip=fitting_text(imgui,{
            string.format('XP %d/100 | Lifetime XP: %d | Care %d/20 | Plant %d/10',g.day.xp,g.xp,g.day.examines,g.day.plantings),
            string.format('XP %d/100 | Lifetime XP: %d',g.day.xp,g.xp),
            string.format('XP %d/100',g.day.xp),
            string.format('%d/100',g.day.xp),
        },width)
        if strip~='' then imgui.Text(strip) end
        _,remaining=available_region(imgui)
    end
    if remaining<=1 then return end
    local details_visible=imgui.BeginChild('GreenhouseDetails',{0,math.max(1,remaining-4)},0,0)
    if details_visible~=false then
        local selected=tiles[M.selected]
        if selected then
            imgui.Separator()
            wrap(imgui,Theme.colors.accent,string.format('POT %02d | %s',M.selected,selected.label))
            if selected.kind=='inventory' then
                wrap(imgui,Theme.colors.muted,'Owned flowerpot | No verified plant state')
                local q=selected.scan
                wrap(imgui,Theme.colors.muted,'Seed: '..(q and q.seed or 'Unknown')..' | Crystal: '..(q and q.crystal or 'Unknown')..' | Stage: '..(q and q.condition or 'Unknown'))
                if q then wrap(imgui,Theme.colors.muted,'Provisional: assigned by examine order, not verified slot') end
            else
                local p=selected.pot
                imgui.PushStyleColor(0,Theme.colors.text)
                status_text(imgui,D.location(p)..' | '..selected.stage,true)
                imgui.PopStyleColor()
                wrap(imgui,Theme.colors.text,'Seed: '..(D.seeds[p.seed] and D.seeds[p.seed][2] or 'Unknown'))
                local state,_,stale=A.state(p,now,G.live[D.key(p)])
                -- Only a confirmed empty state makes feeding details irrelevant.
                if state~='empty' then wrap(imgui,Theme.colors.muted,M.feed_label(p)) end
                wrap(imgui,Theme.colors.muted,'Last observed: '..(p.seen_at and date(p.seen_at) or 'unknown')..(stale and ' | SAVED / STALE: refresh in game' or ''))
                if not stale and imgui.IsItemHovered() then
                    imgui.BeginTooltip();imgui.Text('Observed this session');imgui.EndTooltip()
                end
                if p.stage>0 and p.stage<10 and not p.dried and p.next_at then
                    local delta=p.next_at-now
                    wrap(imgui,delta<=0 and M.due_color or Theme.colors.muted,delta<=0 and 'CHECK DUE | Awaiting server observation; stage unchanged' or ('Next server check: '..date(p.next_at)))
                end
            end
        end
    Planner.draw(imgui,ctx,selected and selected.pot or nil,rows)
    Planner.supply(imgui,ctx)
    imgui.Spacing();imgui.Separator();imgui.Spacing()
    M.draw_xp_sources(imgui,g)
    imgui.Spacing()
    -- No DefaultOpen flags: secondary details stay collapsed on first use.
    if imgui.SmallButton and imgui.SmallButton('Titles & themes##garden')then require('rank_unlocks_ui').open(ctx,0)end
    require('activity_goals_ui').draw(imgui,ctx,'garden_harvest')
    if imgui.CollapsingHeader('More garden goals')then
        local goals=require('activity_goals_ui')
        goals.draw(imgui,ctx,'garden_feed');goals.draw(imgui,ctx,'garden_examine')
    end
    if imgui.CollapsingHeader('Garden settings')then
        if imgui.Checkbox('Allow garden summary in MogJournal',g.show)then ctx.save()end
        if imgui.Checkbox('Pin garden summary in MogJournal',g.pin)then ctx.save()end
        if imgui.Checkbox('Grouped examine / feed reminders',g.attention_alerts)then ctx.save()end
        if imgui.Checkbox('Print gardening XP receipts in chat',g.alerts)then ctx.save()end
        if imgui.Checkbox('In-game next-check warnings: 1h / 30m / 5m',g.check_alerts)then ctx.save()end
    end
    if imgui.CollapsingHeader('Activity history##garden_history')then
        local owner=ctx.config.mog_rank and ctx.config.mog_rank.owner
        if M.history_config~=ctx.config or M.history_owner~=owner then M.history_config=ctx.config;M.history_owner=owner;M.history_page=1 end
        local pages=math.max(1,math.ceil(#g.receipts/8));M.history_page=math.max(1,math.min(M.history_page or 1,pages))
        if imgui.SmallButton('Newer##garden_history')then M.history_page=math.max(1,M.history_page-1)end
        imgui.SameLine();imgui.Text(M.history_page..' / '..pages);imgui.SameLine()
        if imgui.SmallButton('Older##garden_history')then M.history_page=math.min(pages,M.history_page+1)end
        if #g.receipts==0 then wrap(imgui,Theme.colors.muted,'No recorded activity')end
        for index=(M.history_page-1)*8+1,math.min(M.history_page*8,#g.receipts)do
            local r=g.receipts[index]
            wrap(imgui,r.xp>0 and Theme.colors.green or Theme.colors.muted,string.format('%s | %s | %s | +%d XP',date(r.at),D.location(r),r.kind,r.xp))
            local details=r.reason or ''
            if r.planted_at then details=details..' | Original planting: '..date(r.planted_at)..(r.history and ' | history credit' or '')end
            if r.item then details=details..' | '..(ctx.item_name and ctx.item_name(r.item) or ('Item #'..r.item))..' x'..(r.quantity or 1)end
            require('ui_help').tip(imgui,details)
        end
    end
    if imgui.CollapsingHeader('Diagnostics')then
        imgui.Spacing()
        wrap(imgui,Theme.colors.accent,'FLOWERPOT INVENTORY')
        if not counts or type(counts._locations)~='table' then
            wrap(imgui,Theme.colors.muted,'Inventory not loaded. Open a storage menu or wait for the next inventory scan.')
        else
            local total=0
            for id=216,221 do
                local n=tonumber(counts[id]) or 0
                if n>0 then
                    total=total+n
                    local bags={}
                    for _,bag in ipairs(require('inventory').bags)do
                        local qty=counts._locations[id] and counts._locations[id][bag[1]]
                        if qty and qty>0 then bags[#bags+1]=bag[2]..':'..qty end
                    end
                    wrap(imgui,Theme.colors.text,(D.pots[id] or ('Flowerpot #'..id))..' x'..n..' | '..table.concat(bags,' '))
                end
            end
            if total==0 then wrap(imgui,Theme.colors.muted,'No loose flowerpots found in readable bags. Placed furnishings may not appear here.')end
            wrap(imgui,Theme.colors.muted,'Owned pots are not necessarily planted. Growing plants appear above when their furnishing data is available.')
        end

        local observed=require('garden_chat_observer').current(ctx.garden_owner)
        if next(observed) then
            imgui.Spacing()
            wrap(imgui,Theme.colors.accent,'LATEST CHAT-OBSERVED PLANT | UNMATCHED')
            wrap(imgui,Theme.colors.text,'Seeds: '..(observed.seed or 'Unknown')..' | Crystal: '..(observed.crystal or 'Unknown'))
            wrap(imgui,Theme.colors.text,'Condition: '..(observed.condition or 'Unknown'))
            wrap(imgui,Theme.colors.muted,'Unmatched observation; not assigned to a pot and no examine XP awarded.')
        end
        imgui.Spacing();imgui.Separator();imgui.Spacing()
        wrap(imgui,Theme.colors.accent,'RECENT GARDEN MESSAGES | DIAGNOSTIC')
        wrap(imgui,Theme.colors.muted,'Chat observations only. No automatic XP or plant identity is inferred.')
        local observations=require('garden_chat_observer').rows(ctx.garden_owner)
        if #observations==0 then
            wrap(imgui,Theme.colors.muted,'No gardening messages observed this session.')
        else
            for j=#observations,math.max(1,#observations-9),-1 do
                local v=observations[j]
                wrap(imgui,Theme.colors.text,os.date('%H:%M:%S',v.at)..' | '..v.kind..' | '..v.text)
            end
        end
        imgui.Spacing();imgui.Separator();imgui.Spacing()
        wrap(imgui,Theme.colors.accent,'ORDERED GREENHOUSE SCAN | PROVISIONAL')
        wrap(imgui,Theme.colors.muted,'Examine pots in gardening-menu order. Each completed examination block fills the next provisional tile; repeated pots cannot be identified. No XP awarded by scan.')
        if not scan or not scan.active then
            if not owner then wrap(imgui,Theme.colors.muted,'Waiting for the live character to match loaded settings.')
            elseif imgui.Button('Start ordered scan') then observer.start_scan(owner,owned>0 and owned or 10) end
        else
            wrap(imgui,Theme.colors.text,string.format('Scanned: %d / %d | Next: Pot %02d',#scan.records,scan.max,math.min(#scan.records+1,scan.max)))
            if imgui.Button('Finish scan') then observer.stop_scan(owner,false) end
            imgui.SameLine()
            if imgui.Button('Cancel scan') then observer.stop_scan(owner,true) end
        end
        scan=observer.scan_state(owner)
        if scan then
            for idx,p in ipairs(scan.records) do
                wrap(imgui,Theme.colors.text,string.format('%02d | %s | %s | %s',idx,p.seed or 'Unknown seeds',p.crystal or 'Unknown crystal',p.condition or 'Unknown stage'))
            end
            if not scan.active then wrap(imgui,Theme.colors.muted,'Order-assigned only. Not verified inventory or furnishing slots. Session-only until identity is confirmed.') end
        end
        imgui.Spacing();imgui.Separator();imgui.Spacing()
        for _,entry in ipairs({{'empty','Empty'},{'growing','Growing'},{'feedready','Feed window'},{'harvest','Harvest'},{'wilt','Wilted'},{'unknown','Unknown'}})do wrap(imgui,M.stage_colors[entry[1]],entry[2])end
        wrap(imgui,M.due_color,'D = check due (purple text), a timer only. Stage colors use the last observation.')
    end
    if imgui.CollapsingHeader('Help')then
        wrap(imgui,Theme.colors.text,string.format('Today: %d / 20 care credits | %d / 10 planting credits',g.day.examines,g.day.plantings))
        for _,line in ipairs(xp_lines)do wrap(imgui,Theme.colors.muted,line)end
        wrap(imgui,Theme.colors.muted,'Tiles are display positions. Loose inventory pots do not prove planted state. The summary appears while pinned or a freshly observed plant can earn care XP.')
        wrap(imgui,Theme.colors.muted,'Grouped reminders use freshly observed stages and stay on when the journal summary is hidden. Next-check warnings use the last server next check, never a wilt deadline. Missed windows do not replay. Dates use your computer time zone; XP resets at midnight JST.')
        if imgui.CollapsingHeader('Gardening credit rules')then
            wrap(imgui,Theme.colors.text,'Care pays +2 XP for the first confirmed examine of each eligible pot, planting cycle and growth stage, up to 20 care credits per character per JP day and the shared 100 XP daily cap. Installed, growing, non-wilted plants in stages 2-9 are eligible. The game examined flag does not determine eligibility. Repeated examines and reloads do not repay that stage.')
            wrap(imgui,Theme.colors.text,'Planting pays 2 XP once per pot slot per JP day, with 10 planting credits total across both Safes. Replanting that slot gives no extra credit. Moving or replacing pots cannot raise the character limit. Uprooting gives 0 XP.')
            wrap(imgui,Theme.colors.text,'Each confirmed crystal feeding pays 5 XP; a mature harvest pays 10 XP after its result reaches Mog Safe. All garden rewards share a 100 XP daily cap, separate from gathering.')
            wrap(imgui,Theme.colors.muted,'Existing plants can earn planting XP once from their saved timestamp, capped against that original JP day. Recorded planting actions never repay. Past care and feed XP is not guessed. At the cap, plants and actions still record. Timers use the last server record and do not advance plants locally. Dates use your computer time zone. The last 80 receipts are saved.')
        end
    end
    end
    imgui.EndChild()
end
return M
