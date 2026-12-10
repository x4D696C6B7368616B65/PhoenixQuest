-- Passive furnishing reference + explicit personal notes. No gameplay actions.
local M={}
M.rows={
 {key='112:100',quest_id=100,name='Give a Moogle a Break',bed=5,bed_name='Bronze Bed',fame=3,pair='1 Power Bow + 1 Beetle Ring'},
 {key='112:101',quest_id=101,name='The Moogle Picnic',bed=4,bed_name='Mahogany Bed',fame=5,pair='1 Shrimp Lure + 1 Selbina Butter'},
 {key='112:102',quest_id=102,name='Moogles in the Wild',bed=6,bed_name="Noble's Bed",fame=7,pair='1 Raptor Mantle + 1 Wool Hat'},
}
local bykey={};for _,r in ipairs(M.rows)do bykey[r.key]=r end
local function integer(n,a,b)return type(n)=='number'and n==n and n%1==0 and n>=a and n<=b end
function M.writable(ctx)
 local c,s=ctx.config,ctx.state
 if type(c)~='table'or type(s)~='table'or type(s.owner)~='string'or not s.owner:match('^[1-9]%d*:[A-Za-z]+$')or s.bound_config~=c or type(ctx.garden_plan_context)~='function'then return false end
 local owner=s.owner;local ok,v=pcall(ctx.garden_plan_context)
 return ok and type(v)=='table'and v.owner==owner and ctx.config==c and ctx.state==s and s.owner==owner and s.bound_config==c
end
function M.valid_time(n)return integer(n,0,4102444800)end
function M.note(c,key)
 local all=type(c)=='table'and c.mog_house_notes
 local r=type(all)=='table'and all[key]
 return type(r)=='table'and r or nil
end
local function copy(t)
 local r={}
 if type(t)=='table'then
  if t.branch=='unknown'or t.branch=='base'or t.branch=='era'then r.branch=t.branch end
  for _,k in ipairs({'placed','handover'})do if M.valid_time(t[k])then r[k]=t[k]end end
 end
 return r
end
function M.edit(ctx,key,action,value,now)
 if not bykey[key]or not M.writable(ctx)then return false end
 if action~='undo'and action~='clear'and action~='branch'and action~='placed'and action~='handover'then return false end
 if action=='branch'and value~='unknown'and value~='base'and value~='era'then return false end
 if (action=='placed'or action=='handover')and not integer(now,0,4102444800)then return false end
 local c=ctx.config;local old=M.note(c,key);local r=copy(old)
 if action=='undo'then if not old or type(old.undo)~='table'then return false end;r=copy(old.undo)
 else
  r.undo=copy(old)
  if action=='clear'then r.placed=nil;r.handover=nil
  elseif action=='branch'then r.branch=value
  else r[action]=now end
 end
 if type(c.mog_house_notes)~='table'then c.mog_house_notes={}end
 c.mog_house_notes[key]=r;return true
end
function M.deadline(note,phase)
 if type(note)~='table'or not integer(note[phase],0,4102444800)then return nil end
 if note.branch=='base'then return note[phase]+61 end -- strict > 60 seconds
 if note.branch=='era'and phase=='handover'then return (math.floor((note[phase]+32400)/86400)+1)*86400-32400+1 end
end
function M.beds(ctx)
 if not M.writable(ctx)or type(ctx.treasure_holdings_snapshot)~='function'then return nil end
 local config,state,owner=ctx.config,ctx.state,ctx.state.owner
 local ok,c=pcall(ctx.treasure_holdings_snapshot)
 if not ok or type(c)~='table'or type(c._bed_instances)~='table'or type(c._unavailable)~='table'or not M.writable(ctx)or ctx.config~=config or ctx.state~=state or state.owner~=owner then return nil end
 local out={};local partial=false
 for _,b in ipairs(c._unavailable)do if b=='SAFE'or b=='SAFE2'then partial=true end end
 for _,r in ipairs(M.rows)do out[r.bed]={owned=c[r.bed],placed=0,second=0,unknown=partial}end
 for _,p in ipairs(c._bed_instances)do
  local r=type(p)=='table'and out[p.id]
  if r and(p.bag==1 or p.bag==9)then
   if type(p.extra)~='string'or(#p.extra~=24 and #p.extra~=28)then r.unknown=true
   else local b=p.extra:byte(2);if math.floor(b/64)%2==1 then if b%2==0 then r.placed=r.placed+1 else r.second=r.second+1 end end end
  end
 end
 return out
end
return M
