# Architecture

This page explains *how* Mariana is laid out and *why*. If you only want
to write a mod, you can skip this — but it's the first thing to read
before contributing.

---

## Layers, top to bottom

```
┌────────────────────────────────────────────────────────────────┐
│ Your mod (Lua) — uses the Mariana global                       │
├────────────────────────────────────────────────────────────────┤
│ Mariana Lua API  (Subnautica2/Binaries/Win64/Mods/Mariana/)    │
│   main.lua         lifecycle wiring + global publication       │
│   api/core.lua     SafeCall, FindFirst, FindAll, ...           │
│   api/items.lua    item builder + deferred SN2 injection       │
│   api/...          12 more subsystem modules                   │
├────────────────────────────────────────────────────────────────┤
│ MarianaCPP  (optional native companion)                        │
│   src/hooks/PlayerHooks.cpp    /Script/...SN2Character UFuncs  │
│   src/hooks/ItemHooks.cpp      pickup, drop, craft, equip      │
│   src/hooks/SaveHooks.cpp      save/load                       │
├────────────────────────────────────────────────────────────────┤
│ UE4SS    (you install this — not part of this repo)            │
│   UE4SS.dll       Lua + C++ API; RegisterHook; FindAllOf       │
├────────────────────────────────────────────────────────────────┤
│ Subnautica 2 game process (UE 5.6.1, build CL-113109)          │
└────────────────────────────────────────────────────────────────┘
```

The Lua layer is the **primary API surface** for mod authors. The C++
companion exists so we can hook things that are too hot for Lua (per-tick
or per-frame). Most mods won't need it.

---

## The bootstrap dance (`main.lua`)

When UE4SS loads Mariana:

1. **Lua modules are required** in dependency order:
   `core → language → items → crafting → sprites → prefabs → events →
    console → config → biome → sound → creature → options → savedata`.
   Each module returns its public table.
2. **The `Mariana` global is published** — `Mariana = { Core = …, Items = …, … }`.
   This makes the framework reachable as `Mariana.<Subsystem>` from any
   Lua code that runs in the same UE4SS Lua state.
3. **Lifecycle hooks are registered**:
   - `RegisterInitGameStatePostHook` → fires `OnGameStart` on the events
     bus and runs every subsystem's `_flushPendingInjects()` so deferred
     registrations can attach to live UObjects.
   - `RegisterLoadMapPreHook` / `…PostHook` → fire `OnMapPreLoad` / `OnMapLoaded`.
   - `RegisterBeginPlayPostHook` → if the actor is a player character,
     fire `OnPlayerSpawn`.
   - `RegisterProcessConsoleExecPreHook` → dispatch into `Mariana.Console`.
4. **Save / load UFunction hooks** are wired up via `Events.HookUFunction`
   with a best-guess UFunction path; the resulting warning is harmless if
   the path doesn't exist yet (it just means save-event hooks are inactive
   until the SDK dump rewrites those paths).

---

## Deferred injection — the key pattern

Most subsystems can't talk to the game at file-load time, because UObjects
don't exist yet. So every "Register" call inside a module is split in two:

```lua
function Items.Define(classId, name, desc)
    local def = ItemDef.new(classId, name, desc)   -- 1. build user-facing def
    _pending[#_pending + 1] = def                  -- 2. queue for later
    return def
end

function Items._flushPendingInjects()              -- 3. main.lua calls this
    for _, def in ipairs(_pending) do              --    when InitGameState fires
        Items._tryInjectUE(def)
    end
end
```

This is **the central idea in Mariana** — every `_flushPendingInjects()`
function is the bridge between "what the modder asked for" and "what UE5
needs to be told". When the SDK class names are unknown, the flush
function falls back to a multi-candidate lookup; once Phase 2 (SDK dump)
identifies the real class, the leading candidate becomes a single match.

---

## Multi-candidate class lookups

Subnautica 2's class names aren't published anywhere, so every subsystem
that touches a game class probes a list of plausible candidates and
picks the first that matches:

```lua
local _dbCandidates = {
    "SN2InventoryActor",       -- ← real name, found in UHT dump
    "SN2InventoryViewModel",
    "SN2BaseItem",
    "SN2PickupItem",
    -- legacy guesses kept as fall-throughs
}

for _, name in ipairs(_dbCandidates) do
    DB = Core.FindFirst(name)
    if DB then
        Core.Log("Items: using item database '" .. name .. "'")
        break
    end
end
```

When [tools/Watch-AndPatch.ps1](../tools/Watch-AndPatch.ps1) sees a fresh
UHT dump, it rewrites the leading entry in each `_dbCandidates` array to
the best wildcard match it found. The other entries stay around as a
safety net for future game updates that rename a class.

---

## The C++ companion ([MarianaCPP](../MarianaCPP/))

This is a separate UE4SS C++ mod (not bundled into the Lua API). It
exists for two reasons:

1. **Hot paths.** Hooking `BeginPlay` for every actor in Lua adds
   measurable overhead; doing it in C++ doesn't.
2. **Easier UFunction interception.** UE4SS's C++ `RegisterHook` is
   slightly more permissive than the Lua one.

The C++ hooks fire UE4SS native events that Lua can listen to via the
events bus, so consumers don't need to choose between native or scripted.

If you're not touching hooks, you can ignore MarianaCPP entirely.

---

## The .NET 8 dev tool ([Mariana](../Mariana/))

Reads UE4SS's UHT header dump (`Mods/Mariana/Scripts/generated/UHTHeaderDump/`)
and emits:

| Output | Purpose |
| --- | --- |
| `SN2Classes.lua` | All UClass names, exposed as `SN2Classes.SOMECLASS = "SomeClass"` |
| `SN2Functions.lua` | All UFunction full paths, keyed by `"Class.Func"` |
| `SN2HookStubs.cpp` | C++ `SafeRegisterHook(...)` calls ready to paste into MarianaCPP |

This is what unlocks Phase-2 symbol discovery. Without it, the API works
through fallback candidate lookups; with it, every lookup is a direct hit.

See [guides/sdk-generation.md](guides/sdk-generation.md) for the workflow.

---

## The watcher ([tools/Watch-AndPatch.ps1](../tools/Watch-AndPatch.ps1))

A PowerShell script that:

1. Watches for `ue4ss/UHTHeaderDump/` to appear in the game folder.
2. Runs Mariana.Tools against it to regenerate the SN2 stubs.
3. Parses `SN2Classes.lua` and `SN2Functions.lua`.
4. Rewrites the leading entry in every `_dbCandidates` array (Lua)
   and every `kXxx` constant (C++) to the real class name / UFunction path.

Run it before you launch the game; trigger an in-game dump with
`mariana_dump_enable` then load any save. The watcher does the rest.

---

## Repo top-level files

| File | What it does |
| --- | --- |
| [`manifest.json`](../manifest.json) | Thunderstore / NexusMods package metadata |
| [`ldoc.ld`](../ldoc.ld) | LDoc config to generate the HTML reference site |
| [`Mariana.sln`](../Mariana.sln) | Visual Studio solution for the .NET tool |
| [`.github/workflows/sdk-gen.yml`](../.github/workflows/sdk-gen.yml) | CI: regenerate stubs on new game builds |
| [`tests/run_tests.lua`](../tests/run_tests.lua) | Lua unit-test harness |
