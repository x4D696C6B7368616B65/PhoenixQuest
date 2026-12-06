-- Presentation-only reduction of exact generic source boilerplate.
-- Unknown and actionable notes pass through unchanged; canonical data is retained.
local M={}
function M.compact(detail)
    if type(detail)~='string' then return '' end
    local s=detail
    s=s:gsub('Drop reference; spawn conditions and live rate not checked%.','')
    s=s:gsub('Reward reference; prerequisites, choices and quest steps apply%.','')
    local price=s:match('^Base reference (%d+) gil; fame, era stock and shop conditions can change availability and price%.$')
    if price then return 'Estimated price: '..price..' gil' end
    s=s:gsub('%s*|%s*$',''):gsub('^%s*|%s*',''):gsub('^%s+',''):gsub('%s+$','')
    return s
end
return M
