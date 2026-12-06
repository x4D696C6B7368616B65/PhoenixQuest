-- Passive, opt-in, bounded diagnostics. No raw packets, chat or delivery contents.
local M={limit=160,timeout=180,callback_limit=2000}
local watched={ [0x00A]='Zone load',[0x00B]='Zone transition',[0x01A]='NPC interaction',
 [0x02E]='Moogle response',[0x04D]='Delivery action',[0x04B]='Delivery response',
 [0x020]='Pot update',[0x0FA]='Garden/layout acknowledgement',[0x009]='Server message',
 [0x0FC]='Plant/feed',[0x0FD]='Examine',[0x0FE]='Harvest/uproot',
 [0x032]='Scene',[0x034]='Scene',[0x05B]='Scene finish',[0x052]='Scene response'}
local state={recent={},active=false,reason='Not started',callbacks={},adapted={},ids={},notes={}}
local function valid_time(now)return type(now)=='number' and now==now and now%1==0 and now>=0 and now<=4102444800 end
local function tick(now)
 if not valid_time(now)then state.active=false;state.reason='Invalid clock; stopped';return false end
 if state.active and (now<state.started or now-state.started>=M.timeout)then state.active=false;state.reason='Timeout' end
 return state.active
end
local function add(line,now)
 if not tick(now)then return end
 state.recent[#state.recent+1]=string.format('%03d +%ds %s',#state.recent+1,now-state.started,line)
 if #state.recent>=M.limit then state.active=false;state.reason='Event cap reached' end
end
function M.start(now)
 now=now or os.time()
 state={recent={},active=true,started=now or os.time(),reason='Recording',callbacks={},adapted={},ids={},notes={}}
 tick(now)
end
function M.stop(now)tick(now or os.time());if state.active then state.active=false;state.reason='Stopped' end end
function M.reset()state={recent={},active=false,reason='Cleared',callbacks={},adapted={},ids={},notes={}}end
-- Only internal constant labels and numeric state belong here; never pass chat.
function M.note(scope,reason,now)
 now=now or os.time();if not tick(now)then return end
 local line=scope..': '..reason;local prior=state.notes[line]
 if prior then
  prior.count=prior.count+1
  state.recent[prior.index]=prior.text..' [repeated '..prior.count..' times]'
  return
 end
 local index=#state.recent+1;add(line,now)
 if state.recent[index]then state.notes[line]={index=index,text=state.recent[index],count=1}end
end
function M.active(now)return tick(now or os.time())end
-- Called as the FIRST line of packet callbacks, before adaptation or consumers.
-- Unknown events retain ID/length/count metadata only, never payload fields.
function M.ingress(direction,e,now)
 if not tick(now)then return end
 state.callbacks[direction]=(state.callbacks[direction] or 0)+1
 if (state.callbacks['in'] or 0)+(state.callbacks.out or 0)>=M.callback_limit then state.active=false;state.reason='Callback cap reached';return end
 local ok,id,n,ignored=pcall(function()return e.id,type(e.data)=='string' and #e.data or 0,e.injected or e.blocked end)
 if not ok then add(direction..' callback unreadable event type='..type(e),now);return end
 if ignored then return end
 if type(id)=='number' and id%1==0 and id>=0 and id<=511 then
  local key=direction..':'..id
  local row=state.ids[key]
  if not row then row={direction=direction,id=id,n=n,count=0};state.ids[key]=row end
  row.count=row.count+1;row.n=n
 end
 if state.callbacks[direction]==1 then add(direction..' callback reached type='..type(e),now)end
end
function M.adapter(direction,e,now,reason)
 if not tick(now)then return end
 if e then state.adapted[direction]=(state.adapted[direction] or 0)+1
 else add(direction..' adapter returned nil; downstream handlers skipped'..(reason and ' reason='..reason or ''),now)end
end

local function u(s,o,n)
 if #s<o+n then return nil end
 local v=0;for i=n-1,0,-1 do v=v*256+s:byte(o+i+1)end;return v
end
local function field(s,label,o,n)return label..'='..tostring(u(s,o,n))end
function M.observe(direction,e,now)
 now=now or os.time()
 if not tick(now) or not e or e.injected or e.blocked or not watched[e.id]then return end
 local s=e.data;if type(s)~='string'then add(direction..' missing bytes',now);return end
 local h=u(s,0,2)
 local fields={string.format('%s 0x%03X %s len=%d eventSize=%s',direction,e.id,watched[e.id],#s,tostring(tonumber(e.size))),
 'rawLength='..tostring(e.raw_length or #s)..' source='..tostring(e.source_type or type(e)),
 'header='..(h and tostring(h%512)..'/'..tostring(math.floor(h/512)*4) or 'short')}
 if e.data_modified and e.data_modified~=s then fields[#fields+1]='REJECT modified' end
 if direction=='out' and e.id==0x01A then
  fields[#fields+1]=field(s,'npc',4,4);fields[#fields+1]=field(s,'index',8,2);fields[#fields+1]=field(s,'action',10,2)
 elseif e.id==0x04D or e.id==0x04B then
  fields[#fields+1]=field(s,'command',4,1);fields[#fields+1]=field(s,'box',5,1)
  -- No delivery slots, item IDs, quantities, gil, sender names or message bodies.
  if direction=='in'then fields[#fields+1]=field(s,'status',12,1)end
 elseif direction=='out' and (e.id==0x0FC or e.id==0x0FD or e.id==0x0FE)then
  fields[#fields+1]=field(s,'potItem',4,2)
  fields[#fields+1]=field(s,'potSlot',e.id==0x0FC and 8 or 6,1)
  fields[#fields+1]=field(s,'bag',e.id==0x0FC and 10 or 7,1)
  if e.id==0x0FC then fields[#fields+1]=field(s,'seedOrCrystal',6,2)end
  if e.id==0x0FE then fields[#fields+1]=field(s,'action',8,1)end
 elseif direction=='in' and e.id==0x020 then
  local id=u(s,12,2)
  if id and id>=216 and id<=221 then
   fields[#fields+1]=field(s,'potItem',12,2);fields[#fields+1]=field(s,'bag',14,1);fields[#fields+1]=field(s,'potSlot',15,1)
  else fields[#fields+1]='non-pot fields omitted' end
 elseif direction=='in' and e.id==0x0FA then fields[#fields+1]=field(s,'status',6,1)
 elseif e.id==0x032 or e.id==0x034 then
  local o=e.id==0x032 and 8 or 40
  fields[#fields+1]=field(s,'npc',4,4);fields[#fields+1]=field(s,'index',o,2)
  fields[#fields+1]=field(s,'zone',o+2,2);fields[#fields+1]=field(s,'event',o+4,2)
 elseif direction=='out' and e.id==0x05B then
  fields[#fields+1]=field(s,'npc',4,4);fields[#fields+1]=field(s,'option',8,4);fields[#fields+1]=field(s,'mode',14,2)
  fields[#fields+1]=field(s,'zone',16,2);fields[#fields+1]=field(s,'event',18,2)
 elseif direction=='in' and e.id==0x052 then fields[#fields+1]=field(s,'mode',4,4)end
 add(table.concat(fields,' '),now)
 if e.id==0x00A or e.id==0x00B then M.stop(now);state.reason='Zone change; start a new trace after loading' end
end
function M.report(now)
 tick(now or os.time())
 local lines={string.format('Mog Sync | %s | %d/%d records | 180-second maximum',state.reason,#state.recent,M.limit),
 'Passive diagnostics only; displayed field meanings are current decoder assumptions, not validated mappings.'}
 for _,direction in ipairs({'in','out'})do
  lines[#lines+1]=direction..' callbacks='..tostring(state.callbacks[direction] or 0)..' adapted='..tostring(state.adapted[direction] or 0)
 end
 if (state.callbacks['in'] or 0)+(state.callbacks.out or 0)==0 then lines[#lines+1]='NO PACKET CALLBACKS reached this diagnostic session.' end
 local ids={};for _,v in pairs(state.ids)do ids[#ids+1]=v end
 table.sort(ids,function(a,b)return a.direction==b.direction and a.id<b.id or a.direction<b.direction end)
 for _,v in ipairs(ids)do lines[#lines+1]=string.format('Seen %s 0x%03X count=%d lastLength=%d%s',v.direction,v.id,v.count,v.n,watched[v.id] and '' or ' (metadata only; no decoder)')end
 for _,v in ipairs(state.recent)do lines[#lines+1]=v end
 if #state.recent==0 then lines[#lines+1]='Use /pq mogsync start, perform ONE action, then /pq mogsync stop. /pq mogsync clear erases the session trace.' end
 return lines
end
function M.summary(now)
 tick(now or os.time())
 return string.format('Mog Sync: %s | %d records | callbacks in=%d out=%d. /pq mogsync report [page]',state.reason,#state.recent,state.callbacks['in'] or 0,state.callbacks.out or 0)
end
function M.page(now,page)
 local all=M.report(now);local per=10;local pages=math.max(1,math.ceil(#all/per))
 page=tonumber(page) or 1;if page~=page or page==math.huge or page==-math.huge then page=1 end
 page=math.max(1,math.min(pages,math.floor(page)))
 local out={string.format('Mog Sync report %d/%d | /pq mogsync report <page>',page,pages)}
 for i=(page-1)*per+1,math.min(#all,page*per)do out[#out+1]=all[i]end
 return out
end
return M
