-- Presentation-only paging. No references to live state are kept in the cursor.
local M={default=2,max=12,garden_id='__journal_garden',craft_id='__journal_collapsed_crafting'}
function M.limit(n)
    if type(n)=='number' and n==n and n%1==0 and n>=1 and n<=M.max then return n end
    return M.default
end
function M.height(count,line,screen)
    line=type(line)=='number' and line>0 and line<100 and line or 18
    local cap=type(screen)=='number' and screen>0 and math.min(400,screen*.46) or 360
    return math.floor(math.min(cap,16+M.limit(count)*line*7))
end
function M.cards(c,rows,garden,collapsed,order)
    local groups={travel={},objectives={},crafting={},garden={}}
    for _,r in ipairs(rows)do
        local name=order.section(r);local group=groups[name]
        group[#group+1]={id=r.id,section=name,row=r}
    end
    local crafts=#groups.crafting
    if collapsed and crafts>0 then groups.crafting={{id=M.craft_id,section='crafting'}} end
    if garden then groups.garden[1]={id=M.garden_id,section='garden'}end
    local cards={}
    for _,name in ipairs(order.sections(c))do
        for _,entry in ipairs(groups[name])do cards[#cards+1]=entry end
    end
    return cards,crafts
end
function M.window(cursor,cards,n,direction)
    n=M.limit(n)
    local pages=math.max(1,math.ceil(#cards/n))
    local p=math.min(pages,cursor.page or 1)
    local anchor=cursor.focus
    if anchor or p>1 or (cursor.size and cursor.size~=n) then
        local indices={};for i,e in ipairs(cards)do indices[e.id]=i end
        local at=anchor and indices[anchor]
        if not at then
            for _,id in ipairs(cursor.ids or {})do if indices[id] then at=indices[id];break end end
        end
        if at then p=math.floor((at-1)/n)+1 end
    end
    cursor.focus=nil
    if direction then p=(p-1+direction)%pages+1 end
    local first=(p-1)*n+1
    local ids,visible,shown={},{},{}
    for i=first,math.min(#cards,first+n-1)do
        local e=cards[i];ids[#ids+1]=e.id;visible[e.id]=true;shown[#shown+1]=e
    end
    local changed=p~=cursor.page or n~=cursor.size or ids[1]~=(cursor.ids and cursor.ids[1])
    cursor.page=p;cursor.size=n;cursor.ids=ids
    return {page=p,pages=pages,shown=shown,visible=visible,changed=changed}
end
return M
