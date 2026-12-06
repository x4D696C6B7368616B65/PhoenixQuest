-- Legacy invitation metadata validation only. No collection, issuance or gameplay.
local M={}
local limits={57,33,21,13,7,1}
function M.decode(s)
 if type(s)~='string' or #s>4 then return end
 local a,b=s:match('^(%d+)_(%d+)$');a,b=tonumber(a),tonumber(b)
 if a and b and limits[a] and b>=1 and b<=limits[a] and s==a..'_'..b then return {series=a,serial=b}end
end
return M
