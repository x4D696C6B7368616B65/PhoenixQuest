-- Rank activity days use Japan Standard Time, independent of the host timezone.
local M={offset=9*3600}
local function leap(y)return y%4==0 and (y%100~=0 or y%400==0)end
-- Accept calendar keys only. Do not guess whether other numbers are timestamps
-- or day counters. Compact YYYYMMDD keys can be recovered without losing totals.
function M.key(value)
    if type(value)=='number' then
        if value~=value or value%1~=0 or value<10101 or value>99991231 then return end
        value=string.format('%08d',value)
    end
    if type(value)~='string' then return end
    local y,m,d=value:match('^(%d%d%d%d)%-(%d%d)%-(%d%d)$')
    if not y then y,m,d=value:match('^(%d%d%d%d)(%d%d)(%d%d)$')end
    y,m,d=tonumber(y),tonumber(m),tonumber(d)
    if not y or y<1 or m<1 or m>12 then return end
    local days=({31,leap(y) and 29 or 28,31,30,31,30,31,31,30,31,30,31})[m]
    if d<1 or d>days then return end
    return string.format('%04d-%02d-%02d',y,m,d)
end
-- Convert Unix days directly to a Gregorian date. os.date is supplied/extended
-- by the host; a non-string result must never reach saved-key comparisons.
local function date(day)
    local z=day+719468;local era=math.floor(z/146097)
    local doe=z-era*146097
    local yoe=math.floor((doe-math.floor(doe/1460)+math.floor(doe/36524)-math.floor(doe/146096))/365)
    local y=yoe+era*400;local doy=doe-(365*yoe+math.floor(yoe/4)-math.floor(yoe/100))
    local mp=math.floor((5*doy+2)/153);local d=doy-math.floor((153*mp+2)/5)+1
    local m=mp+(mp<10 and 3 or -9);if m<=2 then y=y+1 end
    return string.format('%04d-%02d-%02d',y,m,d)
end
function M.day(now)return date(math.floor(((now or os.time())+M.offset)/86400))end
function M.week(now)
    local day=math.floor(((now or os.time())+M.offset)/86400)
    return date(day-(day+3)%7)
end
return M
