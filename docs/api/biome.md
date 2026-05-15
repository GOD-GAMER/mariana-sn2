# `Mariana.Biome`

Custom biome registration — fog, lighting, music, depth range, creature
affinity. Builds a `BiomeDef` that is queued for injection into SN2's
biome registry on game start.

**Source:** [`api/biome.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/biome.lua)

---

## `BiomeDef`

| Field | Type |
| --- | --- |
| `biomeId` | string (required) |
| `displayName` | string (required) |
| `minDepth` / `maxDepth` | number |
| `fogColor` | `{ R, G, B }` |
| `fogDensity` | number |
| `ambientLight` | number |
| `temperature` | number (°C) |
| `musicEvent` | FMOD path |
| `ambientSounds` | array of FMOD paths |
| `creatureIds` | array of `Creature.Define`'d IDs |

### Fluent builders

| Method | Sets |
| --- | --- |
| `:WithDepth(min, max)` | depth range |
| `:WithFog(r, g, b, density)` | fog colour + density |
| `:WithAmbientLight(v)` | ambient light multiplier |
| `:WithTemperature(c)` | temperature in °C |
| `:WithMusic(fmodPath)` | FMOD music event |
| `:AddAmbient(fmodPath)` | append an ambient FMOD event |
| `:AddCreature(classId)` | add a creature ID to the biome's affinity list |
| `:Register()` | queue for game injection |

---

## Module functions

### `Biome.Define(biomeId, displayName)` → `BiomeDef`

### `Biome.Get(biomeId)` → `BiomeDef | nil`

### `Biome.IsRegistered(biomeId)` → `boolean`

### `Biome.ForEach(fn)`

### Internal: `Biome._doRegister(def)`, `Biome._flushPendingInjects()`

---

## Example

```lua
local Biome    = Mariana.Biome
local Creature = Mariana.Creature

Biome.Define("glow_kelp", "Glowing Kelp Forest")
    :WithDepth(40, 120)
    :WithFog(0.1, 0.7, 0.4, 0.0008)
    :WithAmbientLight(0.6)
    :WithTemperature(8.0)
    :WithMusic("event:/Mods/MyMod/Music/GlowKelp")
    :AddAmbient("event:/Mods/MyMod/Ambient/Drips")
    :AddCreature("glow_eel")
    :Register()
```

---

## Caveats

- SN2's biome system is data-driven through `UWEWorldBiomeDataAsset`
  (probable name — confirmed by SDK dump). Until the actual asset class
  is wired, `_flushPendingInjects` is a no-op that just keeps the
  registry alive in mod-side code.
- Music + ambient FMOD events require the corresponding bank to be
  registered first via [`Sound.RegisterBank`](sound.md).
