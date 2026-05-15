-- ============================================================
--  Mariana API — api/console.lua
--  Developer console command registration.
--
--  Usage:
--      Mariana.Console.Register("mymod_hello", function(parts)
--          print("Hello from mymod! Args:", table.concat(parts, ", "))
--          return true  -- consumed
--      end, "Prints a greeting")
--
--  In-game: open the UE console (F10 / @) and type:
--      mymod_hello arg1 arg2
--
--  main.lua routes ProcessConsoleExec calls here before they
--  reach the engine.
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Console = {}

-- _commands[cmdName] = { fn=function, help=string }
local _commands = {}

-- ---- Public API --------------------------------------------

--- Register a console command.
---@param name string    Command name (case-insensitive, stored lowercase)
---@param fn   function  Called with (parts: table) where parts[1]=name, parts[2..n]=args
---                      Return true to consume (prevent engine handling), false to pass through.
---@param help string    Short description shown by "mariana_help"
function Console.Register(name, fn, help)
    assert(type(name) == "string" and name ~= "", "Console.Register: name required")
    assert(type(fn) == "function",               "Console.Register: fn required")
    local key = name:lower()
    _commands[key] = { fn = fn, help = help or "" }
    Core.Log("Console command registered: " .. key)

    -- Also register with UE4SS's native console handler for global context.
    local ok, err = pcall(RegisterConsoleCommandGlobalHandler, key, function(cmd, parts, outputDevice)
        local consumed = Console._dispatch(key, parts)
        return consumed == true
    end)
    if not ok then
        Core.Warn("Console.Register: UE4SS global handler failed for '" ..
                  key .. "': " .. tostring(err))
    end
end

--- Unregister a command.
function Console.Unregister(name)
    _commands[name:lower()] = nil
end

--- Check if a command is registered.
function Console.IsRegistered(name)
    return _commands[name:lower()] ~= nil
end

--- Return all registered command names.
function Console.AllCommands()
    local names = {}
    for k in pairs(_commands) do names[#names + 1] = k end
    table.sort(names)
    return names
end

-- ---- Internal dispatch -------------------------------------
-- Called from main.lua ProcessConsoleExec hook.

function Console._dispatch(name, parts)
    local entry = _commands[name]
    if not entry then return false end
    local ok, result = pcall(entry.fn, parts)
    if not ok then
        Core.Error("Console command '" .. name .. "' error: " .. tostring(result))
        return true  -- still consume to avoid engine crash on bad input
    end
    return result ~= false   -- default: consumed
end

-- ---- Built-in help command ---------------------------------
-- "mariana_help" lists all registered Mariana commands.

local function _helpCommand(parts)
    local filter = parts and parts[2] and tostring(parts[2]):lower() or nil
    print("=== Mariana Commands ===")
    for _, name in ipairs(Console.AllCommands()) do
        local entry = _commands[name]
        if not filter or name:find(filter, 1, true) then
            print("  " .. name .. "  —  " .. (entry.help or ""))
        end
    end
    return true
end

-- Register the help command immediately (before other mods load).
_commands["mariana_help"] = {
    fn   = _helpCommand,
    help = "List all Mariana console commands. Usage: mariana_help [filter]",
}

return Console
