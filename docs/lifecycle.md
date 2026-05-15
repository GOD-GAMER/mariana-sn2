# Lifecycle hooks and event order

Mariana publishes lifecycle events on top of UE4SS's hook primitives. This
page documents both layers and the order in which they fire.

---

## Event flow at game start

```
Game process starts
   │
   ├─ UE4SS DLL injects, runs AOB scan
   │   └─ Lua mods get loaded; each mod's main.lua runs once
   │      (At this point, NO UObjects exist yet. Don't FindAllOf here.)
   │
   ├─ Engine creates GameMode / GameState for the main menu
   │   └─ RegisterInitGameStatePostHook fires
   │      └─ Mariana raises Events  "OnGameStart"
   │      └─ Mariana flushes ALL subsystem _flushPendingInjects()
   │      └─ UObjects are now live; FindFirst / FindAll work.
   │
   ├─ User clicks "Load Game" or "New Game"
   │   └─ RegisterLoadMapPreHook fires    → Events "OnMapPreLoad"
   │   └─ Map streams in
   │   └─ RegisterLoadMapPostHook fires   → Events "OnMapLoaded"
   │
   ├─ Actors begin play one-by-one
   │   └─ RegisterBeginPlayPostHook(Actor) fires per actor
   │      └─ If actor is a player character class, Mariana raises
   │         Events "OnPlayerSpawn" { Actor = … }
   │
   ├─ Player presses ` or types in the in-game console
   │   └─ RegisterProcessConsoleExecPreHook fires
   │      └─ Mariana.Console._dispatch(cmd, parts) — if registered,
   │         consume the command before the engine sees it.
   │
   └─ Player saves
       └─ Engine.GameplayStatics.SaveGameToSlot UFunction fires
          └─ Mariana raises Events "OnBeforeSave" { savePath }
          └─ SaveData._onSaveGame(slotName) serialises mod sidecars
          └─ Events "OnAfterSave" { savePath }
```

---

## UE4SS hook primitives (low-level)

These are functions UE4SS exposes globally. Mariana wraps them with
friendlier names; you can call them directly if you don't want to depend
on Mariana.

| UE4SS function | Fires when |
| --- | --- |
| `RegisterInitGameStatePostHook(fn)` | `AGameModeBase::InitGameState` is called (once per level) |
| `RegisterLoadMapPreHook(fn)` | Before `UEngine::LoadMap` |
| `RegisterLoadMapPostHook(fn)` | After `UEngine::LoadMap` |
| `RegisterBeginPlayPostHook(fn)` | After every actor's `BeginPlay` (very high frequency) |
| `RegisterEndPlayPostHook(fn)` | After every actor's `EndPlay` |
| `RegisterProcessConsoleExecPreHook(fn)` | Before `UPlayer::Exec` (console command) |
| `RegisterProcessConsoleExecPostHook(fn)` | After the same |
| `RegisterConsoleCommandHandler(name, fn)` | When the player types `name` in the in-game console |
| `RegisterKeyBind(Key, [Modifiers], fn)` | When the given key combination is pressed |
| `RegisterHook(uFunctionPath, prefn, postfn)` | Hook any UFunction by its `/Script/...` path |

> **Hot-path warning.** `BeginPlayPostHook` and `AActorTick` fire for every
> actor in the world. Do as little work as possible inside them — defer
> with `ExecuteInGameThread` if you need to do anything non-trivial.

---

## Mariana events (high-level)

Subscribe with `Mariana.Events.On(name, function(payload) … end)`.

| Event | Payload | When |
| --- | --- | --- |
| `OnGameStart` | `{ GameMode }` | Once per level, after `InitGameState` |
| `OnMapPreLoad` | `{ URL }` | Before any map load |
| `OnMapLoaded` | `{ URL }` | After the map finishes loading |
| `OnPlayerSpawn` | `{ Actor }` | When an actor whose class name contains `PlayerCharacter` or `SurvivalCharacter` finishes `BeginPlay` |
| `OnItemRegistered` | `{ def }` | Mariana-internal — when `Items.Define():Register()` is called |
| `OnItemPickup` | `{ Actor, Item }` | (Requires the C++ hook to be wired — depends on SDK dump) |
| `OnItemCraft` | `{ Actor, classId, recipe }` | (Requires C++ hook) |
| `OnItemDrop` | `{ Actor, Item }` | (Requires C++ hook) |
| `OnItemEquip` | `{ Actor, Item, slot }` | (Requires C++ hook) |
| `OnPlayerDamage` | `{ Actor, amount, source }` | (Requires C++ hook) |
| `OnPlayerDeath` | `{ Actor }` | (Requires C++ hook) |
| `OnCreatureSpawn` | `{ Actor, classId }` | When a `Creature.Define`'d class spawns |
| `OnBiomeEnter` | `{ Actor, biomeName }` | When the player enters a `Biome.Define`'d region |
| `OnBeforeSave` | `{ savePath }` | Just before the save UFunction runs |
| `OnAfterSave` | `{ savePath }` | After save completes |
| `OnAfterLoad` | `{ savePath }` | After a save slot finishes loading |

---

## What's safe at each stage

| Stage | UObjects live? | Can call FindAllOf? | Should you write to game state? |
| --- | :---: | :---: | :---: |
| `main.lua` top-level | ❌ | ❌ | ❌ |
| `OnGameStart` | ✅ | ✅ | ✅ (use `ExecuteInGameThread` to be safe) |
| `OnMapLoaded` | ✅ | ✅ | ✅ |
| `OnPlayerSpawn` | ✅ | ✅ | ✅ |
| Inside a UFunction hook | ✅ | ✅ | ⚠️ Be careful — you're on the game thread already, so avoid long work |

---

## Common pattern: defer until ready

If you don't know when your dependency will exist, define a `_pending`
queue and a `_tryInjectUE` function the way Mariana's own subsystems do:

```lua
local _pending = {}

function MySubsystem.Define(...)
    local def = {...}
    _pending[#_pending + 1] = def
    return def
end

local function _tryInject(def)
    local DB = Core.FindFirst("SomeRealClass")
    if not DB then return false end
    -- ... call DB methods to register def ...
    return true
end

function MySubsystem._flushPendingInjects()
    local stillPending = {}
    for _, def in ipairs(_pending) do
        if not _tryInject(def) then stillPending[#stillPending + 1] = def end
    end
    _pending = stillPending
end

-- Wire from main.lua
Mariana.Events.On("OnGameStart", MySubsystem._flushPendingInjects)
Mariana.Events.On("OnMapLoaded", MySubsystem._flushPendingInjects)
```
