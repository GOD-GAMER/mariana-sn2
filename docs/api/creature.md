# `Mariana.Creature`

Custom creature / AI Blueprint registration with biome affinity and
spawn weighting.

**Source:** [`api/creature.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/creature.lua)

---

## `CreatureDef`

| Field | Type |
| --- | --- |
| `classId` | string (required) |
| `blueprintPath` | string (required, full UE content path) |
| `displayName` | string |
| `biomes` | array of biome IDs |
| `spawnWeight` | number (`0.0`–`1.0`) |
| `maxCount` | int |
| `minDepth` / `maxDepth` | number |
| `isAggressive` | bool |

### Fluent builders

| Method | Sets |
| --- | --- |
| `:WithName(name)` | display name |
| `:InBiome(biomeId)` | append to biome affinity |
| `:WithSpawnWeight(w)` | spawn weight |
| `:WithMaxCount(n)` | per-region cap |
| `:WithDepth(min, max)` | depth window |
| `:AsAggressive()` | mark as hostile |
| `:Register()` | queue for injection |

---

## Module functions

### `Creature.Define(classId, blueprintPath)` → `CreatureDef`

### `Creature.Get(classId)` → `CreatureDef | nil`

### `Creature.IsRegistered(classId)` → `boolean`

### `Creature.ForEach(fn)`

### Internal: `Creature._doRegister(def)`, `Creature._flushPendingInjects()`

---

## Example

```lua
local Creature = Mariana.Creature

Creature.Define("glow_eel",
        "/Game/Mods/MyMod/BP_GlowEel.BP_GlowEel_C")
    :WithName("Glow Eel")
    :InBiome("glow_kelp")
    :InBiome("twilight_caves")
    :WithSpawnWeight(0.3)
    :WithMaxCount(8)
    :WithDepth(40, 200)
    :Register()

Mariana.Events.On("OnCreatureSpawn", function(ev)
    if ev.classId == "glow_eel" then
        Mariana.Sound.Play("ping", ev.Actor:K2_GetActorLocation())
    end
end)
```

---

## Caveats

- SN2's creature manager / spawn-tables class isn't confirmed yet. The
  module probes `CreatureManager`, `CreatureRegistry`, `Wildlife`,
  `SpawnManager` via candidate lookup.
- Blueprints must be cooked into a `.pak` and packaged with your mod
  for the path to resolve at runtime — see
  [guides/publishing.md](../guides/publishing.md).
