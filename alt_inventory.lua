-- Read-only adapter for ThornyFFXI/FindAll's Ashita v4 disk cache.
-- Never executes cache contents or merges offline counts into live inventory.
local I=require('inventory')
local M={characters={},errors={},last_scan=0,owner=nil,status='Not scanned'}
M.file_size=20+16*81*44+4096
-- Parsed snapshots stay separate from live inventory. Metadata is only a hint:
-- even unchanged files are reread within 60 seconds (plus scan scheduling delay).
local cache,cache_folder,cache_adapter={},nil,nil
local cache_limit,refresh_seconds,refresh_slot=64,60,0
local function clear_cache() cache={};cache_folder=nil;cache_adapter=nil;refresh_slot=0 end
local function u16(s,p) local a,b=s:byte(p,p+1);return a+b*256 end
local function u32(s,p) return u16(s,p)+u16(s,p+2)*65536 end
local function finite(n) return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
function M.ensure(c)
    c.alt_inventory=c.alt_inventory or {};local p=c.alt_inventory
    p.selected=type(p.selected)=='table' and p.selected or {}
    if type(p.enabled)~='table' then p.enabled={true} end
    if type(p.max_age_days)~='table' or not finite(p.max_age_days[1]) then p.max_age_days={7} end
    p.max_age_days[1]=math.max(1,math.min(365,math.floor(p.max_age_days[1])))
    return p
end
function M.parse(bytes,filename,mtime)
    if type(bytes)~='string' or #bytes~=M.file_size then return nil,'Unsupported / incomplete FindAll cache size' end
    local name=bytes:sub(1,16):match('^([A-Za-z]+)%z')
    local id=u32(bytes,17)
    if not name or #name<3 or #name>15 then return nil,'Invalid character header' end
    local file_name,file_id=(filename or ''):match('^([A-Za-z]+)_(%d+)%.bin$')
    if not file_name or file_name:lower()~=name:lower() or tonumber(file_id)~=id then return nil,'Filename / header mismatch' end
    local out={name=name,id=id,key=name:lower()..'_'..id,mtime=mtime,counts={_locations={}},source='FindAll'}
    local pos=21
    for _,bag in ipairs(I.bags) do
        for slot=0,80 do
            if u16(bytes,pos+2)~=slot then return nil,'Unsupported item layout / slot index' end
            local item,n=u16(bytes,pos),u32(bytes,pos+4)
            if slot>0 and item>0 and n>0 then
                if n>99999 then return nil,'Invalid item quantity' end
                out.counts[item]=(out.counts[item] or 0)+n
                local locations=out.counts._locations;locations[item]=locations[item] or {}
                locations[item][bag[1]]=(locations[item][bag[1]] or 0)+n
            end
            pos=pos+44
        end
    end
    return out
end
function M.reset() clear_cache();M.characters={};M.errors={};M.last_scan=0;M.owner=nil;M.status='Not scanned' end
function M.age(row,now)
    now=now or os.time()
    if not finite(row.mtime) or row.mtime<=0 then return nil,'age unknown' end
    if row.mtime>now+5 then return nil,'timestamp ahead of clock' end
    local seconds=math.max(0,now-row.mtime)
    local label=seconds<60 and '<1m old' or seconds<3600 and (math.floor(seconds/60)..'m old') or seconds<86400 and (math.floor(seconds/3600)..'h old') or (math.floor(seconds/86400)..'d old')
    return seconds,label
end
local metadata_reader
local function file_metadata(path)
    if metadata_reader==nil then
        local fok,ffi=pcall(require,'ffi')
        if fok and ffi.os=='Windows' then
            -- Keep FILETIME halves intact in the identity: converting the full
            -- 64-bit value to a Lua number loses subsecond change information.
            local ok,reader=pcall(function()
                if not pcall(ffi.typeof,'PQ_CACHE_FILE_INFO') then
                    ffi.cdef[[
                        typedef struct { uint32_t lo; uint32_t hi; } PQ_CACHE_FILETIME;
                        typedef struct { uint32_t attributes; PQ_CACHE_FILETIME created,accessed,written; uint32_t size_hi,size_lo; } PQ_CACHE_FILE_INFO;
                        int __stdcall GetFileAttributesExA(const char*, int, void*);
                    ]]
                end
                local kernel=ffi.load('kernel32')
                return function(p)
                    local data=ffi.new('PQ_CACHE_FILE_INFO[1]')
                    if kernel.GetFileAttributesExA(p,0,data)==0 then return nil end
                    local d=data[0];local hi,lo=tonumber(d.written.hi),tonumber(d.written.lo)
                    return {mtime=math.floor((hi*4294967296+lo)/10000000-11644473600),
                        size=tonumber(d.size_hi)*4294967296+tonumber(d.size_lo),
                        key=table.concat({hi,lo,tonumber(d.created.hi),tonumber(d.created.lo),tonumber(d.attributes)},':')}
                end
            end)
            if ok then metadata_reader=reader end
        end
        if not metadata_reader then
            local ok,lfs=pcall(require,'lfs')
            if ok and type(lfs.attributes)=='function' then
                metadata_reader=function(p)
                    local a=lfs.attributes(p);if not a then return nil end
                    return {mtime=a.modification,size=a.size,key=table.concat({tostring(a.change),tostring(a.dev),tostring(a.ino),tostring(a.mode)},':')}
                end
            end
        end
        metadata_reader=metadata_reader or false
    end
    if metadata_reader then local ok,value=pcall(metadata_reader,path);if ok then return value end end
end
local function read_metadata(adapter,path)
    local raw
    if adapter then
        -- stat supplies {mtime, size, key}; mtime-only adapters still work, but
        -- cannot skip reads. key is optional extra identity/precision metadata.
        if adapter.stat then raw=adapter.stat(path)
        elseif adapter.mtime then raw={mtime=adapter.mtime(path)} end
    else raw=file_metadata(path) end
    raw=type(raw)=='table' and raw or {}
    -- Copy the scalar fields; an adapter must not mutate a saved stamp in place.
    return {mtime=finite(raw.mtime) and raw.mtime or nil,
        size=finite(raw.size) and raw.size>=0 and raw.size%1==0 and raw.size or nil,
        key=type(raw.key)=='string' and raw.key or nil}
end
local function same_metadata(a,b)
    return a.mtime==b.mtime and a.size==b.size and a.key==b.key
end
local function published_row(row,stamp)
    -- Per-scan age/ambiguity belongs to the published row, not a prior snapshot.
    return {name=row.name,id=row.id,key=row.key,mtime=stamp.mtime,counts=row.counts,source=row.source}
end
function M.scan(c,core,owner,now,adapter)
    now=now or os.time();local p=M.ensure(c)
    owner=type(owner)=='string' and owner:lower() or nil
    if not owner or owner=='' then M.reset();M.status='Waiting for character';return end
    if M.owner~=owner then M.reset();M.owner=owner end
    if not p.enabled[1] then clear_cache();M.characters={};M.errors={};M.last_scan=0;M.status='Alt stock disabled';return end
    local force=M.last_scan==0 -- The existing Refresh button explicitly rereads.
    if not force and now>=M.last_scan and now-M.last_scan<10 then return end
    M.last_scan=now;M.characters={};M.errors={}
    local ok,err=pcall(function()
        local folder=core:GetInstallPath():gsub('[/\\]+$','')..'/config/plugins/findall/cache/'
        if cache_folder~=folder or cache_adapter~=adapter then clear_cache();cache_folder=folder;cache_adapter=adapter end
        local files=adapter and adapter.list(folder) or ashita.fs.get_directory(folder,'*.bin',false)
        local seen,next_cache,next_count={},{},0
        for _,path in pairs(files or {}) do
            if type(path)=='string' then
                local base=path:match('([^/\\]+)$')
                if base and base:match('^[A-Za-z]+_%d+%.bin$') and not seen[base:lower()] then
                    seen[base:lower()]=true
                    local full=folder..base;local entry=cache[full]
                    local stamp=read_metadata(adapter,full);local row,why
                    local reuse=not force and entry and now>=entry.checked and now<entry.refresh_at
                        and stamp.mtime and stamp.mtime>0 and stamp.size==M.file_size and same_metadata(stamp,entry.stamp)
                    if reuse then row,why=entry.row,entry.why
                    else
                        local data
                        if adapter then data=adapter.read(full)
                        else local f=io.open(full,'rb');if f then data=f:read(M.file_size+1);f:close() end end
                        local after=read_metadata(adapter,full)
                        if not same_metadata(stamp,after) then
                            entry=nil;why='Cache changed during read; retrying'
                        else
                            -- Full byte equality is safe even with unavailable or
                            -- coarse metadata, and avoids repeated parsing on refresh.
                            if entry and type(data)=='string' and entry.bytes==data then row,why=entry.row,entry.why
                            else row,why=M.parse(data,base,stamp.mtime) end
                            local phase=entry and entry.phase
                            if not phase then phase=refresh_slot*10;refresh_slot=(refresh_slot+1)%6 end
                            if type(data)=='string' and #data<=M.file_size+1 then
                                entry={bytes=data,row=row,why=why,stamp=stamp,checked=now,phase=phase,
                                    refresh_at=now+refresh_seconds-((now-phase)%refresh_seconds)}
                            else entry=nil end
                        end
                    end
                    -- Rebuild from this listing, pruning deleted/renamed files.
                    -- The cap bounds retained raw bytes to 64 * (file_size + 1).
                    if entry and next_count<cache_limit then next_cache[full]=entry;next_count=next_count+1 end
                    if row then row=published_row(row,stamp) end
                    if row and row.name:lower()~=owner then M.characters[#M.characters+1]=row
                    elseif not row then M.errors[#M.errors+1]=base..': '..(why or 'Unreadable cache') end
                end
            end
        end
        cache=next_cache
    end)
    if not ok then clear_cache();M.characters={};M.status='FindAll cache unavailable';M.errors[#M.errors+1]=tostring(err);return end
    -- Old ID=0 files and duplicate character names must not double-count stock.
    local names={};for _,r in ipairs(M.characters) do names[r.name:lower()]=(names[r.name:lower()] or 0)+1 end
    for _,r in ipairs(M.characters) do r.ambiguous=names[r.name:lower()]>1 end
    table.sort(M.characters,function(a,b)return a.key<b.key end)
    M.status=#M.characters..' cached alt character'..(#M.characters==1 and '' or 's')
end
function M.attach(c,counts)
    if counts then local p=M.ensure(c);counts._alts={characters=p.enabled[1] and M.characters or {},selected=p.selected,max_age_days=p.max_age_days[1]} end
    return counts
end
function M.stock(counts,id,now)
    local out={total=0,usable=0,rows={}};local meta=counts and counts._alts
    if not meta then return out end
    local item=require('item_catalog').get(id);out.ex=item and item.ex==true;out.unknown=item==nil
    for _,r in ipairs(meta.characters or {}) do
        local n=r.counts[id] or 0
        if n>0 then
            local age,label=M.age(r,now);local selected=meta.selected[r.key]==true
            local fresh=age~=nil and age<=(meta.max_age_days or 7)*86400
            local usable=selected and fresh and not out.ex and not out.unknown
            out.total=out.total+n;if usable then out.usable=out.usable+n end
            out.rows[#out.rows+1]={name=r.name,key=r.key,count=n,locations=I.location(r.counts,id),age=label,selected=selected,fresh=fresh,
                usable=usable,ambiguous=r.ambiguous,character_id=r.id}
        end
    end
    -- A duplicated name needs exactly one selected cache, otherwise no deductions.
    local chosen={}
    for _,r in ipairs(meta.characters or {}) do if meta.selected[r.key] then chosen[r.name:lower()]=(chosen[r.name:lower()] or 0)+1 end end
    for _,r in ipairs(out.rows) do if r.usable and chosen[r.name:lower()]>1 then out.usable=out.usable-r.count;r.usable=false;r.duplicate=true end end
    return out
end
return M
