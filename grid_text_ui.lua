-- Presentation only: recognize map-grid tokens, never search item/quest catalogs.
local Layout=require('tracker_layout')
local M={}
local cache,queue={},{}
local labels={item=true,mission=true,model=true,version=true,code=true,id=true,sku=true}
local function coordinate(s)
    local column,row=s:match('^([A-P])%-(%d+)$')
    local n=tonumber(row)
    return column and n and n>=1 and n<=16 and tostring(n)==row
end
function M.spans(value)
    local s=tostring(value or '')
    if cache[s] then return cache[s] end
    local spans={};local pos=1
    while true do
        local first,last=s:find('[A-Z]%-%d+',pos)
        if not first then break end
        local before,after=s:sub(first-1,first-1),s:sub(last+1,last+1)
        local prior=spans[#spans]
        local range=before=='-' and prior and prior.last==first-2
        local next_grid=after=='-' and s:match('^([A-P]%-%d+)',last+2)
        local label=s:sub(1,first-1):lower():match('(%a+)%s*[:#]?%s*$')
        if coordinate(s:sub(first,last)) and (not before:match('[%w_%-]') or range)
            and not after:match('[%w_]') and (after~='-' or coordinate(next_grid or ''))
            and not labels[label] then
            spans[#spans+1]={first=first,last=last}
        end
        pos=last+1
    end
    -- Bounded by rendered strings, not by the full guide or item catalog.
    if #queue==256 then cache[table.remove(queue,1)]=nil end
    queue[#queue+1]=s;cache[s]=spans
    return spans
end
-- Classify the ORIGINAL text, then project onto the existing measured lines.
-- This preserves the legacy wrap, including UTF-8 glyphs, and colors fragments
-- of a coordinate split at extreme widths without inventing new token matches.
function M.project(value,lines)
    local s=tostring(value or '');local spans=M.spans(s)
    local result={};local source,index=1,1;local clipped=false
    if #spans==0 then
        for n,line in ipairs(lines)do result[n]={{text=line,grid=false}}end
        return result
    end
    for n,line in ipairs(lines) do
        local parts={};local start,previous=1,nil
        for byte=1,#line do
            local char=line:sub(byte,byte);local grid=false
            if not char:match('%s') and not clipped then
                while s:sub(source,source):match('%s') do source=source+1 end
                if s:sub(source,source)==char then
                    while spans[index] and spans[index].last<source do index=index+1 end
                    grid=spans[index]~=nil and spans[index].first<=source
                    source=source+1
                else clipped=true end -- compact ellipsis is never a grid token.
            end
            if previous~=nil and previous~=grid then
                parts[#parts+1]={text=line:sub(start,byte-1),grid=previous};start=byte
            end
            previous=grid
        end
        if previous~=nil then parts[#parts+1]={text=line:sub(start),grid=previous}end
        if #parts==0 then parts[1]={text='',grid=false}end
        result[n]=parts
    end
    return result
end
function M.line(imgui,parts,accent,measure)
    local draw=imgui.TextUnformatted or imgui.Text
    if #parts==1 and not parts[1].grid then
        draw(parts[1].text)
        return type(imgui.IsItemClicked)=='function' and imgui.IsItemClicked(0)
    end
    local capable=type(imgui.SameLine)=='function' and type(imgui.PushStyleColor)=='function' and type(imgui.PopStyleColor)=='function'
        and type(imgui.BeginGroup)=='function' and type(imgui.EndGroup)=='function'
    if not capable then
        local text={};for _,part in ipairs(parts)do text[#text+1]=part.text end
        draw(table.concat(text))
        return type(imgui.IsItemClicked)=='function' and imgui.IsItemClicked(0)
    end
    local left=type(measure)=='function' and type(imgui.GetCursorPosX)=='function'
        and type(imgui.SetCursorPosX)=='function' and imgui.GetCursorPosX()
    local prefix=''
    imgui.BeginGroup()
    local clicked=false
    for n,part in ipairs(parts)do
        if n>1 then imgui.SameLine(0,0)end
        -- SameLine alone sums rounded item widths. Measure from the original
        -- line origin so several colored tokens cannot accumulate layout drift.
        if type(left)=='number' then imgui.SetCursorPosX(left+measure(prefix))end
        if part.grid then imgui.PushStyleColor(0,accent)end
        draw(part.text)
        if type(imgui.IsItemClicked)=='function' and imgui.IsItemClicked(0)then clicked=true end
        if part.grid then imgui.PopStyleColor()end
        prefix=prefix..part.text
    end
    imgui.EndGroup()
    return clicked
end
local function number(value)
    if type(value)=='number'then return value end
    local ok,n=pcall(function()return value.x or value[1]end)
    return ok and n or nil
end
-- For journal-local supplementary instructions which previously used TextWrapped.
-- Missing measurement/inline support falls back to the original wrapped text.
function M.wrapped(imgui,color,accent,value)
    local s=tostring(value or '')
    local width=type(imgui.GetContentRegionAvail)=='function' and number(imgui.GetContentRegionAvail())
    local function measure(text)return number(imgui.CalcTextSize(text))end
    local top=type(imgui.GetCursorPosY)=='function' and imgui.GetCursorPosY()
    local height=type(imgui.GetTextLineHeight)=='function' and imgui.GetTextLineHeight()
    imgui.PushStyleColor(0,color)
    if type(imgui.CalcTextSize)=='function' and type(imgui.GetCursorPosX)=='function' and type(imgui.SetCursorPosX)=='function'
        and type(imgui.TextUnformatted or imgui.Text)=='function' and type(imgui.SameLine)=='function'
        and type(imgui.BeginGroup)=='function' and type(imgui.EndGroup)=='function' and type(imgui.SetCursorPosY)=='function'
        and type(top)=='number' and top==top and type(height)=='number' and height==height and height>0
        and type(width)=='number' and width==width and width>0 and (measure('M') or 0)>0 then
        local left=imgui.GetCursorPosX()
        local lines=Layout.lines(s,width,measure);local parts=M.project(s,lines)
        -- One wrapped item, not one ItemSpacing gap per line. The outer group
        -- retains the original paragraph-wide hover area for help/tooltips.
        imgui.BeginGroup()
        for n in ipairs(lines)do
            imgui.SetCursorPosY(top+(n-1)*height);imgui.SetCursorPosX(left)
            M.line(imgui,parts[n],accent,measure)
        end
        imgui.EndGroup()
    else imgui.TextWrapped(s)end
    imgui.PopStyleColor()
end
return M
