-- Fixed local WAV paths; full Ember Strings repeats exactly once in one finite buffer.
local PCM=require('audio_pcm')
local M={files={'ui_01.wav','ui_02.wav','ui_03.wav','ui_04.wav','ui_05.wav','ui_06.wav','ui_07.wav','ui_08.wav','ui_09.wav','ui_10.wav'}}
local source=debug.getinfo(1,'S').source:gsub('\\','/')
local base=source:match('^@(.*/)')
local attempted,backend,stop_backend,clear_prepared=false,nil,nil,nil
local function load_backend()
    if attempted then return backend end;attempted=true
    local ok,ffi=pcall(require,'ffi');if not ok or ffi.os~='Windows'then return end
    local loaded=pcall(function()
        ffi.cdef[[int __stdcall PlaySoundA(const char*, void*, unsigned int);]]
        local winmm=ffi.load('winmm');local active,prepared,prepared_wav
        clear_prepared=function()prepared=nil;prepared_wav=nil end
        backend=function(wav)
            local buffer=prepared
            if prepared_wav~=wav then buffer=ffi.new('char[?]',#wav);ffi.copy(buffer,wav,#wav)end
            -- ASYNC | MEMORY | NODEFAULT | NOSTOP. Retain memory until stopped or replaced.
            if winmm.PlaySoundA(buffer,nil,0x17)==0 then return false end
            active=buffer;prepared=buffer;prepared_wav=wav;return true
        end
        stop_backend=function()
            if active==nil then return true end
            if winmm.PlaySoundA(nil,nil,0)==0 then return false end
            active=nil;return true
        end
    end)
    if not loaded then backend=nil;stop_backend=nil end
    return backend
end
function M.stop()
    if not stop_backend then return true end
    local ok,result=pcall(stop_backend);return ok and result==true
end
-- One bounded cache entry only: source + normalized single pass + optional two-pass WAV.
-- Files are checked on explicit playback, never during a draw/guard call.
local cache
function M.clear_cache()cache=nil;if clear_prepared then clear_prepared()end end
function M.cache_bytes()
    return cache and (#cache.source+#cache.single+(cache.twice and #cache.twice or 0)) or 0
end
function M.prepare(id,volume,repeat_once,short_only)
    if type(id)~='number' or id%1~=0 or not M.files[id]then return nil,'Unknown invitation sound.'end
    if volume==nil then volume=PCM.default_volume end
    if not PCM.valid_volume(volume)then return nil,'Use a notification volume from 0 to 100.'end
    if volume==0 then return nil,'Notification volume is 0%.'end
    local root=type(addon)=='table' and type(addon.path)=='string' and addon.path~='' and addon.path or base
    if not root then return nil,'Could not locate the bundled sounds.'end
    root=root:gsub('\\','/'):gsub('/+$','')
    local path=root..'/assets/audio/'..M.files[id]
    if #path>=256 or path:find('%z')then return nil,'The addon path is too long for invitation audio.'end
    local wav,full,fallback
    if id==10 and short_only~=true then
        local optional=root..'/assets/audio/ember_strings_loop.wav'
        local file=#optional<256 and io.open(optional,'rb')
        if file then wav=file:read(PCM.full_max_bytes+1);file:close()end
        local f=wav and PCM.parse(wav,true)
        -- The full asset is the original uploaded recording, never a trimmed replacement.
        full=f and #wav==7327876 and f.channels==2 and f.bits==16 and f.rate==44100 and f.size==7327832
        if full then path=optional else wav=nil;fallback=true end
    end
    if not wav then
        local file=io.open(path,'rb')
        if not file and id==8 then
            path=root..'/sounds/custom_invite.wav';file=io.open(path,'rb')
        end
        if not file and id==8 then
            local processed,message,details=M.prepare(5,volume,false)
            return processed,processed and 'Custom clip missing; played Cinder oath.' or message,details
        end
        if not file then return nil,'Sound file missing. Install the phoenixquest/assets/audio folder from the ZIP.'end
        wav=file:read(PCM.max_bytes+1);file:close()
    end
    if not cache or cache.path~=path or cache.volume~=volume or cache.source~=wav then
        -- Drop the previous reuse key even if a later play fails. The separate
        -- active native handle still protects any buffer the OS is reading.
        if clear_prepared then clear_prepared()end
        local single,message,details=PCM.render(wav,volume,full)
        if not single then return nil,message end
        cache={path=path,volume=volume,source=wav,single=single,details=details}
    end
    local copies=full and repeat_once==true and 2 or 1
    if copies==2 and not cache.twice then cache.twice=PCM.repeat_once(cache.single)end
    local processed=copies==2 and cache.twice or cache.single
    if not processed then return nil,'Could not prepare the complete Ember Strings repeat.'end
    return processed,fallback and 'Full Ember Strings recording unavailable; played the short cue once.' or nil,
        {duration=cache.details.duration*copies,copies=copies,full_length=full==true,source_duration=cache.details.duration}
end
function M.play(id,volume,repeat_once,short_only)
    if volume==0 then M.stop();return false,'Notification volume is 0%.'end
    local processed,message,details=M.prepare(id,volume,repeat_once,short_only)
    if not processed then return false,message end
    local play=load_backend();if not play then return false,'Invitation audio is unavailable in this host. Reload after checking your Ashita audio setup.'end
    local ok,result=pcall(play,processed)
    if not ok or not result then return false,'Audio was unavailable or busy; the invitation is still in your inbox.'end
    return true,message or 'Played invitation sound at '..(volume or PCM.default_volume)..'%.',details
end

-- Fixed diagnostic assets only. Read/parse/render once on explicit Play, never per draw.
local function le32(n)
 local t={};for k=1,4 do t[k]=string.char(n%256);n=math.floor(n/256)end;return table.concat(t)
end
local function with_data(header,data)
 return 'RIFF'..le32(36+#data)..header:sub(9,40)..le32(#data)..data
end
function M.prepare_sequence(volume,track_id)
 local track=require('audio_sequence_tracks')[track_id or 1]
 if not track then return nil,'Unknown local test recording.'end
 if not PCM.valid_volume(volume) or volume==0 then return nil,'Notification volume is muted or invalid.'end
 local root=type(addon)=='table' and type(addon.path)=='string' and addon.path~='' and addon.path or base
 if not root then return nil,'Could not locate the local test clips.'end
 root=root:gsub('\\','/'):gsub('/+$','')
 local pieces,frames,header={},{};local total=0
 for n=1,track.count do
  local path=root..'/assets/audio/sequence_test/'..track.prefix..'0'..n..'.wav'
  if #path>=256 or path:find('%z')then return nil,'The addon path is too long for audio.'end
  local file=io.open(path,'rb');if not file then return nil,'The local test clips are missing. Reinstall this build.'end
  local wav=file:read(PCM.max_bytes+1);file:close();local f=PCM.parse(wav,false)
  local expected=n==track.count and track.last_frames or track.rate*8
  if not f or f.channels~=2 or f.rate~=track.rate or f.bits~=16 or f.start~=45 or f.size~=expected*4 then return nil,'A local test clip is invalid.'end
  header=header or wav:sub(1,44);pieces[n]=wav:sub(f.start,f.start+f.size-1);frames[n]=expected;total=total+expected
 end
 if total~=track.frames then return nil,'The full test recording is incomplete.'end
 -- Normalize the complete recording once, retaining identical gain across all joins.
 local rendered,message=PCM.render(with_data(header,table.concat(pieces)),volume,true)
 if not rendered then return nil,message end
 local chunks,at={},45
 for n=1,track.count do
  local data=rendered:sub(at,at+frames[n]*4-1);at=at+#data
  local wav=with_data(rendered:sub(1,44),data);local f=PCM.parse(wav,false)
  if not f then return nil,'Could not prepare a test segment.'end
  chunks[n]={wav=wav,duration=f.duration}
 end
 return chunks
end
function M.play_sequence_chunk(chunk)
 if type(chunk)~='table' or type(chunk.wav)~='string' then return false,'The prepared test segment is missing.'end
 local play=load_backend();if not play then return false,'Local audio is unavailable in this host.'end
 -- Shared backend retains NOSTOP: a test must not interrupt unrelated native audio.
 local ok,result=pcall(play,chunk.wav)
 if not ok or not result then return false,'Audio is unavailable or still busy; test stopped.'end
 return true
end
return M
