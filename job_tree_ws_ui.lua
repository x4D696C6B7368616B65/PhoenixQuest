-- Same resizable Job Tree chrome. Pure presentation; no game commands.
local W=require('job_tree_ws')
local D=W.data
local Cards=require('item_catalog_ui')
local Menu=require('task_menu_ui')
local Help=require('ui_help')
local M={}
local C={ink={.90,.95,.99,1},dim={.68,.77,.85,1},blue={.44,.78,1,1},
    gold={1,.77,.42,1},mint={.47,.86,.70,1},muted={.53,.63,.74,1},
    box={.070,.117,.180,1},edge={.19,.29,.40,1}}
local function text(i,color,s)
 if type(s)~='string' or s=='' then return end
 i.PushStyleColor(0,color);Help.literal(i,s,true);i.PopStyleColor()
end
local function title(i,label)
 i.Spacing();text(i,C.blue,label);i.Separator()
end
local function stages(i,labels)
 local width=Menu.region(i,385,500)
 local f=Menu.font(i)
 local n=#labels
 local gap=7
 if width<math.max(475,n*f*12) then
   for k,label in ipairs(labels)do text(i,k==n and C.mint or C.gold,label) end
   return
 end
 local boxw=math.floor((width-gap*(n-1))/n)
 for k,label in ipairs(labels)do
   if k>1 then i.SameLine(0,gap) end
   i.PushStyleColor(3,C.box);i.PushStyleColor(5,C.edge)
   if i.BeginChild('##pq_ws_stage_'..k,{boxw,math.floor(f*3.6+15)},1,0)then
     text(i,k==n and C.mint or C.gold,label)
   end
   i.EndChild();i.PopStyleColor(2)
 end
end
local function sata(i)
 title(i,'SATA: one big hit, enmity on your tank')
 text(i,C.mint,'Trick Attack + Sneak Attack > Viper Bite')
 text(i,C.gold,'THF Lv 33+  /  Dagger skill 100  /  1,000 TP')
 stages(i,{'01  ENEMY\nFacing your puller or another ally','02  TANK\nBehind the enemy, facing it','03  YOU (THF)\nBehind the tank, facing the enemy'})
 text(i,C.ink,'With 1,000 TP, line up as shown. Use Trick Attack, then Sneak Attack, then Viper Bite before an auto-attack spends the buffs.')
 text(i,C.dim,'Sneak Attack (Lv 15) makes the first hit crit from behind. Trick Attack (Lv 30) puts that hit\'s enmity on the ally between you and the enemy. No lineup? Use Sneak Attack alone.')
 text(i,C.dim,'If the mob is already facing the tank, you can use the abilities separately. At Lv 60, Assassin lets a correctly lined-up Trick Attack crit on its own.')
end
local function chain(i,job)
 local found=false
 for _,r in ipairs(D.routes)do
  if r[1]==job then
   if not found then title(i,'SKILLCHAINS TO TRY');found=true end
   local a,b,answer,c=D.rows[r[2]],D.rows[r[3]],r[4],r[5] and D.rows[r[5]]
   text(i,C.mint,a.name..'  >  '..b.name..(c and ('  >  '..c.name) or '')..'  =  '..answer)
   if job=='THF' then text(i,C.dim,'Have your partner open. You close with '..b.name..'.')
   elseif job=='DRG' then text(i,C.dim,'Open with Wheeling Thrust. Have a THF close with Shark Bite.')
   elseif c then text(i,C.dim,'Yukikaze into Gekko makes Fragmentation. Kasha upgrades it to Light.') end
  end
 end
end
local function formatted(label,num)
 if label=='Critical hit chance bonus' or label=='Defense ignored' then
  return (label=='Critical hit chance bonus' and '+' or '')..num..'%'
 elseif label=='Accuracy' then return '+'..num
 else return num..'x' end
end
local function detail(i,ctx,r,with_quest)
 local summary=W.summary(r)
 local mods='Scales with: '..W.mods(r)
 if W.mods(r)=='No attribute modifier' then mods='No attribute modifier' end
 text(i,C.dim,summary..(summary~='' and '  /  ' or '')..mods)
 if r.fixed then
  for _,b in ipairs(r.fixed)do text(i,C.dim,b[1]..': '..formatted(b[1],b[2])) end
 end
 if r.tp and r.key~='spirits_within' then
  for _,b in ipairs(r.tp)do
   local vs={}
   for _,n in ipairs(b[2]) do vs[#vs+1]=formatted(b[1],n) end
   text(i,C.dim,b[1]..' at 1k / 2k / 3k TP: '..table.concat(vs,' / '))
  end
 end
 if r.chain then text(i,C.dim,'Skillchain properties: '..table.concat(r.chain,' / ')) end
 if r.main then text(i,C.dim,'Main job only.') end
 if W.notes[r.key] then text(i,C.ink,W.notes[r.key]) end
 if r.quest then
  text(i,C.gold,'Unlock quest: '..r.quest)
  if with_quest and r.quest_id and ctx.open_quest and
     i.SmallButton('Open quest guide##pq_ws_'..r.key)then
     if ctx.config.visible then ctx.config.visible[1]=true end
     ctx.open_quest(r.quest_id)
  end
 end
end
local function picks(i,ctx,m,s)
 if s.job=='THF' then sata(i) end
 title(i,'PICKS BY SITUATION')
 for _,rec in ipairs(W.picks[s.job] or {})do
  local r=rec.row
  local gate,later=W.gate(r,s.job,(s.slot=='main' and s.active) or s.level)
  i.Spacing()
  text(i,later and C.muted or C.gold,r.name..'  /  '..rec.tag)
  text(i,C.dim,gate)
  text(i,C.ink,rec.why)
  detail(i,ctx,r,true)
  i.Separator()
 end
 chain(i,s.job)
end
local function catalog(i,ctx,m,s)
 local weapons=W.by_job[s.job] or {}
 local labels,keys={},{}
 for _,key in ipairs(D.order)do
  if weapons[key] then keys[#keys+1]=key;labels[#labels+1]=D.weapons[key] end
 end
 if #keys==0 then return end
 local idx=1
 for j,k in ipairs(keys)do if m.ws_weapon==k then idx=j;break end end
 local pressed=Cards.controls(i,ctx,labels,idx,'pq_ws_weapon')
 if pressed and idx~=pressed then
  idx=pressed;m.ws_selected=nil;m.ws_scroll=true
 end
 m.ws_weapon=keys[idx]
 local rows=weapons[m.ws_weapon]
 local found=false
 for _,r in ipairs(rows)do if r.key==m.ws_selected then found=true;break end end
 if not found then m.ws_selected=rows[1].key end
 for _,r in ipairs(rows)do
  local gate,later=W.gate(r,s.job,(s.slot=='main' and s.active) or s.level)
  local shown=m.ws_selected==r.key
  if i.Selectable(r.name..'###pq_ws_'..r.key,shown)then
   m.ws_selected=r.key;shown=true
  end
  text(i,later and C.muted or C.dim,gate)
  if shown then detail(i,ctx,r,true) end
  i.Separator()
 end
end
function M.draw(i,ctx,m,s)
 m.ws_mode=m.ws_mode or 1
 local pick=Cards.controls(i,ctx,{'Picks and combos','By weapon'},m.ws_mode,'pq_ws_mode')
 if pick and m.ws_mode~=pick then m.ws_mode=pick;m.ws_scroll=true end
 text(i,C.dim,'Levels assume capped weapon skill. The skill number is the requirement, not the job level.')
 if m.ws_mode==2 then
  text(i,C.dim,'Main-job skill and trial unlocks. Support-job and special-weapon unlocks are not listed.')
 end
 if i.BeginChild('##pq_ws_content',{0,0},0,0)then
  if m.ws_scroll and i.SetScrollY then i.SetScrollY(0);m.ws_scroll=nil end
  if m.ws_mode==1 then picks(i,ctx,m,s)else catalog(i,ctx,m,s)end
 end
 i.EndChild()
end
return M
