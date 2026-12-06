-- Read-only display adapters. No awards, claims, card identification or migration.
local M={cache=setmetatable({},{__mode='k'}),builds=0}
-- General collection overviews deliberately exclude the Companion-only bird room.
M.rooms={'treasures','blue','craft'}
M.card_rooms={}
local empty_rows={}
function M.scope(scope)return (scope=='cards' or scope=='companions') and scope or 'general'end
function M.allowed(room,scope)
 if room=='players' or room=='groups' or room=='rivals' or scope=='cards' then return false end
 scope=M.scope(scope)
 if scope=='companions'then return room=='chocobos'end
 if room=='chocobos'then return false end
 return scope~='cards' or room=='all' or room=='players' or room=='groups' or room=='rivals'
end
local empty_album={cards={},serial=0}
local empty_shares={blocked_senders={}}
local empty_treasures={items={},pickups=0,earned_xp=0}
local empty_blue={learned={},wall_revision=0}
local empty_craft={total={success=0,failed=0,hq=0,unique=0},items={},recipes={},crafts={}}
local empty_chocobos={unique={},revision=0}
local function shares(c)return type(c.quest_shares)=='table' and c.quest_shares or empty_shares end
local function blocked(c,n)return type(n)=='string' and (shares(c).blocked_senders or {})[n:lower()]==true end
local function source(c,room)
 local rank=type(c.mog_rank)=='table' and c.mog_rank or {}
 if room=='treasures'then return rank.trophies or empty_treasures end
 if room=='blue'then return rank.trophies and rank.trophies.blue_magic or empty_blue end
 if room=='craft'then return rank.craft_history or empty_craft end
 if room=='chocobos'then
  local birds=type(rank.life)=='table' and rank.life.chocobo_birds
  if type(rank.owner)=='string' and rank.owner~='' and type(birds)=='table' and birds.owner==rank.owner and type(birds.unique)=='table'then return birds end
  return empty_chocobos
 end
 return empty_album
end
M.labels={all='All trophies',treasures='Treasures & relics',blue='Blue Magic',craft='Crafting',chocobos='Petting Zoo'}
local function int(v,lo,hi)return type(v)=='number' and v==v and v%1==0 and v>=lo and v<=hi end
local function name(v)return type(v)=='string' and #v>=3 and #v<=15 and v:match('^[A-Za-z]+$')~=nil end
local function sig(...)local a={};for n=1,select('#',...)do a[n]=tostring(select(n,...))end;return table.concat(a,'|')end
function M.version(c,room)
 local p=source(c,room)
 if room=='treasures'then return sig(p,p.items,p.pickups,p.earned_xp)end
 if room=='blue'then return sig(p,p.learned,p.wall_revision or 0)end
 if room=='craft'then return sig(p,p.total.success,p.total.failed,p.total.hq,p.total.unique)end
 if room=='chocobos'then
  local rentals=require('rental_collection').source(c)
  return sig(p,p.owner,p.unique,p.revision or 0,rentals,rentals.owner,rentals.unique,rentals.revision or 0)
 end
 return 'excluded'
end
local function entry(out,room,id,name,earned,known,ref,detail,color)
 out[#out+1]={id=room..':'..id,room=room,name=name,earned=earned,known=known,ref=ref,detail=detail or '',color=color,search=(name..' '..(detail or '')..' '..M.labels[room]):lower()}
end
local function anonymous(out,room)
 out[#out+1]={id=room..':undiscovered:'..(#out+1),room=room,name='Undiscovered',earned=false,known=true,hidden_reward=true,detail='',search=''}
end
function M.build(c,room)
 local out={}
 if room=='treasures'then
  local T=require('trophies');local t=source(c,room)
  for _,g in ipairs(T.groups())do local earned=false;local collected=0;local first
   for _,v in ipairs(g.items)do if (t.items or empty_treasures.items)[tostring(v.id)]then earned=true;collected=collected+1;first=first or (v.data and v.data.name) or g.name end end
   entry(out,room,g.key,g.name,earned,true,g,earned and (g.category..' | '..g.points..' collection XP milestone') or g.category);out[#out].category=g.category
   if earned then out[#out].milestone='Observed ownership of '..first;out[#out].current=collected..' / '..#g.items..' collection variants recorded' end
  end
 elseif room=='blue'then
  local B=require('blue_collection');local learned=source(c,room).learned or empty_blue.learned
  for _,r in ipairs(B.rows)do local record=learned[r.id];local earned=type(record)=='table' and type(record.first)=='number' and record.first>0 and record.first%1==0;entry(out,room,r.id,r.name,earned,true,r,'Level '..r.jobs.BLU..' | '..table.concat(r.families or {},', '))
   if earned then out[#out].milestone='Verified learning of '..r.name;out[#out].current='Learned spell recorded' end
  end
 elseif room=='craft'then
  local C=require('craft_cosmetics');local A=require('activity_ranks');local view={mog_rank={craft_history=source(c,room)}};C.register(A,view)
  for _,key in ipairs(A.order)do if key:match('^synth_')then local d=A.data[key];local count=C.count(view,key)
   -- Title and palette rewards appear only after the corresponding threshold.
   if count>0 or key=='synth_kitchen' or key=='synth_sushi'then
    for n,title in ipairs(d.titles)do if count>=d.thresholds[n]then entry(out,room,key..':'..n,title,true,true,{key=key,rank=n},d.name,d.color);require('reward_milestones').attach(out[#out],'activity',key,n,count)end end
   end
  end end
  local t=source(c,room).total
  for _,n in ipairs({1,10,25,50,100})do
   if t.unique>=n then
    entry(out,room,'recipes:'..n,n..' unique recipes',true,true,nil,'Successful unique recipe collection');out[#out].sort_milestone=n
    out[#out].milestone=n..' unique successful recipes';out[#out].current=t.unique..' unique successful recipes'
   else anonymous(out,room)end
  end
  if t.hq>0 then
   entry(out,room,'hq','First HQ',true,true,nil,'First verified HQ synthesis, confirmed by a matching self animation');out[#out].sort_milestone=101
   out[#out].milestone='First verified HQ synthesis, confirmed by a matching self animation';out[#out].current=t.hq..' verified HQ syntheses'
  else anonymous(out,room)end
 elseif room=='chocobos'then
  -- Observations are the whole catalog. Direct birds and confirmed rental
  -- locations have separate namespaces; old totals never invent either kind.
  local registry=require('chocobo_npcs')
  for key,r in pairs(source(c,room).unique)do
   if type(r)=='table' and int(r.id,1,4294967295) and int(r.zone,1,511) and int(r.at,0,4102444800) and key==r.zone..':'..r.id then
    local bird=registry[r.id]
    if type(bird)=='table' and bird.zone==r.zone and bird.name=='Chocobo' and r.name==bird.name then
     local label=type(bird.label)=='string' and bird.label~='' and bird.label or ('Chocobo | '..r.zone..':'..r.id)
     entry(out,room,'bird:'..key,label,true,false,r,'Direct visit observed '..os.date('%Y-%m-%d',r.at)..' | Zone '..r.zone..' | NPC '..r.id,{1,.80,.29,1})
     out[#out].milestone='Direct interaction with this bird confirmed by a matching server response';out[#out].current='Unique bird collection record present'
    end
   end
  end
  local rentals=require('rental_collection')
  for key,r in pairs(rentals.source(c).unique)do
   if rentals.valid(key,r)then
    local place=rentals.label(rentals.by_id[r.id])
    entry(out,room,key,place,true,false,r,'First confirmed rental '..os.date('%Y-%m-%d',r.at)..' | Renter '..r.name..' | Zone '..r.zone..' | NPC '..r.id,{1,.80,.29,1})
    out[#out].milestone='Confirmed paid rental at '..place;out[#out].current='Unique rental-location collection record present'
   end
  end

 end
 table.sort(out,function(a,b)
  if not not a.hidden_reward~=not not b.hidden_reward then return not a.hidden_reward end
  if a.sort_milestone or b.sort_milestone then
   if a.sort_milestone and b.sort_milestone then return a.sort_milestone<b.sort_milestone end
   return a.sort_milestone~=nil
  end
  return a.name==b.name and a.id<b.id or a.name<b.name
 end)
 M.builds=M.builds+1;return out
end
function M.get(c,room,scope)
 scope=M.scope(scope)
 if not M.allowed(room,scope)then return empty_rows,scope..':excluded:'..room end
 local cache=M.cache[c];if not cache then cache={};M.cache[c]=cache end
 local key=room=='all' and (scope=='cards' and 'all:cards' or 'all') or room
 if room=='all'then
  local lists,versions={},{}
  for _,source_room in ipairs(scope=='cards' and M.card_rooms or M.rooms)do local rows,version=M.get(c,source_room,scope);lists[#lists+1]=rows;versions[#versions+1]=version end
  local version=scope..':'..table.concat(versions,';');local old=cache[key]
  if not old or old.version~=version then local rows={};for _,list in ipairs(lists)do for _,r in ipairs(list)do rows[#rows+1]=r end end
   cache[key]={version=version,rows=rows};M.builds=M.builds+1
  end
 else
  local version=M.version(c,room);local old=cache[room]
  if not old or old.version~=version then cache[room]={version=version,rows=M.build(c,room)}end
 end
 return cache[key].rows,cache[key].version
end
return M
