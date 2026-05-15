# `Mariana.Prefabs`

Actor / Blueprint spawning helpers. Registers Blueprint paths under
friendly `classId`s, then spawns them in the world.

**Source:** [`api/prefabs.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/prefabs.lua)

---

## Functions

### `Prefabs.Register(classId, blueprintPath)`

```lua
---@param classId       string  Unique identifier
---@param blueprintPath string  Full UE content path, e.g.
---                             "/Game/Mods/MyMod/BP_MyActor.BP_MyActor_C"
```

### `Prefabs.IsRegistered(classId)` → `boolean`

### `Prefabs.Spawn(classId, location, [rotation])`

```lua
---@param  classId   string
---@param  location  { X=number, Y=number, Z=number }
---@param  rotation  { Pitch=number, Yaw=number, Roll=number } | nil
---@return AActor | nil
```

Spawns the registered prefab at `location`. Returns the spawned actor.

### `Prefabs.SpawnRaw(blueprintPath, location, [rotation])`

```lua
---@param  blueprintPath string
---@param  location      { X=number, Y=number, Z=number }
---@param  rotation      table | nil
---@return AActor | nil
```

Skip the registry — spawn an actor by its full Blueprint path.

### `Prefabs.AddComponent(actor, compClass)`

```lua
---@param  actor     AActor
---@param  compClass string   Short class name, e.g. "StaticMeshComponent"
---@return UObject | nil
```

Construct and attach a component to an existing actor.

### `Prefabs.FindChild(actor, childName)` → `UObject | nil`

Recursive child-component lookup by name.

---

## Internal

| Function | Purpose |
| --- | --- |
| `Prefabs._resolveClass(classId)` | Resolve the UClass from the registered path; caches the result on the entry |

---

## Example

```lua
local Prefabs = Mariana.Prefabs

Prefabs.Register("glow_orb",
    "/Game/Mods/MyMod/BP_GlowOrb.BP_GlowOrb_C")

Mariana.Events.On("OnPlayerSpawn", function(ev)
    local pos = ev.Actor:K2_GetActorLocation()
    pos.X = pos.X + 100
    Prefabs.Spawn("glow_orb", pos)
end)
```

---

## Caveats

- `SpawnActor` requires a live `UWorld`. The helpers internally find it
  via `Core.FindFirst("World")`; if no world exists yet, the spawn fails
  silently and returns `nil`. Call from a lifecycle hook (`OnGameStart`
  / `OnMapLoaded` / `OnPlayerSpawn`), not from your mod's top-level chunk.
- For high-volume spawns (effects, projectiles), wrap calls in
  `Core.RunOnGameThread` so they don't race with the main thread.
