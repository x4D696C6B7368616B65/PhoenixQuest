-- Only numeric metadata survives the packet callback; message bytes are never retained or hashed.
local R=require('mog_rank');local S=require('mastery');local D=require('social_data');local Packet=require('packet_event')
local M={data=D}
function M.reset()M.owner=nil;M.seen={}end
M.reset()
function M.ensure(c)
    local p=R.ensure(c);if type(p.chatter)~='table'then p.chatter={}end;local g=p.chatter
    if type(g.enabled)~='table' or type(g.enabled[1])~='boolean'then g.enabled={true}end
    for _,k in ipairs({'counts','party_sizes'})do if type(g[k])~='table'then g[k]={}end end
    for _,k in ipairs(D.chat_order)do if not S.integer(g.counts[k],0,2147483647)then g.counts[k]=0 end end
    return g
end
-- Phoenix's linkshell relay excludes the sender. Observe the client's own
-- submission once, never other speakers or the display echo. This cannot
-- confirm the server delivered it. Both equipped shell slots share one tally.
function M.outgoing(c,e,ctx,now)
    local owner=R.ensure(c).owner
    if type(owner)~='string' or not ctx or ctx.owner~=owner or not S.integer(ctx.zone,1,65535)
        or not S.integer(now,0,4102444800)then return false end
    e=Packet.read(e)
    if not e or e.id~=0x0B5 or e.size<8 or e.size>136 then return false end
    local s=e.data;local mode=s:byte(5)
    if mode~=0x05 and mode~=0x1B then return false end
    -- Only inspect through the first nonspace byte within Phoenix's 128-byte
    -- message field. Don't retain content, a hash, or an outgoing sequence.
    local first
    for offset=7,math.min(e.size,134)do
        local b=s:byte(offset)
        if b==0 then break end
        if b~=32 and b~=9 and b~=10 and b~=13 then first=b;break end
    end
    if not first or first==33 or first==35 then return false end
    local g=M.ensure(c);if not g.enabled[1]then return false end
    g.counts.shellchat=math.min(2147483647,g.counts.shellchat+1);g.since=g.since or now
    return true
end
function M.incoming(c,e,ctx,now)
    local owner=R.ensure(c).owner;local g=M.ensure(c)
    if M.owner~=owner then M.reset();M.owner=owner end
    if not g.enabled[1] or not ctx or ctx.owner~=owner or not S.integer(now,0,4102444800)then return false end
    e=Packet.read(e)
    local n=e and type(e.data)=='string' and #e.data or 0
    if n<24 or n>176 or n%4~=0 then return false end
    local s=S.packet(e,0x017,n);if not s then return false end
    local kind=D.channels[s:byte(5)];if not kind or kind=='shellchat' or s:byte(6)>1 or S.u(s,6,2)~=ctx.zone then return false end
    local own=type(owner)=='string' and owner:match(':([A-Za-z]+)$')
    local sender=s:sub(9,23):match('^([A-Za-z]+)%z*$')
    if not own or not sender or own:lower()~=sender:lower()then return false end
    -- Sequence/channel/zone are enough to reject a replay without keeping any message data.
    local key=kind..':'..S.u(s,2,2)..':'..ctx.zone
    local last=M.seen[key];if last and now-last<30 then return false end
    for k,at in pairs(M.seen)do if now<at or now-at>=30 then M.seen[k]=nil end end
    M.seen[key]=now;g.counts[kind]=math.min(2147483647,g.counts[kind]+1);g.since=g.since or now
    if kind=='partychat'then
        local count=0;for _ in pairs(ctx.players or {})do count=count+1 end
        if count>=1 and count<=18 then local k=tostring(count);g.party_sizes[k]=math.min(2147483647,(g.party_sizes[k] or 0)+1)end
    end
    return true
end
return M
