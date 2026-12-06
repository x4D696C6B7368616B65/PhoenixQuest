-- Passive garden display observations. Never awards XP or identifies game slots.
local M={owner=nil,phase='idle',recent={},limit=24,last=nil,plant={},scan=nil,prelude=nil}
local function valid(owner)return type(owner)=='string' and owner:match('^[A-Za-z]+$')~=nil end
function M.bind(owner)
 if not valid(owner)then owner=nil end
 if M.owner~=owner or owner==nil then
  M.owner=owner;M.phase='idle';M.recent={};M.last=nil;M.plant={};M.scan=nil;M.prelude=nil
 end
 return owner
end
local function normalize(s)
 if type(s)~='string' then return '' end
 -- Strip FFXI colour/control pairs, then remaining controls; retain visible text.
 s=s:gsub('\27%[[%d;]*m',''):gsub('[\30\31].',''):gsub('\127.',''):gsub('[%z\1-\29]','')
 return s:gsub('%s+',' '):match('^%s*(.-)%s*$'):sub(1,240)
end
local function complete(scan,now)
 local p=scan and scan.pending
 if p and (p.seed or p.crystal or p.condition) and #scan.records<scan.max then
  p.at=now;scan.records[#scan.records+1]=p
 end
 if scan then scan.pending=nil end
end
function M.observe(owner,msg,now)
 if not valid(owner) or type(now)~='number' or now~=now then return false end
 M.bind(owner)
 local line=normalize(msg);local lower=line:lower()
 local seed=line:match('^[Ss]eeds?%s+sown:%s*(.+)$') or line:match('^[Ss]eeds?:%s*(.+)$')
 local crystal=line:match('^[Cc]rystal%s+used:%s*(.+)$') or line:match('^[Cc]rystal:%s*(.+)$')
 local condition=lower:find('flowers are blooming',1,true) and 'Flowering'
  or lower:find('not in good shape',1,true) and 'Poor condition' or nil
 local kind
 if lower:match('^choose a flower%s?pot[%.:!?]?$')then kind='selection'
 elseif lower:match('^in this flower%s?pot:$')then kind='examine'
 elseif condition then kind='condition'
 elseif seed or crystal then kind='contents'
 elseif (lower:find("i'm back",1,true) or lower:find("i'm home",1,true)) and lower:find('kupo',1,true)then kind='exit'
 else return false end
 -- Deduplicate before mutating phase or the pending examination block.
 local last=M.recent[#M.recent]
 if last and last.kind==kind and last.text==line and now>=last.at and now-last.at<2 then return false end
 local scan=M.scan
 if kind=='examine'then
  if scan and scan.active then complete(scan,now)end
  local pre=M.prelude
  M.plant=pre and now>=pre.at and now-pre.at<=2 and pre.values or {}
  M.prelude=nil;M.phase='examining'
  if scan and scan.active then
   scan.pending={at=now,seed=M.plant.seed,crystal=M.plant.crystal,condition=M.plant.condition}
  end
 elseif kind=='selection'then M.phase='selecting';M.prelude=nil
 elseif kind=='exit'then
  if scan and scan.active then complete(scan,now)end
  M.phase='idle';M.prelude=nil
 else
  if seed then M.plant.seed=seed;M.plant.seed_at=now end
  if crystal then M.plant.crystal=crystal;M.plant.crystal_at=now end
  if condition then M.plant.condition=condition;M.plant.condition_at=now end
  if M.phase~='examining'then
   local pre=M.prelude
   if not pre or now<pre.at or now-pre.at>2 then pre={at=now,values={}};M.prelude=pre end
   pre.at=now
   if seed then pre.values.seed=seed;pre.values.seed_at=now end
   if crystal then pre.values.crystal=crystal;pre.values.crystal_at=now end
   if condition then pre.values.condition=condition;pre.values.condition_at=now end
  end
  if scan and scan.active and scan.pending then
   if seed then scan.pending.seed=seed end
   if crystal then scan.pending.crystal=crystal end
   if condition then scan.pending.condition=condition end
  end
 end
 local item={kind=kind,text=line,at=now,phase=M.phase}
 M.recent[#M.recent+1]=item;if #M.recent>M.limit then table.remove(M.recent,1)end
 M.last=item;return true
end
function M.start_scan(owner,count)
 if not valid(owner)then return false end
 M.bind(owner);M.phase='idle';M.prelude=nil
 count=tonumber(count) or 10;if count~=count then count=10 end
 M.scan={active=true,max=math.max(1,math.min(50,math.floor(count))),records={},pending=nil}
 return true
end
function M.stop_scan(owner,discard)
 if not valid(owner) or M.owner~=owner or not M.scan then return end
 if discard then M.scan=nil else complete(M.scan,os.time());M.scan.active=false end
end
function M.scan_state(owner)if not valid(owner) or M.owner~=owner then return nil end;return M.scan end
function M.current(owner)if not valid(owner) or M.owner~=owner then return {} end;return M.plant end
function M.rows(owner)if not valid(owner) or M.owner~=owner then return {} end;return M.recent end
return M
