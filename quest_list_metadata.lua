-- One nonwrapping metadata line; full reference facts remain in bounded hover help.
local ListBrowserUI=require('list_browser_ui')
local M={}
local function add(out,prefix,values)
    if values and #values>0 then out[#out+1]=prefix..table.concat(values,', ') end
end
function M.model(d,info,guide)
    d=d or {};info=info or {};guide=guide or {}
    local repeat_label=d.repeat_status=='Once (reference)' and 'One-time' or d.repeat_status=='Repeatable (conditions)' and 'Repeatable*' or 'Repeat ?'
    if guide.repeatable==true then repeat_label='Repeatable*' end
    local rewards={}
    if d.gil and #d.gil>0 then rewards[#rewards+1]=#d.gil==1 and (tostring(d.gil[1])..' gil') or 'Gil options' end
    if d.has_fame then rewards[#rewards+1]='Fame' end
    if d.reward_items and #d.reward_items>0 then rewards[#rewards+1]='Item' end
    if d.reward_key_items and #d.reward_key_items>0 then rewards[#rewards+1]='Key item' end
    if d.reward_titles and #d.reward_titles>0 then rewards[#rewards+1]='Title' end
    local reward=#rewards>0 and table.concat(rewards,' + ') or guide.reward_summary and guide.reward_summary~='' and 'Reward' or 'Reward ?'
    local minimum=tostring(info.minimum or '?')..(info.below_minimum and '!' or '')
    local solo=info.recommended and ('Solo ~'..info.recommended) or 'Solo ?'
    local sep=' · '
    local short_reward=#rewards>1 and 'Rewards' or reward
    local function row(parts)
        if guide.repeatable==true then parts[#parts+1]='Repeatable' end
        return table.concat(parts,sep)
    end
    local candidates={
        row({reward,'Lv '..minimum,solo}),
        row({short_reward,'Lv '..minimum,solo}),
        row({#rewards>0 and 'Reward' or reward=='Reward' and 'Reward' or 'Reward?','Lv '..minimum,info.recommended and ('S~'..info.recommended) or 'S?'}),
        row({'Lv '..minimum,solo,'...'}),
        row({'Lv '..minimum,'...'}),
        guide.repeatable==true and 'Repeatable' or '...',
        '...',
    }
    local full={repeat_label=='Repeat ?' and 'Repeatability unknown.' or repeat_label=='One-time' and 'One-time in the mapped reference; Phoenix repeatability and eligibility are unverified.' or 'Repeatable with conditions. Check the quest details for eligibility, cooldowns and repeat steps.',
        'Minimum unlock level: '..tostring(info.minimum or 'unknown')..'. Suggested solo level: '..tostring(info.recommended or 'unknown')..'. Group requirements are not established by these level fields.',
        info.label or '',info.detail or '',
        'Rewards are mapped reference information, not a live payout guarantee. Gil alternatives are not added together.'}
    add(full,'Gil alternatives: ',d.gil);add(full,'Fame areas: ',d.fame_areas)
    if d.has_fame and (not d.fame_areas or #d.fame_areas==0) then full[#full+1]='Fame reward; area unknown.' end
    add(full,'Item rewards: ',d.reward_items);add(full,'Key item rewards: ',d.reward_key_items);add(full,'Titles: ',d.reward_titles)
    if #rewards==0 then full[#full+1]=guide.reward_summary and guide.reward_summary~='' and guide.reward_summary or 'Reward unknown; no payout mapped does not mean no reward.' end
    if d.activity and d.activity~='Unclassified' then full[#full+1]='Activity: '..d.activity end
    if guide.reward_summary and #rewards>0 then full[#full+1]='Guide reward: '..guide.reward_summary end
    if d.reward_incomplete then full[#full+1]='Reward reference has an unresolved verification note.' end
    return candidates,table.concat(full,'\n')
end
function M.draw(imgui,d,info,guide,color,extra)
    local candidates,help=M.model(d,info,guide)
    if extra then help=help..'\n'..extra end
    return ListBrowserUI.metadata(imgui,candidates,color,help)
end
return M
