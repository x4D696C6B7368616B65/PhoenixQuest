-- Passive 0x05E snapshot. Layout references: Windower fields and LSB 0x05e_conquest.
local M={regions={'Ronfaure','Zulkheim','Norvallen','Gustaberg','Derfland','Sarutabaruta','Kolshushu','Aragoneu','Fauregandi','Valdeaunia','Qufim',"Li'Telor",'Kuzotz','Vollbow','Elshimo Lowlands','Elshimo Uplands',"Tu'Lia",'Movalpolos','Tavnazian Archipelago'},nations={"San d'Oria",'Bastok','Windurst'},ttl=1800}
function M.reset() M.owners={};M.ranks={};M.seen=nil;M.nation=nil;M.alliance=nil end
M.reset()
function M.ensure(config)
    config.conquest=config.conquest or {regions={},ranks={}}
    config.conquest.regions=config.conquest.regions or {}
    config.conquest.ranks=config.conquest.ranks or {}
    for i=1,#M.regions do config.conquest.regions[tostring(i)]=config.conquest.regions[tostring(i)] or {0} end
    for i=0,2 do config.conquest.ranks[tostring(i)]=config.conquest.ranks[tostring(i)] or {0} end
end
function M.ingest(e,now)
    if e.id~=0x05E or e.injected or e.blocked or type(e.data)~='string' or #e.data<0x66 then return false end
    if e.size and (e.size<0x66 or e.size>#e.data) then return false end
    local owners,ranks={},{}
    for i=1,19 do
        local value=e.data:byte(0x1D+(i-1)*4+1)
        if value==0 then owners[i]=-1 elseif value>=1 and value<=4 then owners[i]=value-1 end
    end
    local balance=e.data:byte(5)
    for nation=0,2 do
        local rank=math.floor(balance/4^nation)%4
        if rank>=1 and rank<=3 then ranks[nation]=rank end
    end
    local alliance=e.data:byte(6)
    M.alliance=({[0]=true,[3]=true,[5]=true,[6]=true})[alliance] and alliance or nil
    M.owners=owners;M.ranks=ranks;M.seen=now or os.time();return true
end
function M.refresh(core)
    local ok,value=pcall(function()
        local player=core:GetMemoryManager():GetPlayer()
        if player:GetMainJobLevel()<=0 or player:GetIsZoning()~=0 then return nil end
        return player:GetNation()
    end)
    M.nation=ok and type(value)=='number' and value>=0 and value<=2 and value or nil
end
function M.fresh(now) return M.seen~=nil and (now or os.time())>=M.seen and (now or os.time())-M.seen<=M.ttl end
function M.owner(config,region,now)
    M.ensure(config)
    if type(region)~='number' or region%1~=0 or not M.regions[region] then return nil,'?' end
    local mode=config.conquest.regions[tostring(region)][1]
    if mode>0 then return mode-2,'Manual' end -- 1 neutral, 2 Sandy, 3 Bastok, 4 Windurst, 5 beastmen
    if M.fresh(now) then return M.owners[region],'Live' end
    return nil,'?'
end
function M.owner_label(owner)
    if owner==nil then return 'Unknown' end
    if owner==-1 then return 'Neutral' end
    if owner==3 then return 'Beastmen' end
    return M.nations[owner+1] or 'Unknown'
end
function M.set_owner(config,region,nation)
    M.ensure(config)
    if type(region)~='number' or region%1~=0 or not M.regions[region] then return false end
    if nation~=nil and (type(nation)~='number' or nation%1~=0 or nation< -1 or nation>3) then return false end
    local mode=nation==nil and 0 or nation+2
    if config.conquest.regions[tostring(region)][1]==mode then return false end
    config.conquest.regions[tostring(region)][1]=mode;return true
end
function M.draw_region(imgui,config,source,suffix,save,now)
    if not source.region or not M.regions[source.region] then return end
    local owner,origin=M.owner(config,source.region,now)
    imgui.TextWrapped('Recorded owner: '..M.owner_label(owner)..' | '..origin)
    if origin=='Manual' then
        imgui.TextWrapped('A saved owner override is taking priority. Reset it to use a fresh conquest map.')
    elseif not M.fresh(now) then
        imgui.TextWrapped('No current conquest snapshot. Open /rmap; your location or citizenship does not establish region control.')
    end
    if source.nation~=nil and owner~=source.nation then
        imgui.TextWrapped('If the in-game map shows this nation controls the region, confirm that owner below. Seller prices remain visible.')
        if imgui.Button('Confirm '..M.nations[source.nation+1]..' owns '..M.regions[source.region]..'##owner_'..suffix) then
            if M.set_owner(config,source.region,source.nation) then save() end
        end
    end
    if config.conquest.regions[tostring(source.region)][1]~=0 then
        if imgui.Button('Use conquest map##owner_'..suffix) then
            if M.set_owner(config,source.region,nil) then save() end
        end
    end
end
function M.rank(config,nation,now)
    M.ensure(config)
    local mode=config.conquest.ranks[tostring(nation)][1]
    if mode>0 then return mode,'Manual' end
    if M.fresh(now) then return M.ranks[nation],'Live' end
    return nil,'?'
end
function M.rank_label(config,nation,now)
    local rank,origin=M.rank(config,nation,now)
    if rank==nil then return '?',origin end
    local tied=false
    for other=0,2 do
        if other~=nation and M.rank(config,other,now)==rank then tied=true end
    end
    return tostring(rank)..(tied and ' (tie)' or ''),origin
end
function M.vendor(source,config,now)
    local manual=false
    if source.region then
        local owner,origin=M.owner(config,source.region,now)
        if owner==nil then return '?','Conquest unknown; open /rmap' end
        if owner~=source.nation then return 'LOCKED','Recorded '..M.regions[source.region]..' owner: '..M.owner_label(owner)..'; requires '..M.nations[source.nation+1]..' ('..origin..'). Verify /rmap if the shop is open.' end
        manual=origin=='Manual'
    end
    if source.rank and source.rank<3 then
        local rank,origin=M.rank(config,source.nation,now)
        if rank==nil then return '?','Nation rank unknown; open /rmap' end
        if rank>source.rank then return 'LOCKED',M.nations[source.nation+1]..' needs rank '..source.rank..' or better ('..origin..')' end
        manual=manual or origin=='Manual'
        if source.citizen then
            if M.nation==nil then return '?','Citizenship unknown' end
            if M.nation~=source.nation then return 'LOCKED','Citizens only' end
        end
    end
    if source.uncertain then return '?',source.uncertain end
    return 'AVAILABLE',manual and 'Manual conquest override; stock not checked' or 'Listed conditions met; stock not checked'
end
return M
