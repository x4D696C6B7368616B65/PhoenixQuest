-- Original Job Tree visual language: exact-cap tier rail, constellations of
-- independent fights, and real sequential Nyzul floor connections.
-- Layout is independent from player state and uses measured font geometry.
local Model=require('battle_atlas')
local Menu=require('task_menu_ui')
local M={}
local function num(val,default)return type(val)=='number' and tostring(val) or default end
function M.label(r)
 if r.group=='nyzul' then return 'Floor '..r.floor end
 return r.name
end
function M.meta(r)
 if r.group=='nyzul'then return r.boss and 'Boss / checkpoint' or r.checkpoint and 'Checkpoint' or 'Objective' end
 if r.group=='bcnm' or r.group=='ksnm'then
  local cost=r.cost and (r.cost..(r.group=='bcnm' and ' BS' or ' KS')) or 'Monarch’s Orb'
  return cost..' • '..num(r.players,'?')..' max'
 end
 if r.group=='enm'then return 'Entry KI • '..num(r.players,'?')..' max' end
 return r.cost=='Not currently available' and 'Locked on Phoenix' or 'Assault orders'
end
function M.status(r)
 if r.observed_wins>0 then return r.observed_wins..' win'..(r.observed_wins==1 and '' or 's')end
 if r.cleared then return r.disk_covered and 'Saved' or 'Cleared' end
 if r.manual_wins>0 then return r.manual_wins..' manual win'..(r.manual_wins==1 and '' or 's')end
 if r.availability and (r.availability:find('Locked on Phoenix',1,true) or r.availability:find('Post-75',1,true)) then return 'Locked' end
 if r.objective_observed then return 'Objective seen' end
 if r.group=='assault' or r.group=='nyzul' then return 'No confirmed clear' end
 return 'No recorded clear'
end
function M.preview(r)
 if r.group=='nyzul'then return r.boss and 'Boss rewards' or '' end
 local source=r.featured_drops and #r.featured_drops>0 and r.featured_drops or r.drops
 if #source==0 then return '' end
 local names={};for j=1,math.min(2,#source)do names[#names+1]=source[j] end
 local remaining=#r.drops-#names
 return table.concat(names,' • ')..(remaining>0 and (' +'..remaining) or '')
end
function M.layout(i,rows,w)
 local font=Menu.font(i);local f=font+3
 w=math.floor(math.max(80,w))
 local rail=math.max(25,font*2.35);local endpad=10;local content=math.max(45,w-rail-endpad)
 local nyzul_only=#rows>0
 for _,r in ipairs(rows)do if r.group~='nyzul' then nyzul_only=false;break end end
 local cols=math.max(1,math.min(nyzul_only and 5 or 4,math.floor(content/math.max(nyzul_only and 90 or 122,font*(nyzul_only and 6.2 or 10)))))
 local sw=content/cols
 local tiers,by={},{}
 for _,r in ipairs(rows)do
  local key,label,order=Model.tier(r)
  if not by[key]then by[key]={id=key,label=label,order=order,rows={},wins=0};tiers[#tiers+1]=by[key]end
  local t=by[key];t.rows[#t.rows+1]=r
  if r.cleared then t.wins=t.wins+1 end
 end
 table.sort(tiers,function(a,b)return a.order==b.order and a.id<b.id or a.order<b.order end)
 local g={w=w,h=0,f=f,sections={},nodes={},by_id={},edges={},rail=rail*.48,nyzul_only=nyzul_only,cols=cols}
 local y=8
 local function edge(x1,y1,x2,y2,kind)
  g.edges[#g.edges+1]={x1=x1,y1=y1,x2=x2,y2=y2,kind=kind}
 end
 local previous_header,previous_node,last_junction
 for _,t in ipairs(tiers)do
  table.sort(t.rows,function(a,b)
   if a.floor and b.floor then return a.floor<b.floor end
   if a.group~=b.group then return a.group<b.group end
   return a.name:lower()<b.name:lower()
  end)
  local heading,hn=Menu.wrap(i,t.label..'   |   '..t.wins..' / '..#t.rows..' confirmed',math.max(10,w-rail-18))
  local hh=hn*f+12
  local section={y=y,h=hh,label=t.label,heading=heading,key=t.id,count=#t.rows,cleared=t.wins}
  g.sections[#g.sections+1]=section
  local header_y=y+hh*.5
  if previous_header then edge(g.rail,previous_header,g.rail,header_y,'rail')end
  previous_header=header_y
  y=y+hh+10
  local rownum=0
  for start=1,#t.rows,cols do
   rownum=rownum+1
   local row={}
   local count=math.min(cols,#t.rows-start+1)
   local row_h=0
   local rsize=math.floor(math.max(14,math.min(22,font*1.35)))
   local junction=y+5
   for n=1,count do
    local r=t.rows[start+n-1]
    local column=nyzul_only and rownum%2==0 and cols-n+1 or n
    local cx=rail+(column-.5)*sw
    local width=math.max(18,sw-16)
    local title,nt=Menu.wrap(i,M.label(r),width)
    local meta,nm=Menu.wrap(i,M.meta(r),width)
    local status,ns=Menu.wrap(i,M.status(r),width)
    local preview,np=Menu.wrap(i,M.preview(r),width);if preview==''then np=0 end
    local proof=(r.matched_solo>0 and ('Solo x'..r.matched_solo) or '')..(r.matched_duo>0 and ((r.matched_solo>0 and ' • ' or '')..'Duo x'..r.matched_duo) or '')
    local proofs,nproof=Menu.wrap(i,proof,width);if proofs==''then nproof=0 end
    local top=y+13;local cy=top+rsize
    local h=2*rsize+6+(nt+nm+ns+np+nproof)*f+8
    local node={row=r,x=cx-width/2,y=top,w=width,h=h,cx=cx,cy=cy,r=rsize,title=title,meta=meta,status=status,preview=preview,proofs=proofs,tier=t.id}
    row[#row+1]=node;g.nodes[#g.nodes+1]=node;g.by_id[r.id]=node;row_h=math.max(row_h,h)
   end
   if not nyzul_only then
    -- Fine guide branches indicate membership in this cap/rank, NOT unlock
    -- dependencies. Fights at one level can be attempted independently.
    last_junction=junction
    edge(g.rail,junction,row[#row].cx,junction,'guide')
    for _,n in ipairs(row)do edge(n.cx,junction,n.cx,n.cy-n.r,'guide') end
   else
    for _,n in ipairs(row)do
     local p=previous_node
     if p and p.row.floor+1==n.row.floor then
      if p.cy==n.cy then
       local dir=n.cx>p.cx and 1 or -1
       edge(p.cx+dir*p.r,p.cy,n.cx-dir*n.r,n.cy,'floor')
      else
       -- In the gap to the left of the floor node rather than through its text.
       local side=math.max(rail+2,math.min(p.x,n.x)-3)
       edge(p.cx-p.r,p.cy,side,p.cy,'floor')
       edge(side,p.cy,side,n.cy,'floor')
       edge(side,n.cy,n.cx-n.r,n.cy,'floor')
      end
     end
     previous_node=n
    end
   end
   y=y+13+row_h+8
  end
  section.bottom=y
  y=y+12
 end
 if not nyzul_only and previous_header and last_junction then edge(g.rail,previous_header,g.rail,last_junction,'guide')end
 g.h=y+6
 return g
end
return M
