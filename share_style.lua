-- A bounded, cosmetic snapshot. Names and palettes always come from local tables.
local R=require('mog_rank')
local A=require('activity_ranks')
local T=require('tele_taxi')
local M={}
M.selections={auto=true,rank=true,taxi=true,combo=true,lead=true,echo=true,both=true,all=true}
M.themes={auto=true,rank=true,taxi=true,combo=true,lead=true,echo=true}
-- Wire IDs are stable; do not derive them from UI ordering.
M.tracks={[10]='nm',[11]='helm',[12]='mining',[13]='logging',[14]='harvesting',[15]='excavation',
    [16]='fishing',[17]='digging',[18]='chocobo',[19]='buyer',[20]='craft',[21]='collector',[23]='cycle',[24]='moogle',[25]='delivery',[26]='storage',[27]='decor',[28]='doors',[29]='boats',[30]='linkshell',[31]='say',[32]='partychat',[33]='shellchat',[34]='shout',[35]='yell',[36]='charm',[37]='tame',[38]='jug',[39]='petfood',[40]='release',[41]='ryan',[42]='moneybags',[43]='merchant',[44]='stockbuyer',[45]='supplier',[46]='bidder',[47]='parse',[48]='afterhours',
    [49]='delivery_send',[50]='delivery_receive',[51]='jobchange',[52]='joblevels',[53]='npc_talk',
    [54]='chocobo_pet',[55]='petting_zoo',[56]='rental_denied',[57]='charmed_death',[58]='npc_sell',
    [59]='zoning',[60]='zonevisitor',[61]='regionvisitor',[62]='trail_checks',[63]='trail_unique',
    [64]='dynamis_entries',[65]='dynamis_zones',[66]='airships',[67]='teleport_helper',[68]='warp_helper',
    [69]='teleport_receiver',[70]='warp_receiver',[71]='teleport_self',[72]='warp_self',
    [73]='synth_kitchen',[74]='synth_sushi',[75]='synth_craft:Cooking',[76]='synth_craft:Woodworking',
    [77]='synth_craft:Smithing',[78]='synth_craft:Goldsmithing',[79]='synth_craft:Clothcraft',
    [80]='synth_craft:Leathercraft',[81]='synth_craft:Bonecraft',[82]='synth_craft:Alchemy',[83]='synth_item:4303',
    [84]='garden_harvest',[85]='garden_feed',[86]='garden_examine',[87]='relic_completed_families'}
M.max_code=87
M.codes={};for id,key in pairs(M.tracks)do M.codes[key]=id end
-- Lookups must not register tracks: cold host imports/received cards cannot
-- change owner discovery or unread timing, or initialize the item catalog.
local function data(key)return A.data[key] or require('craft_cosmetics').fixed[key]end
local function int(n,lo,hi)return type(n)=='number' and n==n and n%1==0 and n>=lo and n<=hi end
local function valid(id,index,pair)
    local maximum
    if id==22 then
        maximum=type(pair)=='table' and require('activity_combo').max(M.tracks[pair.lead],M.tracks[pair.echo]) or 0
    else maximum=id==0 and 9 or id==1 and #T.tiers or (id==2 or id==3) and 1 or M.tracks[id] and data(M.tracks[id]) and #data(M.tracks[id]).titles or 0 end
    return int(index,1,maximum)
end
function M.pair_tier(p)
    local C=require('activity_combo');return math.min(C.tier(M.tracks[p.lead],p.lead_rank),C.tier(M.tracks[p.echo],p.echo_rank))
end
function M.validate(s)
    if type(s)~='table' or not int(s.level,1,75) or not int(s.title,0,M.max_code) or not int(s.theme,0,M.max_code)
        or not valid(s.title,s.rank,s.pair) or not valid(s.theme,s.palette,s.pair) or not int(s.flags,0,3) then return end
    if s.title==0 and s.rank~=R.tier(s.level) then return end
    local out={level=s.level,title=s.title,rank=s.rank,theme=s.theme,palette=s.palette,flags=s.flags}
    if s.pair~=nil then
        local p=s.pair
        if type(p)~='table' or not int(p.lead,10,M.max_code) or not M.tracks[p.lead] or not int(p.echo,10,M.max_code) or not M.tracks[p.echo] or p.lead==p.echo
            or not valid(p.lead,p.lead_rank) or not valid(p.echo,p.echo_rank)
            or not valid(p.lead,p.lead_palette) or not valid(p.echo,p.echo_palette) or not int(s.display,0,3)
            or not require('activity_combo').category(M.tracks[p.lead],M.tracks[p.echo])then return end
        if s.title==22 then
            if s.display==0 or s.rank~=M.pair_tier(p)then return end
        elseif s.display~=0 or s.theme~=22 then return end
        if s.theme==22 and s.palette~=1 then return end
        out.pair={lead=p.lead,lead_rank=p.lead_rank,lead_palette=p.lead_palette,echo=p.echo,echo_rank=p.echo_rank,echo_palette=p.echo_palette}
        out.display=s.display
    elseif s.title==22 or s.theme==22 or s.display~=nil then return end
    return out
end
function M.encode(s)
    s=M.validate(s);if not s then return end
    local fields={s.level,s.title,s.rank,s.theme,s.palette,s.flags}
    if s.pair then
        local p=s.pair
        for _,n in ipairs({s.display,p.lead,p.lead_rank,p.lead_palette,p.echo,p.echo_rank,p.echo_palette})do fields[#fields+1]=n end
    end
    return table.concat(fields,'_')
end
function M.decode(text)
    if type(text)~='string' or #text>40 then return end
    local base,display,lead,lr,lp,echo,er,ep=text:match('^(%d+_%d+_%d+_%d+_%d+_%d+)_(%d+)_(%d+)_(%d+)_(%d+)_(%d+)_(%d+)_(%d+)$')
    local l,t,r,c,p,f=(base or text):match('^(%d+)_(%d+)_(%d+)_(%d+)_(%d+)_(%d+)$')
    local s={level=tonumber(l),title=tonumber(t),rank=tonumber(r),theme=tonumber(c),palette=tonumber(p),flags=tonumber(f)}
    if base then s.display=tonumber(display);s.pair={lead=tonumber(lead),lead_rank=tonumber(lr),lead_palette=tonumber(lp),echo=tonumber(echo),echo_rank=tonumber(er),echo_palette=tonumber(ep)}end
    s=M.validate(s)
    if s and M.encode(s)==text then return s end
end
local function activity(c,key)
    local v=A.view(c,key);local palette=v.record.palette
    local index=v.record.title_index
    if not int(index,1,v.earned)then index=v.earned end
    return index,palette>0 and palette<=v.earned and palette or index,false
end
local function taxi(c)
    local v=T.view(c);local palette=v.record.palette[1]
    return v.index,palette>0 and palette<=v.earned and palette or v.index
end
function M.has_earned(c)
    if R.reward_tier(c)>0 or T.reward_tier(c)>0 then return true end
    for _,key in ipairs(A.visible(c))do if M.codes[key]then return true end end
    return false
end
local function earned_style(c,code,index,now)
    if code==0 then return index<=R.reward_tier(c)
    elseif code==1 then return index<=T.reward_tier(c)
    elseif M.tracks[code]then return index<=A.earned(c,M.tracks[code])end
    return code==22 or code==2 and R.gm_active(c,now)
end
function M.snapshot(c,selection,now,theme_selection,title_index,palette_index)
    local p=R.ensure(c);if type(p.owner)~='string' or p.owner=='' then return end
    local v=R.view(c,now)
    -- Public snapshots use stored, earned progression.
    v.level=R.level(p.xp);v.index=R.tier(v.level);v.override=false;v.testing=false
    local theme,palette,title,rank=0,v.index,0,v.index
    -- The unchanged wire format has no neutral reward. Use real earned evidence,
    -- or leave invitations unstyled until a shareable reward has been earned.
    if R.reward_tier(c)==0 then
        if T.reward_tier(c)>0 then theme,title=1,1;rank,palette=taxi(c)
        else
            local first
            for _,key in ipairs(A.visible(c))do if M.codes[key]then first=key;break end end
            if first then theme,title=M.codes[first],M.codes[first];rank,palette=activity(c,first)end
        end
    end
    local preview=false;local choice=p.theme[1]
    if choice>9 then choice=0 end
    v.mode=R.gm_active(c,now) and p.gm_auto[1] and choice==0 and 'gm' or 'rank'
    local a=A.ensure(c);local pair,display,pair_preview=nil,0,false
    if a.title_echo and M.codes[a.title_choice] and M.codes[a.title_echo]
        and require('activity_combo').category(a.title_choice,a.title_echo)then
        local lr,lp,lpreview=activity(c,a.title_choice);local er,ep,epreview=activity(c,a.title_echo)
        pair={lead=M.codes[a.title_choice],lead_rank=lr,lead_palette=lp,echo=M.codes[a.title_echo],echo_rank=er,echo_palette=ep}
        pair_preview=lpreview or epreview
    end
    if choice>=1 and choice<=R.reward_tier(c)then palette=choice end
    if v.mode=='gm' then theme,palette,title,rank=2,1,2,1
    else
        if p.taxi and p.taxi.theme and p.taxi.theme[1]then
            rank,palette=taxi(c);theme,title=1,1
        end
        local active=A.ensure(c).active
        if choice==0 and M.codes[active]then
            local is_preview;rank,palette,is_preview=activity(c,active);theme,title=M.codes[active],M.codes[active]
            preview=preview or is_preview
        elseif choice==0 and active=='combo' and pair then theme,palette=22,1
        end
    end
    if selection=='auto' and pair and v.mode=='rank'then selection='combo'end
    if (selection=='combo' or selection=='both' or selection=='all') and not pair then selection='lead'end
    if selection=='lead'then selection=a.title_choice or 'auto'
    elseif selection=='echo'then selection=a.title_echo or a.title_choice or 'auto'end
    if selection and A.data[selection] and (not M.codes[selection] or not A.available(c,selection))then return end
    if selection=='rank'then title,rank=0,v.index
    elseif selection=='taxi'then title,rank=1,taxi(c)
    elseif pair and (selection=='combo' or selection=='both' or selection=='all')then
        title,rank=22,M.pair_tier(pair);display=selection=='both' and 2 or selection=='all' and 3 or 1
        preview=preview or pair_preview
    elseif M.codes[selection] and A.available(c,selection)then
        local _,is_preview;rank,_,is_preview=activity(c,selection);title=M.codes[selection];preview=preview or is_preview
    end
    if theme_selection=='combo' and not pair then theme_selection='lead'end
    if theme_selection=='lead'then theme_selection=a.title_choice
    elseif theme_selection=='echo'then theme_selection=a.title_echo or a.title_choice end
    if theme_selection and A.data[theme_selection] and (not M.codes[theme_selection] or not A.available(c,theme_selection))then return end
    if theme_selection=='combo' and pair then theme,palette=22,1
    elseif theme_selection=='rank'then theme,palette=0,v.index
    elseif theme_selection=='taxi'then local _;_,palette=taxi(c);theme=1
    elseif M.codes[theme_selection] and A.available(c,theme_selection)then local _;_,palette=activity(c,theme_selection);theme=M.codes[theme_selection]end
    -- Exact invitation choices are independent of the journal's current title/theme.
    -- Old category-only preferences retain their existing snapshot behavior.
    if title_index~=nil then
        if selection=='taxi' and int(title_index,1,T.reward_tier(c))then rank=title_index
        elseif selection=='rank' and title_index==v.index then rank=title_index
        elseif M.codes[selection] and int(title_index,1,A.view(c,selection).earned)then rank=title_index
        else return end
    end
    if palette_index~=nil then
        if theme_selection=='rank' and int(palette_index,1,R.reward_tier(c))then palette=palette_index
        elseif theme_selection=='taxi' and int(palette_index,1,T.reward_tier(c))then palette=palette_index
        elseif M.codes[theme_selection] and int(palette_index,1,A.view(c,theme_selection).earned)then palette=palette_index
        else return end
    end
    if theme==22 then preview=preview or pair_preview end
    if not earned_style(c,title,rank,now) or not earned_style(c,theme,palette,now)then return end
    return M.validate{level=v.level,title=title,rank=rank,theme=theme,palette=palette,
        flags=(preview and 1 or 0)+(v.testing and 2 or 0),pair=(title==22 or theme==22) and pair or nil,
        display=(title==22 or theme==22) and display or nil}
end
-- Sender choice only: no peer capability is inferred, probed, or cached.
-- Project temporary outgoing values, never saved pins, editions, or counters.
local function legacy_max(code)
    if code==0 then return 9 elseif code==1 then return T.legacy_tier_count or 7
    elseif code==2 then return 1 elseif code==3 then return 0 end
    local d=M.tracks[code] and data(M.tracks[code])
    return d and (d.legacy_tier_count or #d.titles) or 0
end
function M.requires_update(s)
    s=M.validate(s);if not s then return false end
    if s.title~=22 and s.rank>legacy_max(s.title) or s.theme~=22 and s.palette>legacy_max(s.theme) then return true end
    local p=s.pair
    return p and (p.lead_rank>legacy_max(p.lead) or p.lead_palette>legacy_max(p.lead)
        or p.echo_rank>legacy_max(p.echo) or p.echo_palette>legacy_max(p.echo)) or false
end
function M.outgoing(c,s)
    s=M.validate(s)
    if not s or s.flags~=0 or s.title==3 or s.theme==3 then return end
    if c.share_legendary_exact==true or not M.requires_update(s) then return s end
    local function earned(code)
        if code==0 then return R.reward_tier(c) elseif code==1 then return T.reward_tier(c)
        elseif code==2 then return R.gm_active(c) and 1 or 0 end
        return M.tracks[code] and A.earned(c,M.tracks[code]) or 0
    end
    local function project(code,index)return math.min(index,legacy_max(code),earned(code))end
    local function fallback()
        local level=R.level(R.ensure(c).xp);local rank=R.tier(level)
        if R.reward_tier(c)>0 then return {level=level,title=0,rank=rank,theme=0,palette=rank,flags=0}end
        if T.reward_tier(c)>0 then local n=math.min(T.reward_tier(c),legacy_max(1));return {level=level,title=1,rank=n,theme=1,palette=n,flags=0}end
        for _,key in ipairs(A.visible(c))do
            local code=M.codes[key];local n=code and math.min(A.earned(c,key),legacy_max(code)) or 0
            if n>0 then return {level=level,title=code,rank=n,theme=code,palette=n,flags=0}end
        end
    end
    if s.pair then
        local p=s.pair
        for _,part in ipairs({'lead','echo'})do
            p[part..'_rank']=project(p[part],p[part..'_rank'])
            p[part..'_palette']=project(p[part],p[part..'_palette'])
            if p[part..'_rank']<1 or p[part..'_palette']<1 then return M.validate(fallback())end
        end
        if s.title==22 then s.rank=M.pair_tier(p)end
    end
    if s.title~=22 then s.rank=project(s.title,s.rank)end
    if s.theme~=22 then s.palette=project(s.theme,s.palette)end
    if s.rank<1 or s.palette<1 then return M.validate(fallback())end
    return M.validate(s)
end
function M.pair_view(s)
    if not s.pair then return end
    local function part(code,rank,palette)
        local key=M.tracks[code]
        return {key=key,index=rank,name=data(key).titles[rank],color=A.color(key,palette)}
    end
    local p=s.pair
    return require('activity_combo').view(part(p.lead,p.lead_rank,p.lead_palette),part(p.echo,p.echo_rank,p.echo_palette))
end
function M.view(s)
    s=M.validate(s);if not s then return end
    if s.flags~=0 or s.title==3 or s.theme==3 then
        local color=require('reward_eligibility').neutral
        return {label='PhoenixQuest',title='PhoenixQuest',index=0,color=color,mode='rank',merits=0,lines={},
            rank_label='PhoenixQuest',rank_color=color,detail=''}
    end
    local index,tier=R.tier(s.level);local title,color;local combo=M.pair_view(s);local lines={}
    local rank_name=s.level==1 and s.title~=0 and 'PhoenixQuest' or tier.name
    local rank_color=s.level==1 and s.title~=0 and require('reward_eligibility').neutral or tier.color
    if s.title==0 then title=tier.name
    elseif s.title==1 then title=T.tiers[s.rank].name
    elseif s.title==2 then title='GM Sentinel (cosmetic)'
    elseif s.title==3 then title='PhoenixQuest'
    elseif s.title==22 then
        title=combo.name
        if s.display~=2 then lines[#lines+1]={text=combo.category..' | '..combo.name,color=combo.color}end
        if s.display~=1 then
            lines[#lines+1]={text='Lead | '..combo.lead.name,color=combo.lead.color}
            lines[#lines+1]={text='Echo | '..combo.echo.name,color=combo.echo.color}
        end
    else title=data(M.tracks[s.title]).titles[s.rank]end
    if s.theme==0 then color=R.tiers[s.palette].color
    elseif s.theme==1 then color=T.tiers[s.palette].color
    elseif s.theme==2 then color={1,.28,.45,1}
    elseif s.theme==3 then color=require('reward_eligibility').neutral
    elseif s.theme==22 then color=combo.color
    else color=A.color(M.tracks[s.theme],s.palette)end
    local label=title..(s.title==0 and '' or ' | '..rank_name)..' Lv.'..s.level
    if s.title==22 then
        local text={};for _,line in ipairs(lines)do text[#text+1]=line.text end
        text[#text+1]=rank_name..' Lv.'..s.level;label=table.concat(text,'\n')
    end
    local rank_label=rank_name..' | Lv.'..s.level
    local detail={}
    if s.title==22 then for _,line in ipairs(lines)do detail[#detail+1]=line.text end
    elseif s.title~=0 then detail[1]=title end
    return {label=label,title=title,index=index,color=color,mode=s.title==2 and 'gm' or 'rank',merits=0,combo=combo,lines=lines,
        rank_label=rank_label,rank_color=rank_color,detail=table.concat(detail,'\n')}
end
return M
