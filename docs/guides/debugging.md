# Debugging mods with UE4SS

This page collects the tools, techniques, and gotchas you'll use when
something goes wrong.

---

## Where to look first

| Source | What it tells you |
| --- | --- |
| `<game>/Binaries/Win64/ue4ss/UE4SS.log` | Every Lua `print`, every Mariana `Core.Log`, every C++ hook registration, every native crash dump path |
| UE4SS GUI Console (the floating window) | Same content, scrollable but limited; OpenGL by default. Switch tabs to "Console" for a Lua REPL |
| `Win64/ue4ss/*.dmp` | Native crash mini-dumps. Open in WinDbg/Visual Studio to see the crashing call stack |
| `<game>/Saved/Logs/Subnautica2.log` | The **game's own** log, separate from UE4SS. Useful for engine errors not caught by UE4SS |
| `%LOCALAPPDATA%/Subnautica2/Saved/Crashes/` | UE's crash reporter dumps (rare; usually mirrored by Sentry too) |

---

## The UE4SS GUI debug console

UE4SS opens a floating window with several tabs:

| Tab | What it does |
| --- | --- |
| **Console** | Live log + a Lua input box at the bottom (REPL). Type `print(42)` and it prints in the next field. |
| **Live View** | Browse the GUObjectArray hierarchy. Search and click an instance to inspect its properties live. |
| **Watches** | Pin specific objects/properties for continuous display. |
| **Dumpers** | Buttons to trigger UHT header dumps, Live view dumps, etc. |
| **BP Mods** | Lists Blueprint mods loaded via `BPModLoaderMod`. |
| **Lua Debugger** | Set breakpoints, step through your Lua. |

Press **F4** by default to focus/unfocus the window without leaving the
game.

---

## Defensive Lua patterns

### Always wrap UObject calls

```lua
Core.SafeCall(function()
    SomeActor:SomeMethod()    -- might fail if method is renamed in next game build
end)

-- or directly:
local ok, err = pcall(function() ... end)
if not ok then print("[MyMod] err: " .. err) end
```

If you skip this, one renamed UFunction can kill the entire mod's main
chunk.

### Print whole tables for debugging

```lua
local function dump(t, indent)
    indent = indent or ""
    for k, v in pairs(t) do
        if type(v) == "table" then
            print(indent .. tostring(k) .. " = {")
            dump(v, indent .. "  ")
            print(indent .. "}")
        else
            print(indent .. tostring(k) .. " = " .. tostring(v))
        end
    end
end

dump(SomeEvent)
```

### Log to a sidecar file

The UE4SS GUI scrollback is limited. For high-volume logging:

```lua
local f = io.open("Mods/MyMod/MyMod.log", "a")
f:write(("[%s] something happened\n"):format(os.date("%H:%M:%S")))
f:close()
```

Open the file in Notepad / VS Code and scroll normally. The
[StackAll example](../../examples/StackAll/Scripts/main.lua) uses this
pattern.

---

## Hooking + return-value override

Sometimes a bug is "the game says no when I want yes". UE4SS lets you
override a UFunction's return value:

```lua
RegisterHook(
    "/Script/UWEInventory.UWEInventoryComponent:IsFull",
    function(self) end,                       -- pre: no-op
    function(self, retVal)                    -- post: rewrite return
        if retVal then retVal:set(false) end
    end
)
```

Used in StackAll to force "always has room" so the inflated slot count
actually accepts drops.

---

## When the game crashes on launch

Read `UE4SS.log` from the bottom up. The single line just before
`Fatal Error: PS scan timed out` is the dying scanner. Common fixes:

| Symptom | Fix |
| --- | --- |
| `Failed to find GUObjectArray` | Set `bUseUObjectArrayCache = false` in `UE4SS-settings.ini`. |
| `Failed to find EngineVersion` / wrong offsets | Set `[EngineVersionOverride]` to `MajorVersion = 5; MinorVersion = 6`. |
| Stable AOB scan, but the game crashes ~3 s after | Engine version is *close but not right*. Try the next minor version (5.6 ↔ 5.5). |
| `Fatal Error` immediately on dlopen | Check that **`dwmapi.dll`** is at `Win64/dwmapi.dll`, **not** inside the `ue4ss/` subfolder. |

See [troubleshooting.md](../reference/troubleshooting.md) for the full
list.

---

## When a hook doesn't fire

Order of suspicion:

1. **Wrong UFunction path.** Confirm it exists in `SN2Functions.lua`
   from the SDK dump.
2. **Wrong mod state.** Each UE4SS mod has its own Lua state — a hook
   registered in `MyMod` only triggers the callback inside `MyMod`'s
   state. Don't expect `Mariana.X` to be visible from `MyMod`'s
   top-level chunk.
3. **Fired before scan succeeded.** Some hooks (`AActorTick`,
   `EngineTick`) can't be installed until UE4SS has finished its second
   pass. If you see `Tried to install hook but hooking is disabled for
   this function` in `UE4SS.log`, the function was excluded in the
   settings — flip it back on in `[Hooks]`.

---

## When a UObject `IsValid()` says true but the property read fails

UE5 reuses object slots. If you cached a reference and the world later
unloaded that level, the underlying memory might be repurposed without
`IsValid()` knowing. Re-acquire with `FindFirstOf` after every
`OnMapLoaded`.

---

## When in doubt: dump it

```lua
RegisterConsoleCommandHandler("mymod_dump", function()
    local list = FindAllOf("UWEInventoryComponent")
    for _, inv in ipairs(list) do
        print(inv:GetFullName() .. "  MaxItems=" .. tostring(inv.MaxItems))
    end
    return true
end)
```

Hit the binding, capture the output, compare against expectation. Most
"weird" bugs become obvious once you can see the live state.

---

## Reporting bugs

If you've narrowed it down and want to file an issue:

1. Include `UE4SS.log` (or the relevant section).
2. Include your `mods.txt` and `UE4SS-settings.ini`.
3. State the game build (from `version.json` in your Subnautica2 install,
   or the Sentry `Engine version` line in a crash dump).
4. State Mariana version (`Mariana.Version` from the Lua REPL).
