local R=require('mog_rank')
local Theme=require('theme')
local M={test_amount={250}}
local function wrapped(imgui,color,text)
    imgui.PushStyleColor(0,color);imgui.TextWrapped(text);imgui.PopStyleColor()
end
local function label(v,authorized)
    local title=v.mode=='gm' and (v.gm and 'GM SENTINEL' or 'GM SENTINEL [PREVIEW]') or v.mode=='author' and ('ASCENDANT | '..v.tier) or v.tier
    return title..'  Lv.'..v.level..(v.merits>0 and ('  * Merit '..v.merits) or '')..(authorized and (v.testing and ' [XP TEST]' or v.override and ' [PREVIEW]' or '') or '')
end
local function bar(imgui,v,color,height)
    if type(imgui.ProgressBar)~='function'then return end
    imgui.PushStyleColor(45,color)
    imgui.ProgressBar(v.fraction,{-1,height or 12},'');imgui.PopStyleColor()
end
function M.header(imgui,ctx,aligned)
    local p=R.ensure(ctx.config);local taxi=require('tele_taxi').view(ctx.config)
    local show_taxi=taxi.record.show[1] and taxi.record.rides>0
    local A=require('activity_ranks');local title=A.journal_title(ctx.config)
    if not p.show[1] and not show_taxi and not title then return end
    local v=R.view(ctx.config);local color=p.effects[1] and v.color or Theme.colors.muted
    if p.show[1]then
    if p.effects[1] and v.mode=='rank' and v.index==9 and require('rank_badge').draw(imgui,v,24)then imgui.SameLine()end
    aligned(p.effects[1] and (v.reward_index>0 and R.tiers[v.index].color or require('reward_eligibility').neutral) or Theme.colors.muted,label(v,R.author(ctx.config)))
    -- A single permanently reserved notification row keeps the journal height stable.
    -- Unlocks take priority over XP, without adding another line to the layout.
    local message, message_color = ' ', Theme.colors.muted
    local unlock=require('rank_unlocks').notice(ctx.config)
    if unlock then
        if unlock:find('title and theme',1,true) then
            message='★ Title + Theme unlocked'
        elseif unlock:find('title',1,true) then
            message='★ Title unlocked'
        else
            message='✦ Theme unlocked'
        end
        message_color=Theme.colors.accent
    else
        local recent=p.last_award
        local elapsed=recent and (os.time()-(recent.at or 0)) or -1
        if recent and type(recent.xp)=='number' and recent.xp>0 and elapsed>=0 and elapsed<3 then
            local kind=recent.kind or 'activity'
            local palette={craft=Theme.colors.amber,quest=Theme.colors.green,mission=Theme.colors.green,
                step=Theme.colors.helper,travel=Theme.colors.accent,life=Theme.colors.optional,
                garden=Theme.colors.green,gather=Theme.colors.green,dig=Theme.colors.amber,
                nm=Theme.colors.honor,trophy=Theme.colors.honor,collection=Theme.colors.optional,
                combat=Theme.colors.amber,job=Theme.colors.accent}
            message_color=palette[kind] or Theme.colors.accent
            message=string.format('+%d XP',recent.xp)
        end
    end
    aligned(message_color,message)
    bar(imgui,v,color,5)
    if v.combo>0 then aligned(Theme.colors.muted,string.format('HELP COMBO x%.2f | %d steps today',v.multiplier,v.combo))end
    end
    if show_taxi then
        aligned(p.effects[1] and taxi.color or Theme.colors.muted,'TELETAXI | '..taxi.name)
    end
    if title then
        if title.combo then
            if title.mode~=2 then aligned(p.effects[1] and title.color or Theme.colors.muted,title.category:upper()..' | '..title.name..(title.preview and ' [PREVIEW]' or ''))end
            if title.mode~=1 then
                for _,part in ipairs({title.lead,title.echo})do
                    aligned(p.effects[1] and part.color or Theme.colors.muted,part.name..(part.preview and ' [PREVIEW]' or ''))
                end
            end
        else
            local line=title.key=='ryan' and (title.name..' | Form '..title.index) or (A.data[title.key].name:upper()..' | '..title.name)
            aligned(p.effects[1] and title.color or Theme.colors.muted,line..(title.preview and ' [PREVIEW]' or ''))
        end
    end
    if title and (title.key=='linkshell' or title.combo and (title.lead.key=='linkshell' or title.echo.key=='linkshell'))then
        local J=require('life_journal');local shell,id=J.selected(ctx.config)
        if shell then aligned(Theme.colors.muted,shell.name..' | '..J.data.time(shell.seconds)..' equipped'..(J.owner==p.owner and J.live[id] and '' or ' | paused'))end
    end
    local boost=require('rank_boost').active(ctx.config)
    if boost.factor>1 then aligned(color,string.format('XP BONUS x%.2f | %s',boost.factor,require('rank_boost').time(boost.remaining)))end
    local note=v.notice;local age=note and os.time()-(note.at or 0)
    if p.show[1] and p.effects[1] and age and age>=0 and age<12 then
        aligned(color,note.imported and 'History credited to your rank' or note.merits>0 and ('* MERIT '..note.merits..' EARNED *') or ('* RANK UP! LEVEL '..note.level..' *'))
    end
    local celebration=require('rank_celebration').effect(ctx.config)
    if celebration and (celebration.special or not note or not age or age>=12)then
        aligned(celebration.color,'* '..celebration.event.title..' *')
    end
    imgui.Spacing()
end
function M.settings(imgui,ctx)
    local p=R.ensure(ctx.config)
    if imgui.Checkbox('Show PhoenixQuest rank in MogJournal',p.show)then ctx.save()end
    if imgui.Checkbox('Rank highlights',p.effects)then ctx.save()end
    require('ui_help').tip(imgui,'Turn rank colors, highlighted window borders and celebrations off while keeping level, XP and merits. Quest and helper colors keep their normal meaning.')
    local Party=require('progress_celebration');Party.ensure(ctx.config)
    if imgui.Checkbox('Progress celebration colors',p.progress_party)then Party.cancel(ctx.config);ctx.save()end
    require('ui_help').tip(imgui,'A smooth four-second journal accent color rotation for rank, job level and skill gains, including fractional crafting gains. Higher Help Combo makes colors richer and faster; capped, with a four-second rest. No extra combat chat.')
    if imgui.Checkbox('Reduced motion (no progress color rotation)',p.reduced_motion)then Party.cancel(ctx.config);ctx.save()end
    M.edge_settings(imgui,ctx)
end
function M.edge_settings(imgui,ctx)
    local p=R.ensure(ctx.config)
    if imgui.Checkbox('Rank borders on windows and cards',p.border)then ctx.save()end
    require('ui_help').tip(imgui,'Use your active rank or theme color around MogJournal and the main window. Invitation cards keep the sender color. Independent of the rank title switch.')
    if imgui.Checkbox('Rank glow',p.glow)then ctx.save()end
    require('ui_help').tip(imgui,'Soft glow on journal/card borders and rank emblems, with a subtle edge shadow on other windows. Turn this off for crisp borders. Rank highlights disables both effects.')
end
function M.draw(imgui,ctx)
    local p=R.ensure(ctx.config);local v=R.view(ctx.config);local color=p.effects[1] and v.color or Theme.colors.text
    if p.effects[1] and require('rank_badge').draw(imgui,v,36)then imgui.SameLine()end
    imgui.TextColored(color,label(v,R.author(ctx.config)))
    bar(imgui,v,color,14)
    wrapped(imgui,Theme.colors.muted,string.format('%d total XP | %d to %s',v.xp,v.remaining,v.earned<75 and ('level '..(v.earned+1)) or ('merit '..(v.merits+1))))
    if R.author(ctx.config) and v.testing then
        wrapped(imgui,Theme.colors.honor,'XP TEST | Earned '..v.real_xp..' XP stays untouched.')
        if v.notice and os.time()-v.notice.at<10 then wrapped(imgui,color,v.notice.merits>0 and ('* TEST MERIT '..v.notice.merits..' *') or ('* TEST RANK UP! LEVEL '..v.notice.level..' *'))end
    end
    wrapped(imgui,Theme.colors.accent,string.format('Today %d XP   |   This week %d XP',v.day,v.week))
    wrapped(imgui,Theme.colors.muted,'Activity XP excludes imported history. Daily reset: midnight JST (15:00 UTC).')
    imgui.Separator()
    imgui.TextColored(color,string.format('Helper combo x%.2f | %d steps today',v.multiplier,v.combo))
    local B=require('rank_boost');local boost=B.active(ctx.config)
    wrapped(imgui,color,boost.factor>1 and string.format('Active bonus x%.2f | %s | %s',boost.factor,boost.source,B.time(boost.remaining)..(boost.paused and ' | paused' or '')) or 'No carried XP bonus yet.')
    if boost.pending then wrapped(imgui,Theme.colors.amber,'Open /rmap to resolve your nation Signet duration. A one-hour timer is used until it is known.')end
    wrapped(imgui,Theme.colors.muted,'Today: '..R.period(ctx.config).completions..' new quest / mission completions.')
    if imgui.CollapsingHeader('Combos and carry timers')then
        wrapped(imgui,Theme.colors.text,'Help with 3 / 6 / 10 / 15 / 20 different steps today to reach x1.25 / x1.50 / x1.75 / x2.00 / x2.50. The earned bonus carries into other completions; only the strongest normal bonus applies.')
        wrapped(imgui,Theme.colors.muted,'Rechecks and sender-prechecked steps do not build the combo. A finished helper run pays once per objective and recipient in 24 hours. Helper step credit is once per objective step each day.')
        wrapped(imgui,Theme.colors.text,'Quest / mission streak: 2 / 3 / 5 / 8 / 12 new completions today build x1.05 / x1.10 / x1.15 / x1.20 / x1.25. Imported history does not build a streak.')
        wrapped(imgui,Theme.colors.muted,'Both use carry tiers of 10 min, 30 min, 1 hour, half Signet, full Signet. Earned timers pause offline and survive the JP-midnight counter reset. Normal bonuses refresh without adding together. Eligible new awards receive the current bonus; earlier awards never change. Fixed base XP and bonus XP are recorded separately.')
    end
    imgui.Separator()
    local stats=p.stats
    wrapped(imgui,Theme.colors.text,string.format('%d quests | %d missions | %d helper runs\n%d events | %d seasonal rewards',stats.quest,stats.mission,stats.help,stats.event,stats.reward))
    if imgui.CollapsingHeader('XP values and merits')then
        wrapped(imgui,Theme.colors.text,'Fixed completion totals: Routine 75, Standard 150, Challenging 300, Major 500, Epic 750 XP. Personal checkpoints pay part of that total early; completion pays the remainder.')
        wrapped(imgui,Theme.colors.muted,'Ratings reflect the authored route and are PhoenixQuest balance choices. Unrated quests use 150 XP. Historical completions get the same fixed total, once. Optional skipped missions receive no credit.')
        wrapped(imgui,Theme.colors.text,'Seasonal checklist: +250 XP. Each recorded seasonal reward: +25 XP, or +50 for a mapped upgrade. Saved reward records count once; carrying an item alone does not award reward XP. ENM reward collected: +250 XP, subject to the saved cooldown (at least 24 hours).')
        wrapped(imgui,Theme.colors.text,'Level 75 needs 34,410 XP. Every additional 2,500 XP earns a merit. Your level stays 75; merit numbers continue climbing. Merits and rank are PhoenixQuest cosmetics.')
        wrapped(imgui,Theme.colors.muted,'Daily activity resets at midnight JST; weeks start Monday JST. Friendly comparisons, not a verified leaderboard.')
    end
    if p.last_award and os.time()-p.last_award.at<60 then wrapped(imgui,color,string.format('Last award: %d base + %d bonus = %d XP',p.last_award.base or p.last_award.xp,p.last_award.bonus or 0,p.last_award.xp))end
    wrapped(imgui,Theme.colors.muted,'Activity titles / themes: /pq activities | Hunts: /pq nms | Collection: /pq trophies')
    imgui.Separator();M.settings(imgui,ctx)
    if imgui.Checkbox('Use GM theme when visible GM mode is detected',p.gm_auto)then ctx.save()end
    wrapped(imgui,Theme.colors.muted,v.gm and 'Own visible GM flag observed.' or 'GM display flag not observed. Hidden GM status cannot be verified.')
    if imgui.CollapsingHeader('Rank ladder and colors')then
        local active=not(p.activities and p.activities.active) and not(p.taxi and p.taxi.theme and p.taxi.theme[1])
        if require('rank_color_actions').draw(imgui,R.reward_tier(ctx.config)>0 and 'Follow rank color' or 'Use default colors','rank_auto',active and p.theme[1]==0)then R.set_theme(ctx.config,0);ctx.save()end
        for i,tier in ipairs(R.tiers)do
            local unlocked=i<=R.reward_tier(ctx.config)
            if unlocked then imgui.TextColored(p.effects[1] and tier.color or Theme.colors.muted,string.format('Lv.%d  %s',tier.level,tier.name)) end
            if unlocked then if require('rank_color_actions').draw(imgui,'Use color','rank_'..i,active and p.theme[1]==i)then R.set_theme(ctx.config,i);ctx.save()end end
        end
    end
    if R.author(ctx.config)then
        imgui.Separator();imgui.TextColored(Theme.colors.honor,'ASCENDANT FORGE')
        if imgui.Button('Quick demo / function tests')then local d=require('demo_showcase');d.panel=true;d.private_panel=true end
        wrapped(imgui,Theme.colors.muted,'Preview controls preserve earned XP, merits and activity totals. No server privileges are granted.')
        local testing={v.testing==true}
        if imgui.Checkbox('XP test mode',testing)then if testing[1]then R.start_test(ctx.config)else R.stop_test(ctx.config)end end
        if R.test_active(ctx.config)then
            if imgui.InputInt('Test XP amount',M.test_amount)then M.test_amount[1]=math.max(1,math.min(1000000,math.floor(tonumber(M.test_amount[1]) or 250)))end
            if imgui.Button('Add test XP')then R.add_test_xp(ctx.config,M.test_amount[1])end
            imgui.SameLine();if imgui.Button('+1,000 XP')then R.add_test_xp(ctx.config,1000)end
            if imgui.Button('Next level / merit')then R.add_test_xp(ctx.config,R.view(ctx.config).remaining)end
            imgui.SameLine();if imgui.Button('Reset test to zero')then R.reset_test(ctx.config)end
            wrapped(imgui,Theme.colors.muted,'Watch the rank bar and MogJournal change. Test XP disappears when this mode ends or the addon reloads. Activity counters stay real; automatic rank colors show tier changes best.')
            if imgui.Button('Automatic test colors')then R.set_theme(ctx.config,0);if p.taxi and p.taxi.theme then p.taxi.theme[1]=false end;ctx.save()end
        else
        local level={v.level}
        if imgui.SliderInt('Display level',level,1,75)then R.set_level(ctx.config,level[1]);ctx.save()end
        if imgui.Button('Max display rank')then R.set_level(ctx.config,75);ctx.save()end
        imgui.SameLine();if imgui.Button('Use earned rank')then p.override=nil;ctx.save()end
        end
        if imgui.Button('Crimson glow preview')then R.set_theme(ctx.config,10)end
        if R.preview_active(ctx.config)then
            imgui.SameLine();if imgui.Button('End color preview')then R.end_preview(ctx.config)end
            wrapped(imgui,Theme.colors.muted,'Temporary color preview. Ends on reload; your selected palette stays saved.')
        end
        imgui.SameLine();if imgui.Button('Ascendant Nova')then R.set_theme(ctx.config,11);ctx.save()end
        if imgui.Button('Seal Ascendant Forge')then R.lock(ctx.config);ctx.save()end
    end
end
return M
