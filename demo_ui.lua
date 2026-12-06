local D=require('demo_showcase');local R=require('mog_rank');local Theme=require('theme')
local M={}
local function text(i,color,s)i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor()end
local function private_controls(i,s)
    local c=s.config
    text(i,Theme.colors.honor,'ASCENDANT FORGE | LOCAL TEST')
    if i.Button('+1,000 test XP')then R.start_test(c);R.add_test_xp(c,1000)end
    i.SameLine();if i.Button('Reset test XP')then R.start_test(c);R.reset_test(c)end
    if i.Button('Max display rank')then R.stop_test(c);R.set_level(c,75)end
    if i.Button('Crimson preview')then R.set_theme(c,10)end
    i.SameLine();if i.Button('Ascendant Nova')then R.set_theme(c,11)end
    if i.Button('Preview Cinder oath')then require('invite_sound').play(c,5,os.time())end
    text(i,Theme.colors.muted,'These controls affect only this temporary profile.')
end
function M.showcase(i,realctx)
    if not D.live then return false end
    local ok=D.scope(function(s)
        if not D.update(realctx.config)then return end
        local ctx=D.context(realctx);local scope=Theme.push(i,s.config)
        i.SetNextWindowSize({s.feature and 560 or 340,0});if i.SetNextWindowPos then i.SetNextWindowPos({s.feature and 32 or 440,28},4)end
        local open={true}
        if i.Begin('PhoenixQuest showcase##pq_demo_caption',open,2+32+64+4096+8192)then
            text(i,Theme.colors.accent,s.label)
            text(i,Theme.colors.muted,s.finished and 'Demo complete' or string.format('LOCAL DEMO | %.1f / %.1f s',s.elapsed or 0,s.total))
        end;i.End();Theme.pop(i,scope)
        if not open[1]then D.stop();return end
        if s.mode~='private'then
            if not require('demo_public').draw(i,ctx,s)then D.stop()end
            return
        end
        if s.feature and not require('demo_features').draw(i,ctx,s)then D.stop();return end
        require('tracker_ui').draw(ctx)
        if not s.feature then require('invite_notifications_ui').draw(i,ctx)end
        if s.review then
            i.SetNextWindowSize({360,0});if i.SetNextWindowPos then i.SetNextWindowPos({32,410},4)end
            local review={true};local style=Theme.push(i,s.config)
            if i.Begin('Demo inbox##pq_demo_inbox',review,2+32+64+4096+8192)then
                for _,g in ipairs(require('quest_share').groups(s.config))do
                    local target=require('share_targets').get(g.key)
                    text(i,Theme.colors.accent,target.title..' | '..#g.records..' inviter(s)')
                    for _,r in ipairs(g.records)do text(i,Theme.colors.text,r.sender)end
                    if i.Button('Dismiss test##'..g.id)then require('invite_notifications').dismiss(s.config,g)end
                end
            end;i.End();Theme.pop(i,style);s.review=review[1]
        end
        if s.mode=='private' and s.frame and s.frame.kind=='controls' and not D.panel then
            i.SetNextWindowSize({360,0});if i.SetNextWindowPos then i.SetNextWindowPos({32,410},4)end
            local style=Theme.push(i,s.config)
            if i.Begin('Forge rehearsal##pq_demo_private',{true},2+32+64+4096+8192)then private_controls(i,s)end
            i.End();Theme.pop(i,style)
        end
    end)
    return ok
end
function M.panel(i,ctx)
    if not D.panel then return end
    local private=D.private_panel and R.author(ctx.config)
    if D.live and D.live.mode~='private'then private=false end
    local mode=private and 'private' or D.panel_mode=='gm' and 'gm' or 'public'
    local scope=Theme.push(i,ctx.config);i.SetNextWindowSize({380,0})
    if i.SetNextWindowPos then i.SetNextWindowPos({32,28},4)end
    local open={true}
    if i.Begin(private and 'Ascendant demo console##pq_demo_controls' or 'PhoenixQuest demo controls##pq_demo_controls',open,2+32+64+4096+8192)then
        if D.error then text(i,Theme.colors.amber,D.error)end
        text(i,Theme.colors.accent,mode=='private' and 'Private showcase' or mode=='gm' and 'GM showcase' or 'Public showcase')
        if private then
            text(i,Theme.colors.text,'Seconds per title')
            if i.SliderFloat then i.SliderFloat('##pq_demo_speed',D.speed,.15,.50,'%.2f')end
        end
        local _,seconds,interval=D.plan(mode,D.speed[1],ctx.config)
        text(i,Theme.colors.muted,private and string.format('%.1fs total | %.2fs per title | 3s lead-in',seconds,interval) or string.format('%.1fs generic sample tour | 3s lead-in',seconds))
        if i.Checkbox('Hide controls while recording',D.clean)then end
        if private and i.Checkbox('Play local test sounds',D.sound)then end
        text(i,Theme.colors.muted,private and 'Test sounds follow your mute choices. Stop restores your normal UI.' or 'Finish holds the last sample. Stop restores your normal UI.')
        if i.Button('Play showcase')then D.start(ctx.config,mode,D.speed[1])end
        if D.live then i.SameLine();if i.Button(D.live.paused and 'Resume' or 'Pause')then D.pause()end end
        if i.Button('Tasks / travel / gear tour')then D.start_features(ctx.config,'features',nil,mode)end
        if i.CollapsingHeader('Individual feature tours')then
            for n,section in ipairs({'tasks','travel','gear','progress'})do
                if n>1 then i.SameLine()end
                if i.Button(section:sub(1,1):upper()..section:sub(2)..'##demo_section')then D.start_features(ctx.config,section,nil,mode)end
            end
        end
        if D.live then
            if i.Button('Stop / restore')then D.stop()end
            i.SameLine();if i.Button('Hide controls')then D.panel=false end
        end
        i.Separator();text(i,Theme.colors.accent,private and 'QUICK FUNCTION TESTS' or 'PREVIEW SAMPLES')
        local samples=private and {{'Single invite','invite'},{'Five inviters','group'},{'Quest / mission / recipe queue','mixed'},
            {'Rank-up','rankup'},{'Level 75 merit','merit'},{'Bonus x2.50','boost'}} or
            {{'Sample invitation','invite'},{'Sample group invitation','group'},{'Sample activity queue','mixed'},
            {'Sample progress','rankup'},{'Sample milestone','merit'},{'Sample helper bonus','boost'}}
        for _,test in ipairs(samples)do
            if i.Button(test[1])then if D.test(ctx.config,mode,test[2])then D.panel=false end end
        end
        if private then
            if i.Button('Open Forge rehearsal')then if D.test(ctx.config,'private','controls')then D.panel=false end end
            if i.Button('Public recording')then D.private_panel=false;D.panel_mode='public';D.start(ctx.config,'public',D.speed[1])end
            if i.Button('GM recording')then D.private_panel=false;D.panel_mode='gm';D.start(ctx.config,'gm',D.speed[1])end
        elseif D.allowed(ctx.config,'gm')then
            if i.Button(mode=='gm' and 'Public profile' or 'GM profile')then D.panel_mode=mode=='gm' and 'public' or 'gm'end
        end
        text(i,Theme.colors.muted,'Local examples only. No tells, saved progress changes or server actions.')
    end;i.End();Theme.pop(i,scope)
    if not open[1]then D.panel=false end
end
return M
