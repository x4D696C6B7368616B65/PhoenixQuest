-- Read only the validated individual packet, not Ashita's backing-string padding.
-- Copy documented fields during the callback; never retain or mutate host objects.
-- On rejection after field capture, the optional third result is that same
-- plain snapshot. Callers must not resample a rejected host event's getters.
local M={}
local function integer(n,a,b)return type(n)=='number' and n==n and n%1==0 and n>=a and n<=b end
function M.read(e)
 local kind=type(e)
 if kind~='table' and kind~='userdata' and kind~='cdata'then return nil,'event type' end
 local ok,r=pcall(function()
  return {id=e.id,size=e.size,data=e.data,data_modified=e.data_modified,injected=e.injected,blocked=e.blocked}
 end)
 if not ok then return nil,'event fields unreadable' end
 if r.injected or r.blocked then return nil,'injected/blocked',r end
 if not integer(r.id,0,511)then return nil,'packet id',r end
 if type(r.data)~='string' or #r.data<4 or #r.data>1020 then return nil,'data length/type',r end
 local raw_length=#r.data
 local a,b=r.data:byte(1,2);local header=a+b*256
 local declared=math.floor(header/512)*4
 if header%512~=r.id then return nil,'header id mismatch',r end
 if declared<4 or declared>raw_length then return nil,'header length/truncated data',r end
 if r.size~=nil then
  if not integer(r.size,4,1020) or r.size%4~=0 or r.size~=declared then return nil,'event/header size mismatch',r end
 elseif raw_length~=declared then return nil,'padded data without event size',r end
 local payload=r.data:sub(1,declared)
 local modified_length
 if r.data_modified~=nil then
  if type(r.data_modified)~='string'then return nil,'modified data type',r end
  modified_length=#r.data_modified
  if modified_length~=raw_length and modified_length~=declared then return nil,'modified data length',r end
  local modified=r.data_modified:sub(1,declared)
  if modified~=payload then return nil,'modified packet bytes',r end
  r.data_modified=modified
 end
 r.data=payload;r.size=declared;r.declared_size=declared;r.source_type=kind
 r.raw_length=raw_length;r.raw_modified_length=modified_length
 -- Repeated normalization validates again, but keeps scalar provenance.
 if kind=='table' then
  if e.source_type=='table' or e.source_type=='userdata' or e.source_type=='cdata'then r.source_type=e.source_type end
  if integer(e.raw_length,raw_length,1020)then r.raw_length=e.raw_length end
  if modified_length and integer(e.raw_modified_length,modified_length,1020)then r.raw_modified_length=e.raw_modified_length end
 end
 return r
end
return M
