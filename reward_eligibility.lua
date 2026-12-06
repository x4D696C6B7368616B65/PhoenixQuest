-- Shared cosmetic eligibility. No state writes, XP awards or progress backfill.
local M={neutral={.66,.71,.77,1}}
function M.positive(n)return type(n)=='number' and n==n and n>0 and n<math.huge end
function M.threshold(threshold,index)return index==1 and threshold<=0 and 1 or threshold end
function M.tier(thresholds,value,eligible)
 if eligible==false or not M.positive(value)then return 0 end
 local earned=0
 for index,threshold in ipairs(thresholds)do if value>=M.threshold(threshold,index)then earned=index end end
 return earned
end
return M
