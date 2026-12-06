-- Set-only historical import. Deliberately does not require rank/XP/arrival code.
local D=require('zone_history_data')
local M={version=1}
local function integer(v,a,b)return type(v)=='number' and v==v and v%1==0 and v>=a and v<=b end
local function key(n)return string.format('%d',n)end
local function zone_id(k)return type(k)=='string' and D.trusted_ids[k] or nil end
local function copy(t)local out={};for k,v in pairs(type(t)=='table' and t or {})do out[k]=v end;return out end
local function equal(a,b)
 for k,v in pairs(a)do if b[k]~=v then return false end end
 for k,v in pairs(b)do if a[k]~=v then return false end end
 return true
end
local function count(t)local n=0;for _ in pairs(type(t)=='table' and t or {})do n=n+1 end;return n end
-- One bounded derived record per live history object; no persisted cache fields.
-- Values never refer to their weak key, so Lua 5.1 weak-key collection is safe.
local cache=setmetatable({},{__mode='k'})
local cache_insertions=0
local function cache_put(h,record)
 if cache[h]==nil then
  -- A stopped/delayed collector must not grow the weak-key index without bound.
  -- Eviction affects speed only; exact input validation rebuilds missing entries.
  if cache_insertions>=64 then cache=setmetatable({},{__mode='k'});cache_insertions=0 end
  cache_insertions=cache_insertions+1
 end
 cache[h]=record
end
local function canonical_set(t,allowed)
 local out,n={},0
 for k,v in pairs(t)do if v==true and allowed[k]~=nil then out[k]=true;n=n+1 end end
 return out,n
end
local function same_set(t,old,n,allowed)
 local found=0
 for k,v in pairs(t)do
  if v==true and allowed[k]~=nil then
   if old[k]~=true then return false end
   found=found+1
  end
 end
 return found==n
end
local function remember(p,h,regions,unknown,excluded)
 local zones,zone_count=canonical_set(p.zones,D.trusted_ids)
 local raw,raw_count=canonical_set(h.raw_flags,D.trusted_ids)
 local legacy,legacy_count=canonical_set(h.legacy_region_flags,D.legacy_region_keys)
 local record={owner=p.owner,source_commit=h.source_commit,source_roster=h.source_roster,
  raw_table=h.raw_flags,legacy_table=h.legacy_region_flags,zones=zones,zone_count=zone_count,
  raw=raw,raw_count=raw_count,legacy=legacy,legacy_count=legacy_count,
  regions=copy(regions),unknown=copy(unknown),excluded=copy(excluded)}
 cache_put(h,record);return record
end
function M.invalidate(p)
 if type(p)=='table' and type(p.history)=='table'then cache[p.history]=nil end
end
function M.compatible(p)
 if type(p)~='table' or p.history==nil then return true end
 local h=p.history
 if type(h)~='table' or h.version~=M.version or h.mapping_version~=D.version then return false end
 for _,field in ipairs({'raw_flags','legacy_regions','legacy_zones','legacy_region_flags'})do if type(h[field])~='table'then return false end end
 return true
end
-- This migration is intentionally explicit and non-destructive: the original
-- observed zone map is never pruned; original region keys are preserved before
-- deriving their one-based canonical successors. Old orphaned, valid legacy
-- region witnesses remain credited under the same identities.
function M.ensure(p)
 if type(p)~='table' then return nil,false,'visit state unavailable' end
 if not M.compatible(p)then return nil,false,'unsupported or malformed history schema' end
 local changed=false
 if type(p.zones)~='table'then p.zones={};changed=true end
 if type(p.regions)~='table'then p.regions={};changed=true end
 local h=p.history
 if not h then
  h={version=M.version,mapping_version=D.version,source_commit=D.source_commit,
     source_roster=D.source_roster,raw_flags={},legacy_zones=copy(p.zones),legacy_regions=copy(p.regions),legacy_region_flags={}}
  for k,v in pairs(p.regions)do
   local n=zone_id(k)
   if v==true and n and D.legacy_regions[n]then h.legacy_region_flags[k]=true end
  end
  p.history=h;changed=true
 end
 if h.mapping_version~=D.version then return nil,false,'unsupported region mapping' end
 for _,field in ipairs({'raw_flags','legacy_regions','legacy_zones','legacy_region_flags'})do
  if type(h[field])~='table'then return nil,false,'malformed history state' end
 end
 local prior=cache[h]
 if prior and prior.owner==p.owner and prior.source_commit==h.source_commit and prior.source_roster==h.source_roster
   and prior.raw_table==h.raw_flags and prior.legacy_table==h.legacy_region_flags
   and same_set(p.zones,prior.zones,prior.zone_count,D.trusted_ids)
   and same_set(h.raw_flags,prior.raw,prior.raw_count,D.trusted_ids)
   and same_set(h.legacy_region_flags,prior.legacy,prior.legacy_count,D.legacy_region_keys)then
  local regions_match=equal(p.regions,prior.regions)
  local unknown_match=type(h.unknown_region_flags)=='table' and equal(h.unknown_region_flags,prior.unknown)
  local excluded_match=type(h.excluded_flags)=='table' and equal(h.excluded_flags,prior.excluded)
  -- True hits have no writes, normalization, cloning or derived-set allocation.
  if regions_match and unknown_match and excluded_match then return p,changed end
  -- Inputs are still exactly validated. Repair only stale derived output, using
  -- private copies so a projection or external writer cannot poison the cache.
  if not regions_match then p.regions=copy(prior.regions);changed=true end
  if not unknown_match or not excluded_match then
   local next_history=copy(h)
   if not unknown_match then next_history.unknown_region_flags=copy(prior.unknown)end
   if not excluded_match then next_history.excluded_flags=copy(prior.excluded)end
   p.history=next_history;cache_put(next_history,prior);changed=true
  end
  return p,changed
 end
 local regions,unknown,excluded={},{},{}
 for k,v in pairs(h.legacy_region_flags)do
  local n=zone_id(k)
  if v==true and n and D.legacy_regions[n]then regions[k]=true end
 end
 for k,v in pairs(h.raw_flags)do
  local n=zone_id(k)
  if v==true and n then
   local eligible,_,reason=D.classify(n)
   if eligible then if p.zones[k]~=true then p.zones[k]=true;changed=true end
   else excluded[k]=reason end
  end
 end
 for k,v in pairs(p.zones)do
  local n=zone_id(k)
  if v==true and n then
   local eligible,region,reason=D.classify(n)
   if eligible then
    if region then regions[key(region)]=true else unknown[k]=true end
   else excluded[k]=reason end
  end
 end
 if not equal(p.regions,regions)then p.regions=regions;changed=true end
 local unknown_changed=type(h.unknown_region_flags)~='table' or not equal(h.unknown_region_flags,unknown)
 local excluded_changed=type(h.excluded_flags)~='table' or not equal(h.excluded_flags,excluded)
 if unknown_changed or excluded_changed then
  -- Reward/Hall projections can share this history object. Derive into a
  -- detached shallow copy only on change; raw/legacy evidence is read-only
  -- during ensure. A steady summary keeps all existing table identities.
  local next_history=copy(h)
  if unknown_changed then next_history.unknown_region_flags=unknown end
  if excluded_changed then next_history.excluded_flags=excluded end
  p.history=next_history;changed=true
 end
 local record=remember(p,p.history,regions,unknown,excluded)
 if p.history~=h then cache_put(h,record)end
 return p,changed
end
function M.counts(p)
 local zones,regions,raw=0,0,0
 if type(p)~='table' or p.history~=nil and (type(p.history)~='table' or p.history.version~=M.version or p.history.mapping_version~=D.version)then return {zones=0,regions=0,raw=0,unknown_regions=0,excluded=0}end
 for k,v in pairs(type(p.zones)=='table' and p.zones or {})do
  if v==true and D.eligible_keys[k]then zones=zones+1 end
 end
 for k,v in pairs(type(p.regions)=='table' and p.regions or {})do
  if v==true and D.region_keys[k]then regions=regions+1 end
 end
 local h=type(p.history)=='table' and p.history or {}
 for k,v in pairs(type(h.raw_flags)=='table' and h.raw_flags or {})do if v==true and zone_id(k)then raw=raw+1 end end
 return {zones=zones,regions=regions,raw=raw,unknown_regions=count(h.unknown_region_flags or {}),excluded=count(h.excluded_flags or {})}
end
-- Caller must supply a freshly verified session owner. Validation completes
-- before any mutation, including schema initialization. No rank ensure call.
function M.merge(c,owner,flags,now)
 local rank=type(c)=='table' and c.mog_rank
 if type(owner)~='string' or owner=='' or type(rank)~='table' or rank.owner~=owner then return false,nil,'owner mismatch' end
 if not integer(now,0,4102444800) or type(flags)~='table'then return false,nil,'invalid snapshot' end
 for k,v in pairs(flags)do if not zone_id(k) or v~=true then return false,nil,'invalid raw flag' end end
 local p=rank.zone_visits
 if p~=nil and (type(p)~='table' or p.owner~=owner)then return false,nil,'saved owner mismatch' end
 if p and p.history~=nil then
  local h=p.history
  if type(h)~='table' or h.version~=M.version or h.mapping_version~=D.version then return false,nil,'unsupported history schema' end
  for _,field in ipairs({'raw_flags','legacy_regions','legacy_zones','legacy_region_flags'})do
   if type(h[field])~='table'then return false,nil,'malformed history state' end
  end
 end
 if not p then p={owner=owner,zones={},regions={}};rank.zone_visits=p end
 local before=M.counts(p)
 local _,changed,err=M.ensure(p);if err then return false,nil,err end
 local h=p.history;local added=0
 for k in pairs(flags)do if h.raw_flags[k]~=true then h.raw_flags[k]=true;added=added+1;changed=true end end
 if h.synced~=true then h.synced=true;h.first_sync_at=now;changed=true end
 if added>0 then M.invalidate(p)end
 local _,rebuilt=M.ensure(p);changed=changed or rebuilt
 local after=M.counts(p)
 return changed,{kind='history',new_raw_flags=added,new_zones=after.zones-before.zones,new_regions=after.regions-before.regions},nil
end
M.zone_id=zone_id
return M
