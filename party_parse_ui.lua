local P=require('party_parse');local A=require('activity_ranks');local T=require('theme');local M={}
local function text(i,c,s)
 i.PushStyleColor(0,c);i.PushTextWrapPos(0);i.TextUnformatted(s);i.PopTextWrapPos();i.PopStyleColor()
end
local function result(i,r)
 local duration=math.max(1,r.duration);local fmt=require('commerce_ui').number
 text(i,T.colors.muted,os.date('%Y-%m-%d %H:%M',r.at)..' | '..r.duration..'s observed encounter | '..fmt(r.total)..' observed party damage')
 text(i,r.partial and T.colors.amber or T.colors.muted,r.partial and 'Partial roster / coverage: no podium credit.' or r.qualified and 'Qualified comparison' or 'Below podium qualification')
 for n,row in ipairs(r.rows)do
  text(i,n==r.position and T.colors.accent or T.colors.text,string.format('%d. %s | %s | %.1f%% | %.1f DPS',n,row.name,fmt(row.damage),row.damage/math.max(1,r.total)*100,row.damage/duration))
 end
 text(i,T.colors.muted,(r.tied and 'Tied result | ' or '')..'Your reward: '..r.points..' rank points / '..r.xp..' fixed XP')
end
function M.draw(i,ctx)
 local g=P.ensure(ctx.config);local v=A.view(ctx.config,'parse')
 if i.Checkbox('Track observed party damage',g.enabled)then if not g.enabled[1]then P.reset()end;ctx.save()end
 text(i,require('mog_rank').ensure(ctx.config).effects[1] and v.color or T.colors.text,v.name..' | '..g.points..' podium points')
 text(i,T.colors.muted,'Saved totals: '..g.wins..' qualified wins | '..g.podiums..' podiums | '..g.battles..' observed defeats | '..g.xp..' fixed XP')
 if i.SmallButton('Parser titles and colors')then require('task_activity_ui').open(ctx,'parse')end
 text(i,T.colors.muted,'Rewards: 10-minute cooldown after credit')
 require('ui_help').tip(i,'Each observed monster defeat ends its own comparison. Rewards require at least three qualifying contributors; solo encounters do not qualify. Party changes can make coverage partial. The cooldown starts after credited rewards, not on a repeating ten-minute reset. This tracker is separate from other parser addons; damage rank does not grade support jobs.')
 if i.CollapsingHeader('Award rules & coverage')then
  text(i,T.colors.muted,'A confirmed defeat, 20+ seconds, 1,000+ observed damage, and three contributors with at least three damage events and 10% each. Roster and visible pet ownership must remain valid. Ties receive no podium reward.')
  text(i,T.colors.muted,'Top three earn 3 / 2 / 1 rank points and 25 / 15 / 10 fixed XP. One credited podium every ten minutes; XP capped at 150 per JP day. Boosts do not multiply it.')
  text(i,T.colors.muted,'Counts recognized damage results, mapped pet attacks, additional damage, counters and spikes. Skillchain and damage-over-time totals are excluded. Out-of-range or missing packets cannot be recovered; no other parser files or party reports are imported.')
  text(i,T.colors.muted,'Encounter time runs from its first captured damage to its observed defeat. The latest result is saved across reloads until another tracked encounter completes.')
 end
 local live
 for _,r in pairs(P.encounters)do if not live or r.last>live.last then live=r end end
 if live then
  i.Spacing();text(i,T.colors.accent,'CURRENT OBSERVED ENCOUNTER')
  local rows={};for _,r in pairs(live.players)do rows[#rows+1]=r end;table.sort(rows,function(a,b)return a.damage>b.damage end)
  for n,r in ipairs(rows)do text(i,T.colors.text,n..'. '..r.name..' | '..require('commerce_ui').number(r.damage)..' damage')end
 end
 i.Spacing();text(i,T.colors.accent,'LATEST COMPLETED ENCOUNTER - ONE MONSTER')
 if g.recent[1]then result(i,g.recent[1])else text(i,T.colors.muted,'Waiting for a completed observed encounter.')end
 text(i,T.colors.muted,'Each result covers one monster, not the saved defeat total.')
 if #g.recent>1 and i.CollapsingHeader('Earlier results')then
  for n=2,#g.recent do i.Separator();result(i,g.recent[n])end
 end
 text(i,T.colors.muted,'Keeps the last 20 completed comparisons locally, including player names and damage totals. Nothing is broadcast.')
end
return M
