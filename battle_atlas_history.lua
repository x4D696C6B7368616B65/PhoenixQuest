-- Explicit local notes for fights lacking captured receipts. Never alter native
-- journal state, seal ledger or reward/XP totals. Owner-bound; no fake historical parties.
local M={}
local Party=require('battle_atlas_party')
local function store(c,create)
 local p=c.mog_rank
 if not p or type(p.owner)~='string' or p.owner=='' then return end
 local h=p.battle_atlas_manual
 if type(h)=='table' and h.owner==p.owner and type(h.runs)=='table' then return h end
 if create then h={owner=p.owner,runs={},serial=0};p.battle_atlas_manual=h;return h end
end
function M.read(c,id)
 local h=store(c);local rows={}
 for _,r in ipairs(h and h.runs or {})do if r.fight_id==id then rows[#rows+1]=r end end
 return rows
end
function M.active(c)local h=store(c);return h and h.active end
function M.start(c,row,ctx,at)
 local h=store(c,true)
 if not h or not ctx or ctx.owner~=h.owner or not row or not row.id or h.active or #h.runs>=1000 then return false end
 h.serial=(tonumber(h.serial) or 0)+1
 local run={id=h.serial,fight_id=row.id,group=row.group,name=row.name,owner=h.owner,zone=ctx.zone,started=at,result='unknown',result_source='manual',source='manual',drops={}}
 Party.capture(run,ctx,'entry',at);h.active=run;return true
end
function M.finish(c,result,ctx,at)
 local h=store(c);local r=h and h.active
 if not r or not ctx or ctx.owner~=h.owner or (result~='win' and result~='loss' and result~='unknown') or at<r.started then return false end
 r.result=result;r.finished=at;r.elapsed=at-r.started
 if result=='win' then Party.capture(r,ctx,'victory',at)end
 h.runs[#h.runs+1]=r;h.active=nil;return true
end
function M.discard(c,ctx)
 local h=store(c);if not h or not h.active or not ctx or ctx.owner~=h.owner then return false end
 h.active=nil;return true
end
return M
