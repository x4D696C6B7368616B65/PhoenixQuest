-- Bounded passive packet decoding for the pinned Phoenix protocol. Source
-- qualifications and unproved native behavior are recorded in the audit bundle.
local S=require('mastery');local P=require('packet_event');local M={}
function M.action(e)
 e=P.read(e);local n=e and #e.data or 0
 if not e or e.id~=0x028 or n<20 or n>1020 or n%4~=0 then return nil end
 local s=S.packet(e,0x028,n);if not s then return nil end
 local at,limit=40,n*8
 local function read(bits)
  if at+bits>limit then error('truncated action')end
  local v=0;for b=0,bits-1 do v=v+math.floor(s:byte(math.floor((at+b)/8)+1)/2^((at+b)%8))%2*2^b end
  at=at+bits;return v
 end
 local ok,a=pcall(function()
  local out={actor=read(32),targets={}};local count=read(6)
  if read(4)~=0 or count<1 or count>15 then return nil end
  out.category=read(4);out.ability=read(32);read(32)
  local seen={}
  for _=1,count do
   local id=read(32);local number=read(4)
   if seen[id] or number<1 or number>8 then return nil end;seen[id]=true
   local t={id=id,results={}};out.targets[#out.targets+1]=t
   for _=1,number do
    local r={reaction=read(5),animation=read(12),info=read(5)};read(5)
    r.value=read(17);r.message=read(10);read(31)
    if read(1)==1 then read(10);read(17);read(10)end
    if read(1)==1 then read(10);read(14);read(10)end
    t.results[#t.results+1]=r
   end
  end
  if math.ceil(at/8)~=s:byte(5)then return nil end
  return out
 end)
 return ok and a or nil
end
return M
