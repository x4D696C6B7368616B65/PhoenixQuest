-- Passive, stateless reader for Ufanne's personal lifetime carp counter.
-- No packets, interactions, memory writes, settings writes, or clock reads.
-- The caller owns character scoping, observation time, history, and persistence.
-- A nil result means no new evidence; it must NEVER reset a saved count to zero.
--
-- Primary source: phoenixffxi/Phoenix, beta revision below (2026-10-18).
-- [see SOURCE_LINKS.md]
-- [see SOURCE_LINKS.md]
-- Ufanne event 309 passes (brother=1 or 0, 0, carpsTraded); event 310 has
-- no count. Moat Carp (4401) and Forest Carp (4289) share this lifetime total.
-- It may exceed the 10,000 goal because trades continue after completion.
--
-- [see SOURCE_LINKS.md]
-- Exact Port San d'Oria entity: 17727613, script/display_name Ufanne.
-- [see SOURCE_LINKS.md]
-- The NPC loader computes ActIndex = id & 0xFFF, therefore 125 for Ufanne.
--
-- [see SOURCE_LINKS.md]
-- [see SOURCE_LINKS.md]
-- [see SOURCE_LINKS.md]
-- [see SOURCE_LINKS.md]
-- [see SOURCE_LINKS.md]
-- All offsets below include the 4-byte header and are zero-based:
-- 0x04 UniqueNo; 0x08 num[8]; 0x28 ActIndex; 0x2A EventNum (zone);
-- 0x2C EventPara (event ID); 0x2E Mode; 0x30 EventNum2 (text table);
-- 0x32 EventPara2. Full fixed packet size is 0x34 bytes.
-- Normal quest:event has Mode 8, text table = zone, EventPara2 = 0.
--
-- Limits: source-verified and synthetic-tested, not captured in a live client.
-- This exact signature intentionally fails closed if the server layout changes.
-- source_revision identifies this decoder's reference, not the live server's
-- running commit. A same-shape server semantic change needs source re-review.
-- It accepts only the original incoming e.data string, never data_modified.
-- Server packet counts are signed int32; negative/overflow bit patterns reject.
local M = {}

local REVISION = 'ee129a9062320d9fc5069d0249e975fb943c5fae'
local PACKET_ID, PACKET_SIZE = 0x034, 0x34
local ZONE, UFANNE, UFANNE_INDEX, EVENT = 232, 17727613, 125, 309
local INT32_MAX = 2147483647

-- Byte arithmetic is exact for uint32 values in LuaJIT's double number type.
-- These helpers are used only after the full-length string has been checked.
local function u16(data, offset)
    local a,b = data:byte(offset+1, offset+2)
    return a + b*256
end

local function u32(data, offset)
    local a,b,c,d = data:byte(offset+1, offset+4)
    return a + b*256 + c*65536 + d*16777216
end

function M.parse(e)
    if type(e) ~= 'table' or e.injected or e.blocked or e.id ~= PACKET_ID then
        return nil
    end
    local data = e.data
    if type(data) ~= 'string' or #data ~= PACKET_SIZE then return nil end
    -- Header length is mandatory. Host-provided size, when present, must agree;
    -- no coercion of strings/booleans, padded buffers, or truncated chunks.
    if e.size ~= nil and e.size ~= PACKET_SIZE then return nil end
    local header = u16(data, 0)
    if header % 512 ~= PACKET_ID or math.floor(header / 512)*4 ~= PACKET_SIZE then
        return nil
    end
    if u32(data, 0x04) ~= UFANNE or u16(data, 0x28) ~= UFANNE_INDEX or
        u16(data, 0x2A) ~= ZONE or u16(data, 0x2C) ~= EVENT then
        return nil
    end
    -- Require the verified event shape, not just a coincidentally matching ID.
    local brother = u32(data, 0x08)
    if (brother ~= 0 and brother ~= 1) or u32(data, 0x0C) ~= 0 then return nil end
    for offset = 0x14, 0x24, 4 do
        if u32(data, offset) ~= 0 then return nil end
    end
    if u16(data, 0x2E) ~= 8 or u16(data, 0x30) ~= ZONE or u16(data, 0x32) ~= 0 then
        return nil
    end
    local total = u32(data, 0x10) -- num[2], the THIRD numeric argument.
    if total > INT32_MAX then return nil end
    return {
        total = total,
        source = 'server_event',
        zone = ZONE,
        npc = UFANNE,
        event = EVENT,
        source_revision = REVISION,
    }
end

return M
