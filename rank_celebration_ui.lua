local F=require('rank_celebration');local R=require('mog_rank');local T=require('theme');local S=require('share_style_ui')
local M={}
local function text(i,color,s)i.PushStyleColor(0,color);i.TextWrapped(s);i.PopStyleColor()end
function M.popup(i,ctx,busy)
    local now=F.clock();local row=F.current(ctx.config,busy,now);if not row then return false end
    local e=row.event;local key=e.key or 'ryan';local code=require('share_style').codes[key] or 41
    local style={level=R.level(R.ensure(ctx.config).xp),title=code,rank=e.index,theme=code,palette=e.index,flags=0}
    local scope=T.push(i,ctx.config);i.PushStyleVar(2,{18,14});i.PushStyleVar(3,14);i.PushStyleVar(4,0)
    i.SetNextWindowSize({360,0});if i.SetNextWindowPos then i.SetNextWindowPos({32,80},4)end;i.SetNextWindowBgAlpha(.96)
    local visible={true};local hover=false
    if i.Begin('PhoenixQuest discovery###pq_discovery',visible,1+2+32+64+4096+8192)then
        local card=S.begin_card(i,ctx.config,style,{window=true,width=360})
        text(i,e.color,key=='ryan' and '* HIDDEN FORM AWAKENED *' or '* DISCOVERY UNLOCKED *');i.Spacing()
        text(i,e.color,e.title);text(i,T.colors.text,e.detail)
        text(i,T.colors.muted,(key=='ryan' and 'Form ' or 'Discovery ')..e.index..' | '..(key=='ryan' and e.index*57 or require('activity_ranks').threshold(key,e.index))..(key=='ryan' and ' successful charms' or ' successful deals'));i.Spacing()
        if i.Button(key=='ryan' and 'View unlocked forms' or 'View unlocked titles')then
            ctx.config.visible[1]=true;require('life_journal_ui').open_activity(ctx,key);F.dismiss(ctx.config)
        end
        i.SameLine();if i.Button('Dismiss##pq_discovery')then F.dismiss(ctx.config)end
        hover=type(i.IsWindowHovered)=='function' and i.IsWindowHovered() or false
        S.end_card(i,card)
    end
    i.End();i.PopStyleVar(3);T.pop(i,scope)
    if not visible[1]then F.dismiss(ctx.config)else F.tick(ctx.config,now,hover)end
    return true
end
return M
