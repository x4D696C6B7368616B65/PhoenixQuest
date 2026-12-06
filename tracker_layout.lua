-- Pixel-measured wrapping shared by left/right alignment; English order stays intact.
local M={}
-- Compact only presentation; detailed views keep the source and confirmation notes.
function M.summary(value)
    local s=tostring(value or '')
    local replacements={
        {'rewards owned or recorded','owned'},
        {'Seasonal check-in; event not confirmed','Event unconfirmed'},
        {'Active (your confirmation)','Active'},
        {'Inactive (your confirmation)','Inactive'},
        {'OP SERVICE CLOSED | treants still standing (your report)','Teleports blocked (reported)'},
        {'OP TELEPORTS BLOCKED | treants still standing (your report)','Teleports blocked (reported)'},
        {'OP service open (your confirmation)','Teleports open'},
        {'OP teleports open (your confirmation)','Teleports open'},
        {'OP service status unknown; check whether all 12 treants are defeated','Teleports unconfirmed'},
        {'OP teleport status unknown; check whether all 12 treants are defeated','Teleports unconfirmed'},
        {'personal checks','checks'},
        {'Cooldown not recorded','Cooldown unknown'},
        {'CHECK | unlock not yet observed','Unlock unknown'},
    }
    for _,pair in ipairs(replacements) do
        local start,finish=s:find(pair[1],1,true)
        if start then s=s:sub(1,start-1)..pair[2]..s:sub(finish+1) end
    end
    for _,prefix in ipairs({'HERE | ','SAME CITY | ','SAME REGION | ','HOME NATION | '}) do
        if s:sub(1,#prefix)==prefix then s=s:sub(#prefix+1);break end
    end
    s=s:gsub(' | Next: %d+','')
    s=s:gsub('^Current | (%d+/%d+ Steps Checked)$','%1')
    s=s:gsub('^CURRENT | (%d+/%d+ Steps Checked)$','%1')
    return (s:gsub('(%d+) / (%d+)','%1/%2'))
end
-- Use only for compact advisory rows. The full instruction remains in Help.
function M.single_line(value,width,measure)
    local s=tostring(value or ''):gsub('[\r\n]+',' ')
    if measure(s)<=width then return s end
    local suffix='...';local chars={}
    for char in s:gmatch('[%z\1-\127\194-\244][\128-\191]*') do chars[#chars+1]=char end
    while #chars>0 and measure(table.concat(chars)..suffix)>width do chars[#chars]=nil end
    return measure(suffix)<=width and table.concat(chars)..suffix or ''
end
function M.destination(row)
    local location=row.location
    if not location then return nil end
    local npc,grid,zone=location:match('^(.-) (%([A-Z]%-%d+%)) | (.+)$')
    if npc then return zone..' '..grid..' | '..npc end
    return location
end
function M.lines(value,width,measure)
    local result={};width=math.max(1,width)
    for paragraph in (tostring(value)..'\n'):gmatch('(.-)\n') do
        local line=''
        for word in paragraph:gmatch('%S+') do
            local candidate=line=='' and word or line..' '..word
            if line~='' and measure(candidate)>width then result[#result+1]=line;line='' end
            if measure(word)>width then
                -- Split long tokens on UTF-8 character boundaries, never within a glyph.
                for char in word:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
                    if line~='' and measure(line..char)>width then result[#result+1]=line;line='' end
                    line=line..char
                end
            else line=line=='' and word or line..' '..word end
        end
        result[#result+1]=line
    end
    return result
end
return M
