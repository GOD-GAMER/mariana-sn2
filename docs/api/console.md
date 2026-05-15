# `Mariana.Console`

Custom console commands routed through UE's `ProcessConsoleExec` hook.

**Source:** [`api/console.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/console.lua)

---

## Functions

### `Console.Register(name, fn, [help])`

```lua
---@param name string    case-insensitive, stored lowercase
---@param fn   function  (parts: string[]) -> boolean
---                      parts[1] = command name, parts[2..n] = args
---                      Return true to consume; false to pass through.
---@param help string?   shown by mariana_help
```

### `Console.Unregister(name)`

### `Console.IsRegistered(name)` → `boolean`

### `Console.AllCommands()` → `string[]`

### `Console._dispatch(name, parts)` *(internal — called by main.lua)*

Returns `true` if a registered command handled the input.

---

## The `mariana_help` built-in

`Console` registers `mariana_help` for itself. Typing it lists every
Mariana-registered command and the `help` string given at registration.

---

## Where you type the commands

Subnautica 2 ships **without** a working built-in console widget — the
default `~` console keybinds usually do nothing. There are three ways
to type a Mariana command:

| Approach | Trigger |
| --- | --- |
| The bundled `ConsoleEnablerMod` (ships with UE4SS) | Press `~`, `^`, `ß`, `þ`, or `F10` in-game. Doesn't always bind. |
| In-game UMG console you ship in your own mod | Any keybind your mod listens for |
| UE4SS `RegisterKeyBind` direct hotkey | Bypass the console entirely — see [StackAll](../../examples/StackAll/) |

Because of this fragility, **prefer `RegisterKeyBind` for end-user
features.** Use `Console.Register` for developer-only utilities you'll
call yourself.

---

## Example

```lua
local Console = Mariana.Console
local Core    = Mariana.Core

Console.Register("mymod_spawn", function(parts)
    local className = parts[2]
    if not className then
        Core.Log("usage: mymod_spawn <BlueprintPath>")
        return true
    end
    Mariana.Prefabs.SpawnRaw(className, { X = 0, Y = 0, Z = 100 })
    return true
end, "Spawn an actor at world origin + 100Z")

-- mariana_help now shows:
--   mymod_spawn  - Spawn an actor at world origin + 100Z
```
