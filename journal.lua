-- Reference facts and relationships, independent of live journal flags.
local M={data=require('quest_reference')}
M.reference_notice='Upstream reference; Phoenix values and eligibility unverified. Gil alternatives are not added together. Repeat paths may have fame, zoning or cooldown restrictions.'
local I=require('inventory')
local D=require('detector')
local C=require('catalog')
local Era=require('era_filter')
function M.summary(d)
 if not d then return 'Rewards ? | Repeat ?' end
 local parts={d.repeat_status=='Unknown' and 'Repeat ?' or d.repeat_status=='Once (reference)' and 'One-time' or d.repeat_status}
 if #d.gil>0 then local n={};for _,v in ipairs(d.gil) do n[#n+1]=tostring(v) end;parts[#parts+1]='Gil '..table.concat(n,' / ') end
 if d.has_fame then parts[#parts+1]='Fame '..(#d.fame_areas>0 and table.concat(d.fame_areas,' / ') or '?') end
 if #d.reward_items>0 or #d.reward_key_items>0 then parts[#parts+1]='Item reward' end
 if d.activity~='Unclassified' then parts[#parts+1]=d.activity end
 return table.concat(parts,' | ')
end
function M.repeat_help(d)
 if d and d.repeat_status=='Once (reference)' then
  return 'One-time in the mapped reference. Phoenix repeatability and eligibility have not been verified; confirm with the quest NPC.'
 end
end
function M.matches(d,reward,repeat_filter,activity)
 if d and not Era.available_quest(d) then return false end
 if reward~=0 then
  if not d then return false end
  if reward==1 and #d.gil==0 then return false end
  if reward==2 and not d.has_fame then return false end
  if reward==3 and (#d.gil==0 or not d.has_fame) then return false end
  if reward==4 and #d.reward_items==0 and #d.reward_key_items==0 then return false end
 end
 if repeat_filter==1 and (not d or d.repeat_status~='Repeatable (conditions)') then return false end
 if repeat_filter==2 and d and d.repeat_status~='Unknown' then return false end
 if repeat_filter==3 and (not d or d.repeat_status~='Once (reference)') then return false end
 if activity==1 and (not d or #d.trade_groups==0) then return false end
 if activity==2 and (not d or d.activity~='Dialogue / travel') then return false end
 return true
end
function M.in_zone(d,zone)
 if d and not Era.available_quest(d) then return false end
 if not d or not zone then return false end
 for _,z in ipairs(d.zones) do if z==zone then return true end end
 for _,n in ipairs(d.npcs) do if n.zone==zone then return true end end
 return false
end
function M.search(d)
 if d and not Era.available_quest(d) then return '' end
 if not d then return '' end
 local parts={M.summary(d)}
 for _,n in pairs(d.item_names) do parts[#parts+1]=n end
 for _,n in ipairs(d.reward_items) do parts[#parts+1]=n end
 for _,n in ipairs(d.npcs) do parts[#parts+1]=n.name end
 return table.concat(parts,' ')
end
function M.draw(imgui,ctx,key,expanded)
 local d=M.data[key]
 if d and not Era.available_quest(d) then imgui.TextWrapped('Unavailable: outside PhoenixXI target era.');return end
 if not d then imgui.TextWrapped('Quest reference details not mapped yet.');return end
 imgui.TextWrapped(M.summary(d))
 local repeat_help=M.repeat_help(d)
 if repeat_help then require('ui_help').tip(imgui,repeat_help) end
 if not expanded and not imgui.CollapsingHeader('Rewards / item relationships##'..key) then return end
 imgui.TextWrapped(expanded and 'Estimated rewards. Confirm the NPC menu; source details are in Help.' or M.reference_notice)
 for _,field in ipairs({{'reward_items','Item rewards'},{'reward_key_items','Key item rewards'},{'reward_titles','Titles'}}) do
  if #d[field[1]]>0 then imgui.TextWrapped(field[2]..': '..table.concat(d[field[1]],', ')) end
 end
 if d.reward_incomplete then imgui.TextWrapped('Source has an unresolved verification note; reward needs confirmation.') end
 if #d.gil==0 and not d.has_fame and #d.reward_items==0 and #d.reward_key_items==0 then imgui.TextWrapped('No payout mapped; this does not mean no reward.') end
 if #d.trade_groups==0 then imgui.TextWrapped(d.activity=='Dialogue / travel' and 'Dialogue/travel quest; see Steps for the route and NPCs below for reference.' or 'Item requirements not mapped; do not assume this is dialogue-only.') end
 for idx,group in ipairs(d.trade_groups) do
  imgui.TextWrapped('Reference trade '..idx..' (may be a separate step or alternative):')
  local ids={};for id in pairs(group) do ids[#ids+1]=tonumber(id) end;table.sort(ids)
  for _,id in ipairs(ids) do
   local need=group[tostring(id)];local main=I.main(ctx.counts)
   imgui.TextWrapped(string.format('%s x%d | INV %s | owned %s %s',d.item_names[id] or ('Item #'..id),need,main and tostring(main[id] or 0) or '?',ctx.counts and tostring(ctx.counts[id] or 0) or '?',I.location(ctx.counts,id)))
  end
 end
 if #d.npcs>0 then
  imgui.TextWrapped('Referenced NPCs / locations (not an ordered walkthrough):')
  for _,npc in ipairs(d.npcs) do imgui.TextWrapped(require('quest_locations').describe(npc)) end
 end
 if #d.quest_checks>0 then
  imgui.TextWrapped('Related quest checks: may be prerequisites or conflicts; not an eligibility verdict.')
  for _,q in ipairs(d.quest_checks) do
   local p,id=q:match('^(%d+):(%d+)$')
   imgui.TextWrapped((C[q] or q)..' | '..D.status(ctx.state,tonumber(p),tonumber(id)))
  end
 end
end
return M
