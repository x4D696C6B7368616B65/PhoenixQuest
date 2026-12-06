-- Public tours use neutral synthetic examples. Earned/private reward identities
-- never enter these profiles, captions, cards, or feature renderers.
local M={}
local function frame(id,label,duration)return {kind='sample',id=id,label=label,duration=duration or 3}end
local function total(frames)local n=3;for _,f in ipairs(frames)do n=n+f.duration end;return n end
function M.plan(mode,speed)
 speed=tonumber(speed) or .30;if speed~=speed then speed=.30 end;speed=math.max(.10,math.min(.50,speed))
 local frames={}
 for n,name in ipairs(require('theme').names)do frames[#frames+1]={kind='window',index=n,label=name,duration=2}end
 for _,v in ipairs({{'rankup','Sample progress celebration'},{'merit','Sample completion milestone'},
  {'boost','Sample helper bonus'},{'invite','Sample invitation'},{'group','Sample group invitation'},
  {'mixed','Sample activity queue'}})do frames[#frames+1]=frame(v[1],v[2])end
 if mode=='gm'then frames[#frames+1]=frame('gm','GM display demonstration')end
 return frames,total(frames),speed
end
function M.apply(s,f)
 local D=require('demo_showcase')
 if s~=D.live or not D.authorized(s) or s.mode=='private'then return false end
 local p=require('mog_rank').ensure(s.config)
 p.author=nil;p.xp=0;p.override=nil;p.theme={0};p.gm_auto={false};p.notice=nil
 s.gm=false;s.label=f.label or 'Local sample';s.frame=f
 s.config.ui.theme={f.kind=='window' and f.index-1 or 0}
 return true
end
local descriptions={
 daily='Plan daily and weekly tasks, then mark your own completed work.',
 enm='Track entry cooldowns and know when an activity is available again.',
 shopping='Group recipe ingredients and compare required quantities.',
 chocobos='Follow care plans and keep local timers together.',
 seasonal='Keep event checklists and your earned progress together.',
 rings='Review recharge timers and available uses.',fame='Keep confirmed local fame readings.',
 garden='Track care stages and local gardening reminders.',skills='Review your observed skill progress.',
 hunts='Keep a journal of confirmed encounters and results.',treasures='Browse your collected discoveries.',
 blue_trophies='Review the spells you have actually learned.',goals='Track chosen goals and required progress.',
 rank='Follow your earned progress. Reward names appear only after you earn them.',
 activities='Explore activity categories.',
 taxi='Review your recorded travel assistance.',shares='Review invitations before accepting or dismissing them.',
}
function M.draw(i,ctx,s)
 local D=require('demo_showcase')
 if s~=D.live or not D.authorized(s) or s.mode=='private' or not ctx or ctx.config~=s.config then return false end
 local T=require('theme');local scope=T.push(i,s.config)
 i.SetNextWindowSize({440,0});if i.SetNextWindowPos then i.SetNextWindowPos({32,130},4)end
 local open={true}
 if i.Begin('PhoenixQuest | Public samples##pq_public_samples',open,2+32+4096+8192)then
  local f=s.frame or {};local id=f.id or f.kind
  i.PushStyleColor(0,T.colors.accent);i.TextWrapped(s.label or 'Local samples');i.PopStyleColor()
  i.TextWrapped('GENERIC EXAMPLES | Local only')
  i.Separator()
  if s.feature then
   i.TextWrapped(descriptions[id] or (f.module=='gear_ui' and 'Compare job gear goals and track the next useful upgrade.' or f.module=='progression_ui' and 'Track job goals and review confirmed progress.' or 'Browse routes, services and local checklist progress.'))
   i.TextWrapped('Sample checklist: 2 / 5');if i.ProgressBar then i.ProgressBar(.4,{-1,12},'')end
   i.TextWrapped('Example task: ready to review | Example timer: 10 minutes')
  elseif id=='invite' or id=='group' or id=='mixed'then
   i.TextWrapped('Sample player invites you to an example activity.')
   i.TextWrapped('Review the activity, then accept or dismiss it in your normal inbox.')
  else
   i.TextWrapped('Sample progress: 40%');if i.ProgressBar then i.ProgressBar(.4,{-1,12},'')end
   i.TextWrapped('Preview the layout and colors without unlocking or naming future rewards.')
  end
  i.TextWrapped('Nothing is saved or sent.')
 end
 i.End();T.pop(i,scope);return open[1]
end
return M
