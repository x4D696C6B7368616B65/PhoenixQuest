-- Opt-in runtime-only diagnostics. No character names, IDs, packets or save data.
local M={rows={},active=false,expires=0,limit=60}
local owner
local function integer(n,lo,hi)return type(n)=='number' and n==n and n%1==0 and n>=lo and n<=hi end
local function time_ok(now)return integer(now,0,4102444800)end
local function zone(value)return integer(value,1,1023) and value or nil end
function M.start(now)
 M.rows={};M.active=false;M.expires=0;M.started=nil;owner=nil
 if not time_ok(now)then return false end
 M.active=true;M.expires=now+180;M.started=now;return true
end
function M.stop()M.active=false end
function M.enabled(now)
 if not time_ok(now)then M.active=false;return false end
 if M.active and (now<M.started or now>M.expires)then M.active=false end
 return M.active
end
-- Identity is kept only in this closure, never in a diagnostic row or report.
-- Missing context is itself useful evidence and must not erase this capture.
function M.bind(current,verified)
 if not M.active then return false end
 if owner and type(current)=='string' and current~='' and current~=owner then
  M.rows={};M.active=false;owner=nil;return false
 end
 if not owner and verified==true and type(current)=='string' and current~='' then owner=current end
 return true
end
function M.record(now,row)
 if not M.enabled(now)then return end
 M.rows[#M.rows+1]={elapsed=now-M.started,owner=row.owner==true,ready=row.ready==true,
  zone=zone(row.zone),previous=zone(row.previous),candidate=zone(row.candidate),reason=row.reason}
 if #M.rows>=M.limit then M.active=false end
end
function M.lines()
 local out={'Zone trace: '..(M.active and 'recording' or 'stopped')..' | '..#M.rows..' / '..M.limit}
 for _,r in ipairs(M.rows)do out[#out+1]=string.format('+%ds owner=%s ready=%s zone=%s previous=%s candidate=%s | %s',r.elapsed,r.owner and 'yes' or 'no',r.ready and 'yes' or 'no',tostring(r.zone or '?'),tostring(r.previous or '?'),tostring(r.candidate or '?'),r.reason)end
 return out
end
return M
