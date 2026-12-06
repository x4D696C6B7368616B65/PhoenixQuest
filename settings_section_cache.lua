-- Transient exact-value encoding cache. This is not a dirty-flag cache: every
-- field and traversal order is checked on every save. No file/write scheduling,
-- history retention, character data or settings API ownership is changed.
local M={max_bytes=4*1024*1024,max_fields=50000,min_bytes=4096}
local function ordinary(t)
 local mt=getmetatable(t)
 return mt==nil or type(mt)=='table' and rawget(mt,'__pairs')==nil and rawget(mt,'__mode')==nil
end
local function same(a,b)
 if not rawequal(a,b)then return false end
 -- +0 and -0 compare equal but the settings encoder preserves their spelling.
 if type(a)=='number' and a==0 then return 1/a==1/b end
 return true
end
local function matches(t,s)
 if not ordinary(t)then return false end
 local i=1
 for k,v in pairs(t)do
  local sk,sv=s[i],s[i+1]
  if sk==nil or not same(k,sk)then return false end
  if type(v)=='table'then
   if type(sv)~='table' or not matches(v,sv)then return false end
  elseif type(sv)=='table' or not same(v,sv)then return false end
  i=i+2
 end
 return i==#s+1
end
local function snapshot(t,budget)
 if not ordinary(t)then return nil end
 -- A flat key/value vector avoids allocating a table for every scalar.
 local s={}
 for k,v in pairs(t)do
  budget.n=budget.n+1;if budget.n>budget.max then return nil end
  s[#s+1]=k
  if type(v)=='table'then
   local child=snapshot(v,budget);if not child then return nil end;s[#s+1]=child
  else s[#s+1]=v end
 end
 return s
end

function M.wrap(encode)
 -- Weak root ownership: reloading/switching configurations cannot reuse an
 -- old character's entry. Only one save's active large sections fit per root.
 local roots=setmetatable({},{__mode='k'})
 return function(root,path)
  if type(root)~='table' then return encode(root,path)end
  if not ordinary(root)then roots[root]=nil;return encode(root,path)end
  local old=roots[root];if not old or old.path~=path then old={path=path,entries={}}end
  local entries,parents,lines={},T{},{}
  local bytes,fields=0,0
  for k,v in pairs(root)do
   local kt=type(k)
   if kt~='string' and kt~='number' and kt~='boolean' or kt=='number' and k~=k then
    roots[root]=nil;return encode(root,path)
   end
   -- Reuse the canonical encoder's key formatting and error behavior. The
   -- one-entry shell yields the complete section including its parent path.
   local cached=old.entries[k]
   local pp,ss,snap,count
   if type(v)=='table' and cached and same(k,cached.key) and matches(v,cached.snapshot)then
    pp,ss,snap,count=cached.parents,cached.text,cached.snapshot,cached.fields
   else
    pp,ss=encode({[k]=v},path)
    if type(v)=='table' and #ss>=M.min_bytes and bytes+#ss<=M.max_bytes then
     local budget={n=0,max=M.max_fields-fields}
     snap=snapshot(v,budget);count=budget.n
    end
   end
   if snap and bytes+#ss<=M.max_bytes and fields+count<=M.max_fields then
    -- Parent declaration bytes also count against the fixed budget.
    local size=#ss;for _,p in ipairs(pp)do size=size+#p+12 end
    if bytes+size<=M.max_bytes then
     entries[k]={key=k,parents=pp,text=ss,snapshot=snap,fields=count}
     bytes=bytes+size;fields=fields+count
    end
   end
   for _,p in ipairs(pp)do parents[#parents+1]=p end
   lines[#lines+1]=ss
  end
  roots[root]={path=path,entries=entries}
  return parents,table.concat(lines)
 end
end
return M
