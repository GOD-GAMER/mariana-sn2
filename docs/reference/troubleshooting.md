# Troubleshooting

A flat list of every problem we've actually hit while building Mariana
and getting it running in-game, plus what fixed each one. Search this
page first when something goes wrong.

---

## UE4SS doesn't load at all

### Symptom: game launches normally, no UE4SS console window appears

**Cause:** `dwmapi.dll` is missing or in the wrong location.

**Fix:** It must be at `<game>/Binaries/Win64/dwmapi.dll`, **not** inside
the `ue4ss/` subfolder. Check the file is actually present.

---

### Symptom: game crashes immediately on launch, no UE4SS log produced

**Cause:** Antivirus is quarantining `dwmapi.dll`.

**Fix:** Add the Subnautica2 Win64 folder to your AV's exclusion list,
or copy `dwmapi.dll` again from the UE4SS zip.

---

### Symptom: `UE4SS.log` contains `Fatal Error: PS scan timed out`

**Cause:** UE4SS can't find UE5 internal symbols. Almost always one of:

1. Wrong engine-version override — set
   `[EngineVersionOverride] MajorVersion = 5; MinorVersion = 6`.
2. UObject-array cache mismatch — set
   `[General] bUseUObjectArrayCache = false`.

**Fix:** Apply both. See [installation.md §3](../installation.md#3-configure-ue4ss-settingsini).

---

### Symptom: scan succeeds, game crashes ~3 seconds later

**Cause:** Engine version is *close* but wrong — AObs match but struct
offsets don't. Common when set to UE 5.5 against a real UE 5.6 game.

**Fix:** Match the game's actual engine version. Look at
`%LOCALAPPDATA%/Subnautica2/.sentry-native/.../__sentry-event` — the
`Engine version` line is authoritative. Subnautica 2 release builds are
**UE 5.6.1**.

---

## Mariana doesn't load

### Symptom: `Mariana` global is nil in another mod's `main.lua`

**Cause:** UE4SS isolates each mod's Lua state. Globals from one mod
aren't visible to another mod's top-level code.

**Fix:** Use the lifecycle-hook pattern from
[guides/cross-mod.md](../guides/cross-mod.md):

```lua
RegisterInitGameStatePostHook(function()
    if Mariana then
        -- ... use Mariana here ...
    end
end)
```

---

### Symptom: `Starting Lua mod 'Mariana'` appears in UE4SS.log, then errors

Read the error. Most commonly:

1. **`attempt to index a nil value (global 'X')`** — Mariana's main.lua
   references something that doesn't exist in this UE4SS build.
   Confirm UE4SS version is `experimental-latest`.
2. **`module 'Mods/Mariana/Scripts/api/foo' not found`** — file
   permissions or wrong folder layout. Verify
   `<game>/Binaries/Win64/ue4ss/Mods/Mariana/Scripts/api/` exists.

---

### Symptom: Mariana logs `WARN Events.HookUFunction failed for /Script/...`

**Cause:** The UFunction path is a best-guess until the SDK dump
identifies the real name.

**Fix:** Harmless. Run the SDK dump (see
[guides/sdk-generation.md](../guides/sdk-generation.md)) and the
watcher will rewrite the paths.

---

## The in-game console doesn't open

### Symptom: pressing `~`, `^`, `F10`, `þ`, or `ß` does nothing

**Cause:** Subnautica 2 doesn't ship with a working `UConsole` widget,
so even with `ConsoleEnablerMod` enabled, the bindings often fail to
attach.

**Fix:** Use UE4SS `RegisterKeyBind` directly from your mod — see the
[StackAll example](../../examples/StackAll/Scripts/main.lua).

---

## A hook callback doesn't fire

| Suspect | Test |
| --- | --- |
| Wrong UFunction path | Grep `SN2Functions.lua` for the exact name |
| Hooking is disabled in settings | Check `[Hooks]` section of `UE4SS-settings.ini` — some hooks default off |
| Pre-scan timing | Look for the green `PS scan successful` line in UE4SS.log; if missing, no hooks fire |
| Mod-state isolation | Hook callback runs in whichever state registered it first; cross-mod globals won't be visible |

---

## Items / recipes don't appear in-game

### Symptom: `Items.Define():Register()` returns but the item never shows

**Cause:** The candidate class names in `items.lua` haven't been
patched to real SN2 names yet; injection is a no-op.

**Fix:** Run the SDK dump. Mariana's bundled candidates were patched to
the real names (`SN2InventoryActor`, `SN2BaseItem`, …) on May 15, but
your local copy may pre-date that update.

Confirm with `grep -A 5 _dbCandidates Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/items.lua` —
should start with `"SN2InventoryActor",`.

---

## Game crashes when opening an inventory after using StackAll

**Cause:** The locker's slot-validation UFunction can't accept the
inflated `MaxItems` value.

**Fix:** Disable StackAll (`F6`), reopen the locker; the UI reverts to
vanilla. The mod's `IsFull` override is in place; if the crash persists,
file an issue with the `UE4SS.log` excerpt.

---

## `dotnet run` (Mariana.Tools) fails

| Symptom | Cause | Fix |
| --- | --- | --- |
| `Could not execute because the specified command or file was not found.` | .NET 8 SDK not installed | Install from <https://dotnet.microsoft.com/download/dotnet/8.0> |
| `error MSB1009: Project file does not exist` | Wrong working directory | Run from the **repo root**, not from `Mariana/` |

---

## The watcher script exits immediately

### Symptom: PowerShell window flashes and closes

**Cause:** PowerShell can't parse the file. Most often:

1. Em-dashes (`—`) in literal strings — replace with `-` or use
   `[char]8212`.
2. Smart quotes (`"` vs `"`) — replace with straight quotes.

**Fix:** The watcher script in this repo is parse-checked on every push
via CI. If your fork is failing, run:

```powershell
[System.Management.Automation.Language.Parser]::ParseFile(
    "tools/Watch-AndPatch.ps1", [ref]$null, [ref]$errors)
$errors  # should be empty
```

---

## Save data isn't persisting

**Cause:** The save UFunction hooks don't fire because the path is wrong.

**Fix:** Until the SDK dump confirms the right path, use
`Mariana.Config.Save("YourMod", data)` directly when you want to
persist — it writes to a config file that survives game launches but
*not* per-save-slot.
