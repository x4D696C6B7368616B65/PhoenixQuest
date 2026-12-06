-- Personal route facts only: never checks steps, grants XP or restores live receipts.
-- Automatic facts enter only through the scoped exact Waoud 66/67 packet path.
local M={items={
 {id=576,name="Siren's Tear",zone='North Gustaberg',where='Moving riverbank ???, J-8/J-9',clue='jewel / bluish / river',route='Find the moving riverbank ??? at J-8/J-9 in North Gustaberg. Empty both Main and Sub equipment slots and leave an Inventory slot free, then collect the tear.'},
 {id=503,name='Valkurm Sunsand',zone='Valkurm Dunes',where='??? by the overturned ship, H-9',clue='golden sand / sun / beach',route='Examine the ??? by the overturned ship at H-9 in Valkurm Dunes during dust weather. It appears during a dust storm; zone before collecting another.'},
 {id=553,name='Dangruf Stone',zone='Dangruf Wadi',where='???, I-5/J-5, clear or sunny weather',clue='precious stone / red as blood / land of geysers',route='Examine the ??? at I-5/J-5 in Dangruf Wadi during clear or sunny weather and follow the collection prompt.'},
}}
local function owner(c)
 local q=type(c.step_detection)=='table' and c.step_detection
 local rank=type(c.mog_rank)=='table' and c.mog_rank
 return q and rank and type(q.evidence_owner)=='string' and q.evidence_owner~='' and rank.owner==q.evidence_owner and q.evidence_owner or nil
end
local function row(c)
 local who=owner(c);local q=c.step_detection
 local r=q and q.blu_offering
 return who and type(r)=='table' and r.owner==who and r.version==1 and r or nil
end
local function ensure(c)
 local who=owner(c);if not who then return end
 local r=row(c)
 if not r then r={version=1,owner=who};c.step_detection.blu_offering=r end
 return r
end
local function branch(v)return type(v)=='number' and v%1==0 and v>=1 and v<=3 end
local function blocked(c)
 local q=c.step_detection or {};local o=type(q.manual_overrides)=='table' and q.manual_overrides['128:5']
 local rows=type(q.observations)=='table' and q.observations['128:5'];local r=type(rows)=='table' and rows['identify-offering']
 return type(o)=='table' and o['identify-offering']==true or type(r)=='table' and r.status=='dismissed'
end
local function clear_pending_collection(c)
 local q=c.step_detection;local rows=q and type(q.observations)=='table' and q.observations['128:5']
 local r=type(rows)=='table' and rows['requested-item']
 if owner(c) and type(r)=='table' and r.owner==owner(c) and r.rule_id=='blu-offering-inventory' and r.status=='pending' then rows['requested-item']=nil;return true end
 return false
end
function M.record(c,value,event,now,who)
 local q=c.step_detection
 if who~=owner(c) or not q or type(q.mode)~='table' or (q.mode[1]~=1 and q.mode[1]~=2) or not branch(value) or (event~=66 and event~=67) or type(now)~='number' or now%1~=0 or now<0 then return false end
 local r=ensure(c);if not r then return false end
 local old=r.detected
 if type(old)=='table' and type(old.seen_at)=='number' and now<old.seen_at then return false end
 if type(old)=='table' and old.branch==value and old.seen_at==now then return false end -- Same receipt is a no-op.
 if type(old)~='table' or old.branch~=value then clear_pending_collection(c)end
 r.detected={branch=value,event=event,seen_at=now,source='waoud-exact-server-event'}
 return true
end
function M.invalidate(c)
 local r=row(c);if not r then return false end
 clear_pending_collection(c);c.step_detection.blu_offering=nil;return true
end
function M.detected(c)
 local r=row(c);local d=r and r.detected;local q=c.step_detection
 if not q or type(q.mode)~='table' or (q.mode[1]~=1 and q.mode[1]~=2) or type(d)~='table' or d.source~='waoud-exact-server-event' or not branch(d.branch) or (d.event~=66 and d.event~=67) or type(d.seen_at)~='number' or d.seen_at%1~=0 or d.seen_at<0 then return end
 return d.branch,d
end
function M.selection(c)
 local r=row(c);if not r then return end
 if r.manual~=nil then if branch(r.manual)then return r.manual,'manual' end;return end
 if blocked(c)then return end
 local b=M.detected(c);if b then return b,'detected' end
end
-- Upgrade recovery: 0452 saved collection observations without their item identity.
-- Only pending observations are discarded; checked steps and provenance stay intact.
function M.reconcile(c)
 local q=c.step_detection
 if not owner(c) or not q or type(q.mode)~='table' or q.mode[1]==0 or M.selection(c) then return false end
 return clear_pending_collection(c)
end
-- Manual unknown (0) deliberately prevents future evidence from overriding a correction.
function M.choose(c,value)
 if value~=0 and not branch(value)then return false end
 local r=ensure(c);if not r or r.manual==value then return false end
 clear_pending_collection(c);r.manual=value;return true
end
function M.use_detected(c)
 local b=M.detected(c);if not b then return false end
 -- Explicit choice remains manual so a later conflicting reminder cannot silently replace it.
 return M.choose(c,b)
end
function M.guide(c,g)
 local b,kind=M.selection(c);local item=b and M.items[b]
 local out={};for k,v in pairs(g)do out[k]=v end;out.steps={}
 for i,s in ipairs(g.steps)do
  local t={};for k,v in pairs(s)do t[k]=v end;out.steps[i]=t
  if item then
   local label=(kind=='manual' and 'Selected offering: ' or 'Waoud requested: ')..item.name..'. '
   if s.id=='identify-offering' then t.title='Requested offering: '..item.name;t.hint=label..'Clue: '..item.clue..'.';t.text='The saved offering choice is '..item.name..'. If it disagrees with Waoud, speak to him again and correct the selection below. Knowing the item does not finish the return conversation or collect it.'
   elseif s.id=='requested-item' then t.title='Collect '..item.name;t.zone=item.zone;t.where=item.where;t.hint=label..'Keep it in main Inventory through the Aydeewa pool scene.';t.text=item.route..' Keep '..item.name..' in main Inventory; do not hand it to another quest NPC.'
   elseif s.id=='show-item' then t.title='Show Waoud '..item.name..' and keep it';t.hint='Trade one '..item.name..' to Waoud, finish his scene, then speak to him again for confirmation. Keep it in main Inventory.'
   elseif s.id=='pool' then t.title='Reach the Aydeewa pool with '..item.name;t.hint='Carry '..item.name..' in main Inventory; showing Waoud does not consume it.'
   elseif s.id=='day-and-zone' or s.id=='waoud-return' then t.hint=(t.hint and t.hint..' ' or '')..label end
  elseif s.id=='requested-item' then
   t.title='Confirm Waoud’s item before collecting';t.where='Waoud, J-10 | Aht Urhgan Whitegate';t.zone='Aht Urhgan Whitegate';t.zone_id=50
   t.hint='No offering saved. Speak to Waoud again for the clue, or select the item below from a clue you already recorded.'
  end
 end
 return out
end
return M
