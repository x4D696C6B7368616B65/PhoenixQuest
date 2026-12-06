-- Shared read-only same-zone party snapshot.
local M={}
local int=require('mastery').integer
local function name(s)return type(s)=='string' and #s>=3 and #s<=15 and s:match('^[A-Za-z]+$')~=nil end
function M.context(core,settings)
    local ctx=require('fame').context(core,settings);if not ctx then return end
    local ok,members=pcall(function()
        local party=core:GetMemoryManager():GetParty();local out={};local seen,names={},{}
        for index=0,17 do
            local active=party:GetMemberIsActive(index);local who=party:GetMemberName(index);local id=party:GetMemberServerId(index)
            if (active==true or active==1) and name(who) and int(id,1,4294967295) and not seen[id] and not names[who:lower()] and party:GetMemberZone(index)==ctx.zone then
                local job,level,sub,sublevel=0,0,0,0
                pcall(function()job=party:GetMemberMainJob(index);level=party:GetMemberMainJobLevel(index);sub=party:GetMemberSubJob(index);sublevel=party:GetMemberSubJobLevel(index)end)
                out[#out+1]={name=who,id=id,job=int(job,1,20) and job or 0,level=int(level,1,99) and level or 0,
                    sub=int(sub,1,20) and sub or 0,sublevel=int(sublevel,1,99) and sublevel or 0,party=math.floor(index/6)+1}
                seen[id]=true;names[who:lower()]=true
            end
        end
        if not seen[tonumber(ctx.owner:match('^(%d+):'))]then return end
        table.sort(out,function(a,b)return a.name:lower()<b.name:lower()end);return out
    end)
    if ok and members then ctx.members=members;return ctx end
end
return M
