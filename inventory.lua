local M={}
-- Temporary items (container 3) cannot be normal crafting/trade materials.
M.bags={{0,'INV'},{1,'SAFE'},{2,'STOR'},{4,'LOCK'},{5,'SAT'},{6,'SACK'},{7,'CASE'},{8,'WR1'},{9,'SAFE2'},{10,'WR2'},{11,'WR3'},{12,'WR4'},{13,'WR5'},{14,'WR6'},{15,'WR7'},{16,'WR8'}}
function M.scan(inv)
    local counts={_main={},_locations={},_unavailable={},_xp_instances={},_garden_instances={},_shell_instances={},_bed_instances={}}
    local before_ok,before=pcall(function() return inv:GetContainerUpdateCounter() end)
    for _,bag in ipairs(M.bags) do
        local values={};local xp_instances={};local garden_instances={};local shell_instances={};local bed_instances={}
        local ok,err=pcall(function()
            local capacity=inv:GetContainerCountMax(bag[1])
            if type(capacity)~='number' or capacity<0 or capacity>80 or capacity%1~=0 then error('container unavailable') end
            if bag[1]==0 then
                if capacity==0 then error('inventory not available') end
                counts._main_capacity=capacity
            end
            for slot=1,capacity do
                local item=inv:GetContainerItem(bag[1],slot)
                if item and item.Id and item.Id>0 and item.Count and item.Count>0 then
                    values[item.Id]=(values[item.Id] or 0)+item.Count
                    if (bag[1]==1 or bag[1]==9) and item.Id>=4 and item.Id<=6 then
                        bed_instances[#bed_instances+1]={id=item.Id,bag=bag[1],slot=slot,extra=item.Extra}
                    end
                    if item.Id>=513 and item.Id<=515 then shell_instances[#shell_instances+1]={id=item.Id,flags=item.Flags,extra=item.Extra}end
                    if item.Id>=15761 and item.Id<=15763 then
                        xp_instances[#xp_instances+1]={id=item.Id,bag=bag[1],slot=slot,extra=item.Extra}
                    end
                    if (bag[1]==1 or bag[1]==9) and item.Id>=216 and item.Id<=221 then
                        garden_instances[#garden_instances+1]={id=item.Id,bag=bag[1],slot=slot,extra=item.Extra}
                    end
                end
            end
        end)
        if not ok and bag[1]==0 then return nil,tostring(err) end
        if not ok then counts._unavailable[#counts._unavailable+1]=bag[2]
        else
            for _,entry in ipairs(xp_instances)do counts._xp_instances[#counts._xp_instances+1]=entry end
            for _,entry in ipairs(garden_instances)do counts._garden_instances[#counts._garden_instances+1]=entry end
            for _,entry in ipairs(bed_instances)do counts._bed_instances[#counts._bed_instances+1]=entry end
            for _,entry in ipairs(shell_instances)do counts._shell_instances[#counts._shell_instances+1]=entry end
            for id,n in pairs(values) do
                counts[id]=(counts[id] or 0)+n
                counts._locations[id]=counts._locations[id] or {}
                counts._locations[id][bag[1]]=n
                if bag[1]==0 then counts._main[id]=n end
            end
        end
    end
    local after_ok,after=pcall(function() return inv:GetContainerUpdateCounter() end)
    if before_ok and after_ok and before~=after then return nil,'Inventory changed during scan; retrying' end
    return counts
end
function M.main(counts) return counts and (counts._main or counts) or nil end
function M.location(counts,id)
    local rows={};local locations=counts and counts._locations and counts._locations[id]
    if not locations then return '' end
    for _,bag in ipairs(M.bags) do
        if locations[bag[1]] then rows[#rows+1]=bag[2]..':'..locations[bag[1]] end
    end
    return table.concat(rows,' ')
end
function M.ready_label(ready,main_ready)
    if not ready then return 'Collect items' end
    return main_ready==false and 'OWNED | MOVE' or 'READY | INV'
end
function M.requirements(req,counts,mode)
    local rows,ready,any,one_ready={},true,false,false
    local main_ready,one_main=true,false
    local main=M.main(counts)
    for key,needed in pairs(req or {}) do
        any=true
        local have=counts and (counts[tonumber(key)] or 0) or nil
        local main_have=main and (main[tonumber(key)] or 0) or nil
        if not main_have or main_have<needed then main_ready=false else one_main=true end
        rows[#rows+1]={main_have=main_have,id=tonumber(key),need=needed,have=have,missing=have and math.max(0,needed-have) or nil}
        if not have or have<needed then ready=false else one_ready=true end
    end
    table.sort(rows,function(a,b) return a.id<b.id end)
    return rows,any and ((mode=='any' and one_ready) or (mode~='any' and ready)),any and ((mode=='any' and one_main) or (mode~='any' and main_ready))
end
return M
