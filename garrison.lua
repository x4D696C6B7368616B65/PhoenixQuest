-- Item opportunities, separate from quest journal IDs and eligibility.
local I=require('inventory')
local M={rows=require('garrison_data'),definitions={}}
local by_key={}
for _,r in ipairs(M.rows) do
    by_key[r.key]=r
    M.definitions[r.key]={kind='event',event='garrison',name='Garrison: '..r.area,
        mode='all',repeatable=true,relationship_only=true,items={[tostring(r.item)]=1},names={[r.item]=r.item_name},
        note='Garrison trigger for '..r.area..'. '..(r.cap==99 and 'Uncapped' or 'Level '..r.cap..' cap')..'; public default maximum '..r.max_members..' players. Trade to the outpost Conquest guard. Entry conditions and live server settings still need checking.'}
end
function M.ensure(c)
    c.garrison=c.garrison or {};local p=c.garrison
    p.tracked=type(p.tracked)=='table' and p.tracked or {}
    if type(p.max_members)~='table' or type(p.max_members[1])~='number' or p.max_members[1]~=math.floor(p.max_members[1]) or p.max_members[1]<0 or p.max_members[1]>18 then p.max_members={0} end
    return p
end
function M.track(c,key,value)
    if not by_key[key] then return false end
    local p=M.ensure(c);p.tracked[key]=value==true or nil;return true
end
function M.status(c,key,counts)
    local r=by_key[key];if not r then return nil end
    local p=M.ensure(c);local main=I.main(counts)
    local owned=counts and (counts[r.item] or 0) or nil
    local held=main and (main[r.item] or 0)>0 or false
    local limit=p.max_members[1]>0 and p.max_members[1] or r.max_members
    return {row=r,tracked=p.tracked[key]==true,owned=owned,held=held,
        summary=(r.cap==99 and 'Uncapped' or 'Lv. '..r.cap..' cap')..' | Max '..limit..(p.max_members[1]>0 and ' (confirmed)' or ' (reference)'),
        possession=owned==nil and 'Inventory unknown' or held and 'Trigger in Inventory' or owned>0 and 'Trigger owned — move to Inventory' or 'Trigger not in known bags',
        eligibility='Entry not checked'}
end
function M.draw(imgui,ctx,key)
    local s=M.status(ctx.config,key,ctx.counts);if not s then return end
    imgui.TextWrapped(s.summary)
    imgui.TextWrapped(s.possession..' | '..s.eligibility)
    imgui.TextWrapped('Trade '..s.row.item_name..' to the Conquest guard at the '..s.row.area..' outpost.'..
        (s.row.permit_note and ('\n'..s.row.permit_note) or ''))
    local p=M.ensure(ctx.config)
    if imgui.Button((s.tracked and 'Stop tracking Garrison##' or 'Track Garrison##')..key) then M.track(ctx.config,key,not s.tracked);ctx.save() end
    if imgui.CollapsingHeader('Garrison entry checks / reference settings') then
        imgui.TextWrapped('Public Phoenix defaults: the initiating player needs nation rank 2 and an outpost held by their nation. No Level Sync / level restriction on participating members. The initiator has a once-per-Conquest-tally lockout; the zone has a 30-minute lockout. These checks are not read by this addon.')
        if imgui.InputInt('Confirmed max players (0 = reference)',p.max_members) then p.max_members[1]=math.max(0,math.min(18,p.max_members[1]));ctx.save() end
        imgui.TextWrapped('This override is your own confirmed server value. A trigger item alone does not establish entry eligibility, event availability or a fresh lockout.')
    end
end
return M
