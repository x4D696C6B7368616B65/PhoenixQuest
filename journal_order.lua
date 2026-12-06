-- Character-local presentation preferences only. Never alters pins or progress.
local M={limit=256}
local defaults={'garden','travel','objectives','crafting'}
M.labels={garden='Garden summary',travel='Travel unlocks',objectives='Objectives',crafting='Crafting'}
local function clone(t)
 if type(t)~='table'then return t end
 local o={};for k,v in pairs(t)do o[k]=clone(v)end;return o
end
local function valid(k)return type(k)=='string' and #k>0 and #k<=200 end
local function unique(t,allowed)
 local out,seen={},{}
 if type(t)=='table'then for _,k in ipairs(t)do
  if valid(k) and not seen[k] and (not allowed or allowed[k])then out[#out+1]=k;seen[k]=true;if #out>=M.limit then break end end
 end end
 return out,seen
end
function M.token(ctx)
 if type(ctx)~='table' or ctx.recommendation_ready~=true or type(ctx.job_nearby_context)~='function'then return end
 local c,s=ctx.config,ctx.state
 if type(c)~='table' or type(s)~='table' or s.bound_config~=c or type(c.mog_rank)~='table'then return end
 local ok,v=pcall(ctx.job_nearby_context)
 if not ok or type(v)~='table' or type(v.owner)~='string' or v.owner=='' or v.owner~=s.owner or v.owner~=c.mog_rank.owner then return end
 return {config=c,owner=v.owner}
end
local function current(ctx,t)
 local n=M.token(ctx);return n and t and n.config==t.config and n.owner==t.owner
end
local function saved(c)
 local p=c and c.tracker;local t=p and p.journal_order
 if type(t)=='table' and t.version==1 and type(t.owner)=='string' and t.owner~=''
  and type(c.mog_rank)=='table' and t.owner==c.mog_rank.owner then return t end
end
local function clean(c,owner)
 local old=saved(c);local out={version=1,owner=owner,entries={}}
 out.sections=unique(old and old.sections,M.labels)
 for _,section in ipairs(defaults)do out.entries[section]=unique(old and type(old.entries)=='table' and old.entries[section])end
 return out
end
function M.section(r)return (r.kind=='craft' or r.kind=='fishing_prep' or r.kind=='fishing_route') and 'crafting' or r.kind=='travel' and 'travel' or 'objectives' end
function M.key(r)
 if type(r)~='table'then return end
 -- Same personal quest retains its place when a suggestion becomes a pin.
 if not r.helping and (r.kind=='quest' or r.kind=='quest_successor' or r.job_suggestion) and valid(r.key)then return 'quest:'..r.key end
 return valid(r.id) and r.id or nil
end
function M.sections(c)
 local t=saved(c);local out,seen=unique(t and t.sections,M.labels)
 for _,k in ipairs(defaults)do if not seen[k]then out[#out+1]=k end end
 return out
end
function M.has_objective_order(c)
 local t=saved(c)
 if not t then return false end
 -- Honor character-authored section layout or entry order. A crafting-only
 -- entry order does not opt out of the default objective priority.
 if type(t.sections)=='table'then
  for _,section in ipairs(t.sections)do if valid(section) and M.labels[section]then return true end end
 end
 local entries=t.entries
 if type(entries)=='table'then
  for _,section in ipairs({'objectives','travel'})do
   if type(entries[section])=='table'then for _,key in ipairs(entries[section])do if valid(key)then return true end end end
  end
 end
 return false
end
function M.apply(c,rows)
 local t=saved(c);if not t or type(t.entries)~='table'then return rows end
 -- Sort within existing category slots: the shared objective allowance and
 -- completion-echo sampling retain their established behavior.
 for _,section in ipairs(defaults)do
  local order=unique(t.entries[section]);local rank={};for i,k in ipairs(order)do rank[k]=i end
  if #order>0 then
   local slots,items={},{}
   for i,r in ipairs(rows)do if M.section(r)==section then slots[#slots+1]=i;items[#items+1]={row=r,index=i}end end
   table.sort(items,function(a,b)
    local ar,br=rank[M.key(a.row)] or math.huge,rank[M.key(b.row)] or math.huge
    return ar~=br and ar<br or ar==br and a.index<b.index
   end)
   for i,slot in ipairs(slots)do rows[slot]=items[i].row end
  end
 end
 return rows
end
local function commit(ctx,token,value)
 if not current(ctx,token)then return false,'Character changed; reopen the order editor.' end
 local p=token.config.tracker
 if type(p)~='table'then return false,'Journal settings are unavailable.'end
 local save=ctx.save_navigation or ctx.save
 if type(save)~='function'then return false,'Saving is unavailable.'end
 local old=p.journal_order;p.journal_order=value
 local ok,result=pcall(save)
 if not ok or result==false then p.journal_order=old;return false,'Order could not be saved; previous order restored.'end
 return true,{config=token.config,owner=token.owner,value=clone(old)}
end
function M.move(ctx,token,section,key,direction,rows)
 if not current(ctx,token)then return false,'Character changed; reopen the order editor.'end
 if direction~=-1 and direction~=1 then return false end
 local c=token.config;local store=clean(c,token.owner);local visible={}
 if section=='sections'then visible=M.sections(c)
 elseif M.labels[section]then
  local seen={};for _,r in ipairs(rows or {})do local k=M.key(r)
   if M.section(r)==section and k and not seen[k]then visible[#visible+1]=k;seen[k]=true end
  end
 else return false end
 local at;for i,k in ipairs(visible)do if k==key then at=i;break end end
 if not at or not visible[at+direction]then return false end
 if #visible>M.limit then return false,'Too many entries to reorder this section.'end
 visible[at],visible[at+direction]=visible[at+direction],visible[at]
 if section=='sections'then store.sections=visible else
  -- Keep hidden entries in their saved slots; append newly visible keys. The
  -- visible subsequence is swapped without forgetting filtered preferences.
  local old=store.entries[section];local present={};for _,k in ipairs(visible)do present[k]=true end
  local result,used={},{};local index=1
  for _,k in ipairs(old)do
   local value=k
   if present[k]then value=visible[index];index=index+1 end
   if value and not used[value]then result[#result+1]=value;used[value]=true end
  end
  while index<=#visible do local k=visible[index];if not used[k]then result[#result+1]=k;used[k]=true end;index=index+1 end
  -- Bound stale keys first; all currently displayed identities survive.
  while #result>M.limit do for i,k in ipairs(result)do if not present[k]then table.remove(result,i);break end end end
  store.entries[section]=result
 end
 return commit(ctx,token,store)
end
function M.reset(ctx,token)return commit(ctx,token,nil)end
function M.undo(ctx,token,snapshot)
 if not snapshot or snapshot.config~=token.config or snapshot.owner~=token.owner then return false end
 return commit(ctx,token,clone(snapshot.value))
end
return M
