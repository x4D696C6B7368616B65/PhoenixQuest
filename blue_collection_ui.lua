local B=require('blue_collection');local P=require('progression');local G=require('gear')
local R=require('mog_rank');local Theme=require('theme');local LearningHelp=require('blue_learning_help')
local M={search={''},view={0},range={0},page=1,page_size=12,hide_learned={false}}
local function wrap(i,c,t)i.PushStyleColor(0,c);i.TextWrapped(t);i.PopStyleColor()end
function M.draw(i,ctx)
    LearningHelp.draw(i,Theme.colors,'archive')
    if require('trophy_wall_ui').gate(i,ctx,'blue',M.selected)then return end
    local owner=ctx.config.mog_rank and ctx.config.mog_rank.owner
    if M.config~=ctx.config or M.owner~=owner then M.config=ctx.config;M.owner=owner;M.search={''};M.view={0};M.range={0};M.page=1;M.hide_learned={false} end
    local colors=Theme.colors;local accent=R.ensure(ctx.config).effects[1] and {.35,.73,1,1} or colors.text
    local sum=B.summary(ctx.config)
    i.TextColored(accent,'BLUE MAGIC ARCHIVE')
    wrap(i,colors.text,string.format('%d / %d spells collected',sum.confirmed,sum.total))
    if type(i.ProgressBar)=='function'then
        i.PushStyleColor(type(ImGuiCol_PlotHistogram)=='number' and ImGuiCol_PlotHistogram or 45,accent)
        i.ProgressBar(sum.confirmed/math.max(1,sum.total),{-1,12},'')
        i.PopStyleColor()
    end
    local badges={};for _,n in ipairs(B.milestones)do if sum.confirmed>=n then badges[#badges+1]='['..n..']' end end
    if #badges>0 then wrap(i,accent,'Milestones earned  '..table.concat(badges,'  '))end
    wrap(i,sum.next and colors.muted or accent,sum.next and string.format('Next milestone: %d spells (%d to go)',sum.next,sum.next-sum.confirmed) or '* COMPLETE COLLECTION *')
    if sum.noted>0 or sum.unknown>0 then wrap(i,colors.muted,string.format('%d personal notes | %d unconfirmed',sum.noted,sum.unknown))end
    if sum.missing>0 then wrap(i,colors.muted,string.format('%d not learned in the received spellbook',sum.missing))end
    i.Spacing();i.Separator();i.Spacing()
    if i.InputText('Search##blue_collection',M.search,100)then M.page=1 end
    require('ui_help').tip(i,'Find a spell by name or enemy family. Multiple words narrow the results.')
    if i.Combo('Show##blue_collection',M.view,'All spells\0Confirmed learned\0Missing (spellbook)\0Unknown / personal notes\0Pinned\0\0')then M.page=1 end
    if i.Combo('Casting levels##blue_collection',M.range,'All levels\0At my BLU level\0Next 10 levels\0\0')then M.page=1 end
    if i.Checkbox('Hide learned##blue_collection',M.hide_learned)then M.page=1 end
    require('ui_help').tip(i,'Hide confirmed learned spells only; personal notes and unknown spells remain. Other Show filters still apply.')
    local level=G.level(ctx.config,'BLU',ctx.core or AshitaCore)
    if M.range[1]>0 and not level then wrap(i,colors.muted,'BLU level unavailable; showing all casting levels.')end
    local trait_sample=require('blue_traits').sample(ctx)
    require('blue_traits_ui').index(i,ctx,colors,'archive',trait_sample)
    local rows=B.browse(ctx.config,M.search[1],M.view[1],M.range[1],level,{hide_learned=M.hide_learned[1],context=ctx})
    local pages=math.max(1,math.ceil(#rows/M.page_size));M.page=math.max(1,math.min(M.page,pages))
    wrap(i,colors.muted,string.format('%d spells | Page %d / %d',#rows,M.page,pages))
    if pages>1 then
        if i.SmallButton('Previous##blue_collection')then M.page=math.max(1,M.page-1)end
        i.SameLine();if i.SmallButton('Next##blue_collection')then M.page=math.min(pages,M.page+1)end
    end
    for n=(M.page-1)*M.page_size+1,math.min(#rows,M.page*M.page_size)do
        local entry=rows[n];local r,s=entry.item,entry.status
        local color=s.confirmed and accent or s.noted and colors.amber or colors.text
        i.PushStyleColor(0,color)
        local expanded=i.CollapsingHeader((s.confirmed and '* ' or s.tracked and '[PIN] ' or '')..r.name..' | Lv '..(require('blue_spell_list').level(r.jobs.BLU) or '?')..'##blue_trophy:'..r.id)
        i.PopStyleColor()
        wrap(i,s.confirmed and accent or colors.muted,s.label)
        if expanded then
            wrap(i,colors.text,require('blue_learning_sources').summary(r))
            require('blue_learning_sources_ui').draw(i,colors,r,'archive')
            wrap(i,colors.text,'Enemy families: '..table.concat(r.families or {},', '))
            wrap(i,colors.muted,string.format('Casting level %s | %d set points',tostring(require('blue_spell_list').level(r.jobs.BLU) or '?'),r.set_points or 0))
            require('blue_traits_ui').spell(i,ctx,colors,r,'archive',trait_sample)
            if s.first then wrap(i,colors.muted,'First recorded '..os.date('%Y-%m-%d',s.first))end
            if s.conflict then wrap(i,colors.amber,'Your note disagrees with the received spellbook; it does not count as collected.')end
            if not LearningHelp.is_generic_note(r.note) then wrap(i,colors.muted,r.note) end
            if not s.confirmed or s.tracked then
                if i.SmallButton((s.tracked and 'Unpin learning goal' or 'Pin to MogJournal')..'##blue_pin:'..r.id)then
                    if P.edit(ctx.config,r.id,'pin','BLU')then ctx.save()end
                end
            end
            if i.SmallButton('Open learning checklist##blue_goal:'..r.id)then
                require('progression_ui').open(ctx.config,r.id,'BLU')
                local ui=require('ui');ui.tab='Tasks';ui.task_view='Progress';ui.task_menu=false
            end
        end
        i.Spacing();i.Separator();i.Spacing()
    end
    if #rows==0 then wrap(i,colors.muted,'No matching spells. Try All spells or clear the search.')end
    if i.CollapsingHeader('About this collection##blue_collection_help')then
        wrap(i,colors.text,'Covers the 100 BLU spells in the current level-75 checklist. The full learned spellbook counts, including spells learned before installation. Currently set spells do not limit the collection.')
        wrap(i,colors.muted,'Confirmed records survive zoning and reloads. First recorded is the addon observation date, not the original learning date. A received spellbook takes precedence; unread data stays unconfirmed. Notes do not count as learned.')
        wrap(i,colors.muted,'Milestones are collection badges. This wing does not add item-collection XP. Pins and learning notes share the existing BLU checklist.')
    end
end
return M
