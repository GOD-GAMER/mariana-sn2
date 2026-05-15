# `Mariana.Sound`

FMOD Studio bank registration and event playback.

**Source:** [`api/sound.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/sound.lua)

---

## Banks

### `Sound.RegisterBank(bankId, bankPath)`

```lua
---@param bankId   string  Unique identifier for this bank
---@param bankPath string  Path to the .bank file (absolute or content-relative)
```

Register and attempt to load the bank immediately. If the audio manager
isn't live yet, the bank is queued for `_flushPendingInjects`.

### Internal: `Sound._tryLoadBank(bankId)`

---

## Events

### `Sound.RegisterEvent(eventId, fmodPath, [bankId])`

```lua
---@param eventId  string       Unique identifier (e.g. "mymod_explosion")
---@param fmodPath string       FMOD event path (e.g. "event:/Mods/MyMod/Explosion")
---@param bankId   string|nil   Parent bank id (optional)
```

---

## Playback

### `Sound.Play(eventId, [location])`

```lua
---@param eventId  string
---@param location { X=number, Y=number, Z=number } | nil
```

If `location` is given, the event plays positionally; otherwise it's 2D.

### `Sound.Stop(eventId)`

### `Sound.PlayRaw(fmodPath, [location])`

Same as `Play` but bypasses the registry — pass a raw FMOD event path.

---

## Flush

### `Sound._flushPendingInjects()`

Retry loading any banks that failed on registration. Called on
`OnGameStart`.

---

## Example

```lua
local Sound = Mariana.Sound

-- Register a bank packaged with your mod
Sound.RegisterBank("mymod_bank",
    "Mods/MyMod/audio/mymod.bank")

-- Register a few events from it
Sound.RegisterEvent("ping",      "event:/Mods/MyMod/Ping",      "mymod_bank")
Sound.RegisterEvent("explosion", "event:/Mods/MyMod/Explosion", "mymod_bank")

-- Trigger on damage
Mariana.Events.On("OnPlayerDamage", function(ev)
    Sound.Play("ping")
end)

-- Or play at a world location
Mariana.Events.On("OnItemPickup", function(ev)
    local loc = ev.Actor:K2_GetActorLocation()
    Sound.Play("ping", loc)
end)
```

---

## Caveats

- SN2 uses FMOD Studio integration through Blueprints; the exact audio
  manager class is one of: `AudioManager`, `FMODManager`, `SoundManager`,
  `AudioSystem`. Mariana probes all of these via candidate lookup.
- `.bank` files must be packaged with your mod and the path must be
  resolvable from the game's working directory at load time.
