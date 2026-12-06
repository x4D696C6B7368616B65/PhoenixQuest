-- Presentation only. Boats retain life_journal's canonical counts and credits;
-- airships retain travel_roles. No observation, payout or second ledger here.
local A=require('activity_ranks');local R=require('mog_rank');local Theme=require('theme')
local Layout=require('task_menu_ui');local XP=require('activity_xp_ui')
local M={views=setmetatable({},{__mode='k'}),keys={'zoning','zonevisitor','regionvisitor','boats','airships'}}
local labels={zoning='Arrivals',zonevisitor='Unique zones',regionvisitor='Known regions',boats='Boat rides',airships='Air Traveler'}
local function width(v)
    if type(v)=='number'then return v end
    local ok,n=pcall(function()return v.x or v[1]end);return ok and n or 0
end
local function text(i,color,value,w)
    i.PushStyleColor(0,color);i.TextWrapped((Layout.wrap(i,tostring(value),math.max(1,w))));i.PopStyleColor()
end
local function action(i,label,id,w)
    local style=type(i.GetStyle)=='function' and i.GetStyle()
    local pad=style and width(style.FramePadding) or 8
    local shown=Layout.wrap(i,label,math.max(1,w-pad*2))
    return i.SmallButton(shown..'###'..id)
end
function M.state(c)
    local owner=R.ensure(c).owner;local s=M.views[c]
    if not s or s.owner~=owner then s={owner=owner,titles=false,help=false,selected={0}};M.views[c]=s end
    return s
end
local function card(i,ctx,key,w)
    local c=Theme.colors;local v=A.view(ctx.config,key)
    local count=v.count
    if key=='boats'then count=require('life_journal').ensure(ctx.config).counts.boats
    elseif key=='airships'then count=require('travel_roles').ensure(ctx.config).tracks.airships.casts end
    text(i,c.accent,labels[key]..' | '..count,w)
    -- Summaries use earned labels only.
    local index=v.index>0 and v.index<=v.earned and not v.preview and v.index or v.earned
    text(i,c.text,index>0 and A.data[key].titles[index] or 'No title earned yet',w)
    if v.earned>0 and type(i.ProgressBar)=='function'then
        i.ProgressBar(math.max(0,math.min(1,v.fraction)),{w,5},'')
    end
    if key=='boats' or key=='airships'then
        text(i,c.muted,v.count..(v.count==1 and ' rank credit' or ' rank credits'),w)
    end
    if key=='boats'then
        local p=require('life_journal').pirate_counts(ctx.config)
        local total=p['227']+p['228']
        text(i,c.accent,'Pirate encounters | '..total,w)
        text(i,c.muted,'Mhaura to Selbina: '..p['227']..' | Selbina to Mhaura: '..p['228'],w)
    end
    if key=='zoning' or key=='boats' or key=='airships'then
        local value=require('activity_xp').view(ctx.config,key)
        text(i,c.muted,XP.format(value),w)
    end
end
local function row(i,ctx,keys,w,minimum)
    local gap=12;local columns=math.max(1,math.min(#keys,math.floor((w+gap)/(minimum+gap))))
    -- Keep each row balanced: a narrow view stacks rather than leaving an orphan.
    if columns<#keys then columns=1 end
    local cw=math.max(1,(w-gap*(columns-1))/columns)
    for n,key in ipairs(keys)do
        if n>1 then if columns>1 then i.SameLine(0,gap)else i.Spacing()end end
        i.BeginGroup();card(i,ctx,key,cw);i.Dummy({cw,0});i.EndGroup()
    end
end
function M.draw(i,ctx)
    local s=M.state(ctx.config);local w=Layout.region(i,500);local font=Layout.font(i);local c=Theme.colors
    row(i,ctx,{'zoning','zonevisitor','regionvisitor'},w,font*11)
    i.Separator()
    row(i,ctx,{'boats','airships'},w,font*15)
    i.Spacing()
    if action(i,'Titles & colors','travel_stats_titles',w)then s.titles=not s.titles end
    if s.titles then
        text(i,c.muted,'Track',w);if i.SetNextItemWidth then i.SetNextItemWidth(-1)end
        i.Combo('##travel_stats_track',s.selected,'Travel arrivals\0Unique zones\0Known regions\0Boat rides\0Air Traveler\0\0')
        local key=M.keys[s.selected[1]+1] or 'zoning'
        i.PushID('travel_stats:'..key)
        if A.available(ctx.config,key)then require('activity_ranks_ui').draw(i,ctx,key)
        else text(i,c.muted,'No earned rewards yet.',w)end
        i.PopID()
    end
    if action(i,'Travel help','travel_stats_help',w)then s.help=not s.help end
    if s.help then
        local h=require('zone_history').status(ctx.config)
        text(i,c.muted,h.awaiting and (h.recorded and 'Saved zone history; awaiting sync.' or 'Awaiting zone-history sync.') or 'Zone history synced.',w)
        text(i,c.muted,'Boat rides count observed departure-port boardings. Airships count after two ready observations in the vessel zone. Loading while already aboard, disembarking and journey time add no boarding.',w)
        text(i,c.muted,'Pirate encounters count once per observed Selbina–Mhaura boarding in either direction when the boarding party appears. A regular crossing, boarding alone, or a reload does not count. New observations only.',w)
        text(i,c.muted,'Boats and airships each earn +5 XP per qualifying boarding, up to 20/day each within the shared life allowance of 50/day. Other everyday activities use that same allowance. Rank credits continue after the XP cap.',w)
        text(i,c.muted,'Arrivals earn +1 XP, up to 20/day, separately from boarding XP. Login and reload add no arrival. Daily XP resets at midnight JST.',w)
        text(i,c.muted,'Unique zones and known regions can include saved server history; they add no historical XP or travel unlock. History refreshes on ordinary login or zoning. Unknown region mappings add no region credit.',w)
        text(i,c.muted,'Counts reflect observed boardings, not completed journeys or ticket payment. Earlier XP without per-activity attribution is not guessed.',w)
    end
    i.Separator()
end
return M
