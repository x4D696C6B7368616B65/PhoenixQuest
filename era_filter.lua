-- Conservative name-based filtering; never infer release date from item ID.
-- Only clearly post-WotG terms are excluded; ambiguous items require manual review.
local M={}
local excluded={
 'adoulin','abyssea','escha','yorcia','ceizak','rakaznar',
 'marjami','kamihr','mog garden','geomancer','rune fencer',
 'coalition assignment','records of eminence','unity concord',
 'voracious resurgence','rhapsodies of vanadiel'
}
function M.post_era_name(value)
 local name=tostring(value or ''):lower()
 for _,term in ipairs(excluded)do if name:find(term,1,true)then return true,term end end
 return false
end
-- Reference records may contain later expansion content even when journal flags exist.
-- Match quest identity only; rewards are audited separately to avoid hiding valid quests.
function M.available_quest(quest)
 if type(quest)~='table' then return true end
 return not M.post_era_name(quest.name or '')
end
function M.availability(quest)
 if not M.available_quest(quest) then return 'excluded' end
 local name=tostring(quest and quest.name or ''):lower()
 if name:find('wings of the goddess',1,true) then return 'planned' end
 return 'unverified'
end
-- Filter acquisition leads independently: an older item can have modern drop sources.
-- Only explicit post-era names/zones are excluded. Ambiguous sources remain.
function M.available_source(source)
 if type(source)~='table' then return true end
 for _,field in ipairs({'name','zone'}) do
  if M.post_era_name(source[field]) then return false end
 end
 return true
end
function M.available_item(item)
 if type(item)~='table' then return true end
 if (tonumber(item.level) or 0)>75 or (tonumber(item.ilevel) or 0)>0 then return false end
 return not M.post_era_name(item.name)
end
return M
