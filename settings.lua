--[[
* Addons - Copyright (c) 2025 Ashita Development Team
* Contact: https://www.ashitaxi.com/
* Contact: https://discord.gg/Ashita
*
* This file is part of Ashita.
*
* Ashita is free software: you can redistribute it and/or modify
* it under the terms of the GNU General Public License as published by
* the Free Software Foundation, either version 3 of the License, or
* (at your option) any later version.
*
* Ashita is distributed in the hope that it will be useful,
* but WITHOUT ANY WARRANTY; without even the implied warranty of
* MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
* GNU General Public License for more details.
*
* You should have received a copy of the GNU General Public License
* along with Ashita.  If not, see <https://www.gnu.org/licenses/>.
--]]

--[[
* Settings Library
*
* Implements a library that will manage and automatically handle loading/saving character-specific settings.
* Once a settings block is loaded; the library will monitor for character changes and automatically update
* accordingly. Addons can register to a callback event to monitor for when these switches happen.
*
* Addon settings loaded/saved through this library are located within:
*       <AshitaPath>/config/<addon_name>/
*
* Addons can maintain multiple settings files at once via passing an alias to the settings functions accordingly.
* If no settings alias is provided, it is always defaulted to 'settings'.
*
* Addon settings are saved under the following paths:
*       Defaults : <AshitaPath>/config/<addon_name>/defaults/<alias>.lua
*       Character: <AshitaPath>/config/<addon_name>/<charname>_<serverid>/<alias>.lua
*
* For example, here are two paths for the FPS addon:
*       Defaults : <AshitaPath>/config/fps/defaults/settings.lua
*       Character: <AshitaPath>/config/fps/Atomos_1337/settings.lua
--]]

require 'common';

local chat = require 'chat';

-- Phoenix Quest: a dependency may have completed the canonical settings load.
-- A Lua 5.1/LuaJIT in-progress sentinel is not a completed settings table.
if type(package.loaded.settings) == 'table' then
    return package.loaded.settings;
end

-- Settings library table..
local settingslib       = T{ };
settingslib.cache       = T{ };
settingslib.logged_in   = false;
settingslib.server_id   = 0;
settingslib.name        = '';

-- Function forwards..
local process_settings  = nil;
local load_settings     = nil;
local save_settings     = nil;

do
    -- Phoenix Quest modification, 2026-10-22: flat buffered serializer.
    -- Derived from reviewed buffered_flat.lua, SHA256:
    -- 48035c9611d78f0e0d87425c83248e9dc890cc507762074fcb7b89990b727f47
    -- Scalar/key formatting and traversal order are unchanged; keep T parents.
    local special_numbers={[tostring(1/0)]='1/0',[tostring(-1/0)]='-1/0',[tostring(0/0)]='0/0'}
    local function number(v)
     if v==math.huge then return '1/0' end
     if v==-math.huge then return '-1/0' end
     if v~=v then return special_numbers[tostring(v)] or ('%.17g'):format(v) end
     if v==0 then return 1/v<0 and '-0' or '0' end
     return ('%.17g'):format(v)
    end
    local function quote(v)return ('%q'):format(v):gsub('\010','n'):gsub('\026','\\026')end
    local function key(k)
     local t=type(k)
     if t=='string'then return quote(k)elseif t=='number'then return number(k)elseif t=='boolean'then return tostring(k)end
     error('Invalid key type being serialized.')
    end
    process_settings = function(s,p)
     local parents,lines=T{},{}
     -- Field/index names repeat throughout saved records. Keep their encodings
     -- only for this traversal: never retain values or paths between saves.
     local keys={}
     -- Values repeat heavily in checklist Undo and evidence snapshots. Cache
     -- encoded scalars for this one save only; never retain character data
     -- between saves. Bound memory for unusually diverse manual text/history.
     local scalar_cache={string={},number={}};local scalar_count=0
     local function encoded_scalar(v,kind)
      if kind=='boolean'then return v and 'true' or 'false' end
      -- Preserve signed-zero spelling and do not index a table with NaN.
      if kind=='number' and (v==0 or v~=v)then return number(v)end
      local cache=scalar_cache[kind];local encoded=cache[v]
      if encoded~=nil then return encoded end
      encoded=kind=='number' and number(v)or quote(v)
      if scalar_count<4096 then cache[v]=encoded;scalar_count=scalar_count+1 end
      return encoded
     end
     local function encoded_key(k)
      -- __pairs may yield signed zero or NaN virtual keys. Table-key equality
      -- cannot cache their original numeric spelling safely.
      if type(k)=='number' and (k==0 or k~=k) then return key(k) end
      local value=keys[k]
      if value==nil then value=key(k);keys[k]=value end
      return value
     end
     local function walk(t,path)
      for k,v in pairs(t)do
       local vt,kt=type(v),type(k)
       if vt=='table'then
        local child=(path or '')..'['..encoded_key(k)..']'
        parents[#parents+1]=child;walk(v,child)
       elseif kt=='boolean' or kt=='number' or kt=='string'then
        local child=(path or '')..'['..encoded_key(k)..']'
        local value
        if vt=='boolean' or vt=='number' or vt=='string'then value=encoded_scalar(v,vt)
        else error(('[%s] Unsupported settings type detected while parsing settings file: %s -- %s'):format(addon.name,child,vt))end
        lines[#lines+1]=child..' = '..value..';\n'
       end
      end
     end
     walk(s,p)
     return parents,table.concat(lines)
    end
    process_settings = require('settings_section_cache').wrap(process_settings);

    --[[
    * Loads a settings file from disk.
    *
    * @param {table} defaults - The default settings table to be used if the file fails to load or does not exist.
    * @param {string} alias - The settings file alias to use for the file name.
    * @return {table} The loaded settings.
    --]]
    load_settings = function (defaults, alias)
        local file = ('%s\\%s.lua'):fmt(settingslib.settings_path(), alias);

        -- If no settings file exists; create a new default file..
        if (not ashita.fs.exists(file)) then
            -- Save the defaults to the file..
            save_settings(defaults, alias);

            -- Create and return a copy of the defaults as the new settings table..
            return defaults:copy(true);
        end

        -- Load the settings file..
        local settings = nil;
        local status, err = pcall(function ()
            settings = loadfile(file)();
        end);

        -- Ensure the settings were loaded..
        if (status == false or type(settings) ~= 'table') then
            print(chat.header('PQ'):append(chat.warning('Failed to load a settings file: ')):append(chat.message(file)));
            if (status == false) then
                print(chat.header('PQ'):append(chat.error('Error: ' .. err)));
            elseif (type(settings) ~= 'table') then
                print(chat.header('PQ'):append(chat.error('Error: ')):append(chat.error('Settings file did not return a table.')));
            end
            print(chat.header('PQ'):append(chat.warning('Settings have been reverted to default values.')));

            -- Save the defaults to the file..
            save_settings(defaults, alias);

            -- Create and return a copy of the defaults as the new settings table..
            return defaults:copy(true);
        end

        return T(settings);
    end

    --[[
    * Saves the settings table to disk.
    *
    * @param {table} settings - The settings table to process.
    * @param {string} alias - The settings file alias to use for the file name.
    * @return {boolean} True on success, false otherwise.
    --]]
    save_settings = function (settings, alias)
        -- Create paths to the settings folder..
        ashita.fs.create_dir(settingslib.settings_path());

        -- Create path to the settings file..
        local file = ('%s\\%s.lua'):fmt(settingslib.settings_path(), alias);

        -- Process the settings table for storage on disk..
        local p, s = require('frame_trace').call('settings_encode', process_settings, settings, 'settings');

        -- Open the settings file for writing..
        local f = io.open(file, 'w+');
        if (f == nil) then
            return false;
        end

        -- Treat normal nil,error I/O returns like thrown failures. In either
        -- case the host keeps its dirty flag and may retry; never acknowledge
        -- an io.open/write/flush failure as a successful persisted save.
        local function write(data)
            local ok, value = pcall(require('frame_trace').call, 'settings_write', f.write, f, data);
            return ok and value ~= nil and value ~= false;
        end
        local function failed()
            pcall(f.close, f);
            return false;
        end
        if (not write('require(\'common\');\n\n')) then return failed(); end;
        if (not write('local settings = T{ };\n')) then return failed(); end;
        -- Bound the temporary parent-declaration buffer, preserving traversal
        -- order and exact file bytes while avoiding one write per saved table.
        local parent_lines = {};
        local write_ok = true;
        p:each(function (v)
            if (not write_ok) then return; end;
            parent_lines[#parent_lines + 1] = ('%s = T{ };\n'):fmt(v);
            if (#parent_lines == 128) then
                write_ok = write(table.concat(parent_lines));
                parent_lines = {};
            end
        end);
        if (not write_ok) then return failed(); end;
        if (#parent_lines > 0 and not write(table.concat(parent_lines))) then return failed(); end;
        if (not write(s)) then return failed(); end;
        if (not write('\nreturn settings;\n')) then return failed(); end;
        local closed, value = pcall(require('frame_trace').call, 'settings_close', f.close, f);
        return closed and value ~= nil and value ~= false;

    end
end

-- Function forwards..
local raise_events              = nil;
local process_character_switch  = nil;

do
    --[[
    * Invokes the settings registered callbacks to inform them of a settings block change.
    *
    * @param {string} alias - The alias of the settings to raise the events of.
    * @param {table} settings - The new settings table to pass to the event callbacks.
    --]]
    raise_events = function (alias, settings)
        if (settingslib.cache[alias] == nil) then
            return;
        end

        if (settingslib.cache[alias].events ~= nil) then
            settingslib.cache[alias].events:each(function (v)
                v(settings);
            end);
        end
    end

    --[[
    * Callback to process a login or logout event to handle character switching.
    *
    * @param {number} id - The characters server id. (Or 0 if logout.)
    * @param {string} name - The characters name. (Or empty of logout.)
    --]]
    process_character_switch = function (id, name)
        -- Save all current settings back to disk..
        for _, v in settingslib.cache:it() do
            save_settings(v.settings, v.alias);
        end

        -- Update the current login information..
        settingslib.logged_in   = id ~= 0;
        settingslib.server_id   = id;
        settingslib.name        = name;

        -- Reload all settings that are currently loaded for the new player..
        for _, v in settingslib.cache:it() do
            local settings = load_settings(v.defaults, v.alias);
            settings = settings:merge(v.defaults);

            -- Save the updated settings to ensure the data on disk matches the merged information..
            save_settings(settings, v.alias);

            -- Update the settings table..
            settingslib.cache[v.alias].settings = settings;

            -- Invoke callbacks registered for the settings changes..
            raise_events(v.alias, settings);
        end
    end
end

--[[
* Returns the current settings file path. (Returns the parent folder where settings would be located.)
--]]
settingslib.settings_path = function ()
    local name = 'defaults';

    if (settingslib.logged_in and #settingslib.name > 0 and settingslib.server_id > 0) then
        name = ('%s_%d'):fmt(settingslib.name, settingslib.server_id);
    end

    return ('%s\\config\\addons\\%s\\%s\\'):fmt(AshitaCore:GetInstallPath(), addon.name, name);
end

--[[
* Loads and returns a settings table.
*
* @param {table} defaults - The default settings table to be used if no settings are loaded from disk.
* @param {string} alias - The alias to store the settings within. (Optional.)
* @return {table} The settings table.
*
* @note
*   The settings alias is optional for the main settings block being loaded. If it is not given, then the alias is
*   defaulted to 'settings'. If the requested file does not exist, then the defaults passed are saved to disk for
*   that file and then returned as the settings to be used.
*
*   It is important to make use of the table returned here and to not overwrite the returned object afterward. This
*   class keeps track of the same table to be used for saving settings back to disk.
*
*   Register to the settings block events if you need to monitor for character switches and reloads of the settings.
--]]
settingslib.load = function (defaults, alias)
    -- Prepare the arguments..
    defaults = defaults or T{ };
    alias = alias or 'settings';

    -- Load the settings and merge the defaults together ensuring the block has all expected information..
    local settings = load_settings(defaults, alias);
    settings = settings:merge(defaults);

    -- Save the updated settings to ensure the data on disk matches the merged information..
    save_settings(settings, alias);

    -- Cache the settings information..
    settingslib.cache[alias] = settingslib.cache[alias] or T{ };
    settingslib.cache[alias].alias = alias;
    settingslib.cache[alias].defaults = defaults;
    settingslib.cache[alias].events = settingslib.cache[alias].events or T{ };
    settingslib.cache[alias].settings = settings;

    -- Invoke callbacks registered for the settings changes..
    raise_events(alias, settings);

    return settings;
end

--[[
* Saves a settings table to disk.
*
* @param {string} alias - The alias of the settings to save. (Optional.)
* @return {boolean} True on success, false otherwise.
*
* @note
*   The settings alias is optional. If it is not given, then the alias is defaulted to 'settings'.
--]]
settingslib.save = function (alias)
    -- Prepare the arguments..
    alias = alias or 'settings';

    -- Find the cached settings table..
    local settings = settingslib.cache[alias];
    if (settings == nil) then
        return false;
    end

    -- Save the settings..
    return save_settings(settings.settings, alias);
end

--[[
* Reloads a settings table from disk.
*
* @param {string} alias - The alias of the settings to reload. (Optional.)
* @return {boolean} True on success, false otherwise.
*
* @note
*   The settings alias is optional. If it is not given, then the alias is defaulted to 'settings'.
--]]
settingslib.reload = function (alias)
    alias = alias or 'settings';

    -- Ensure the settings entry exists..
    if (settingslib.cache[alias] == nil) then
        return false;
    end

    -- Load the settings and merge the defaults together ensuring the block has all expected information..
    local settings = load_settings(settingslib.cache[alias].defaults, alias);
    settings = settings:merge(settingslib.cache[alias].defaults);

    -- Save the updated settings to ensure the data on disk matches the merged information..
    save_settings(settings, alias);

    --- Update the settings cache..
    settingslib.cache[alias].settings = settings;

    -- Invoke callbacks registered for the settings changes..
    raise_events(alias, settings);

    return true;
end

--[[
* Resets a settings table to its defaults.
*
* @param {string} alias - The alias of the settings to reload. (Optional.)
* @return {boolean} True on success, false otherwise.
*
* @note
*   The settings alias is optional. If it is not given, then the alias is defaulted to 'settings'.
--]]
settingslib.reset = function (alias)
    alias = alias or 'settings';

    -- Ensure the settings entry exists..
    if (settingslib.cache[alias] == nil) then
        return false;
    end

    -- Default the settings..
    local settings = T{ };
    settings = settings:merge(settingslib.cache[alias].defaults:copy(true));

    -- Save the updated settings to ensure the data on disk matches the merged information..
    save_settings(settings, alias);

    --- Update the settings cache..
    settingslib.cache[alias].settings = settings;

    -- Invoke callbacks registered for the settings changes..
    raise_events(alias, settings);

    return true;
end

--[[
* Returns the settings table for the given alias.
*
* @param {string} alias - The alias of the settings to reload. (Optional.)
* @return {table} The settings table on success, nil otherwise.
*
* @note
*   The settings alias is optional. If it is not given, then the alias is defaulted to 'settings'.
--]]
settingslib.get = function (alias)
    alias = alias or 'settings';

    -- Ensure the settings entry exists..
    if (settingslib.cache[alias] == nil) then
        return nil;
    end

    return settingslib.cache[alias].settings;
end

--[[
* Registers an event callback to a settings block.
*
* @param {string} settingsAlias - The alias of the settings block to register the event for.
* @param {string} eventAlias - The alias of the event callback.
* @param {function} callback - The callback function to invoke when an event is raised.
* @return {boolean} True on success, false otherwise.
--]]
settingslib.register = function (settingsAlias, eventAlias, callback)
    assert(type(settingsAlias) == 'string', 'Invalid event settings alias; expected a string.');
    assert(type(eventAlias) == 'string', 'Invalid event alias; expected a string.');
    assert(type(callback) == 'function', 'Invalid event callback; expected a function.');

    local s = settingsAlias:lower();
    local a = eventAlias:lower();

    -- Ensure the settings entry exists..
    if (settingslib.cache[s] == nil) then
        settingslib.cache[s] = T{ };
    end

    -- Create the event table if it doesn't exist..
    if (settingslib.cache[s].events == nil) then
        settingslib.cache[s].events = T{ };
    end

    -- Store the event callback..
    settingslib.cache[s].events[a] = callback;

    return true;
end

--[[
* Unregisters an event callback from a settings block.
*
* @param {string} settingsAlias - The alias of the settings block to register the event for.
* @param {string} eventAlias - The alias of the event callback.
* @return {boolean} True on success, false otherwise.
--]]
settingslib.unregister = function (settingsAlias, eventAlias)
    assert(type(settingsAlias) == 'string', 'Invalid event settings alias; expected a string.');
    assert(type(eventAlias) == 'string', 'Invalid event alias; expected a string.');

    local s = settingsAlias:lower();
    local a = eventAlias:lower();

    -- Ensure the settings entry exists..
    if (settingslib.cache[s] == nil) then
        return false;
    end

    -- Unset the event callback..
    if (settingslib.cache[s].events ~= nil) then
        settingslib.cache[s].events[a] = nil;
    end

    return true;
end

--[[
* event: packet_in
* desc : Event called when the addon is processing incoming packets.
--]]
ashita.events.register('packet_in', '__settings_packet_in_cb', function (e)
    -- Packet: Zone Enter
    if (e.id == 0x000A) then
        if (not settingslib.logged_in or settingslib.server_id == 0 or settingslib.name:empty()) then
            local serverId = struct.unpack('L', e.data, 0x04 + 0x01);
            local name = struct.unpack('c16', e.data, 0x84 + 0x01);

            -- Update the settings for the login event..
            process_character_switch(serverId, name:trim('\0'));
        end
        return;
    end

    -- Packet: Zone Exit
    if (e.id == 0x000B) then
        if (struct.unpack('b', e.data, 0x04 + 0x01) == 1 and settingslib.logged_in) then
            -- Update the settings for the logout event..
            process_character_switch(0, '');
        end
        return;
    end
end);

--[[
* Settings library preparations.
*
* Ensures the settings folder for addons is created and checks for an already logged in state when loaded.
* If logged in, will update the library with the current players information.
--]]
do
    -- Create the parent addons settings folder if it does not already exist..
    local path = ('%s\\config\\addons\\'):fmt(AshitaCore:GetInstallPath());
    if (not ashita.fs.exists(path)) then
        ashita.fs.create_dir(path);
    end

    -- Check if the player is logged in already..
    local loginStatus = AshitaCore:GetMemoryManager():GetPlayer():GetLoginStatus();
    if (loginStatus == 2) then
        -- Get the player entity..
        local player = GetPlayerEntity();
        if (player ~= nil) then
            process_character_switch(player.ServerId, player.Name);
        end
    end
end

--[[
* Settings library forwards.
*
* Allows other addons and libraries to make use of functions this library implements.
--]]
settingslib.process = process_settings;

-- Phoenix Quest diagnostic only; not settings data and never serialized.
-- An absent marker means the standard library won normal module resolution.
settingslib._phoenix_serializer = 'buffered_flat:exact_sections_v1';

-- Return the library table..
return settingslib;