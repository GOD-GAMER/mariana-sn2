# `Mariana.SaveData`

Per-mod save-slot extension. Mods register `onSave` / `onLoad` callbacks;
on save the callback's return value is serialised to a JSON sidecar
alongside the game's own save data.

**Source:** [`api/savedata.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/savedata.lua)

---

## Registration

### `SaveData.Register(modId, onSave, onLoad)`

```lua
---@param modId  string  Unique mod identifier — used as the sidecar filename
---@param onSave function  () -> table   Return the data you want persisted
---@param onLoad function  (table) -> () Receive your data when a slot is loaded
```

---

## In-memory key/value store

`SaveData` also exposes a tiny key/value layer so mods don't have to
maintain their own table-of-truth:

### `SaveData.Set(modId, key, value)`

```lua
---@param modId string
---@param key   string
---@param value any   must be JSON-serialisable
```

### `SaveData.Get(modId, key)` → `any | nil`

Read a key from the **most recently loaded** save data. Returns `nil` if
no slot has been loaded yet, or the key is absent.

---

## Internal hooks

### `SaveData._onSaveGame(slotName)`

Walks `_handlers`, calls each mod's `onSave`, persists the result via
`Config.Save` to `Saves/<slotName>/<modId>.json`.

### `SaveData._onLoadGame(slotName)`

Inverse: deserialise each `<modId>.json` and call the mod's `onLoad`.

### `SaveData._getCurrentSlot()` → `string`

Returns the active slot name, or `"default"` if it cannot be determined.

---

## Storage layout

```
<savedir>/<slotName>/
├─ … game's own save files …
├─ MyMod1.json     ← Mariana sidecar
└─ MyMod2.json     ← Mariana sidecar
```

Each sidecar is `Config.Load("Saves/<slotName>/<modId>", {})`.

---

## Example

```lua
local SaveData = Mariana.SaveData

SaveData.Register("MyMod",
    -- onSave: snapshot any state you care about
    function()
        return {
            score = MyMod.currentScore,
            unlocked = MyMod.unlockedItems,
        }
    end,
    -- onLoad: receive whatever onSave returned last time
    function(data)
        MyMod.currentScore   = data.score    or 0
        MyMod.unlockedItems  = data.unlocked or {}
    end
)
```

The same can be expressed with the key/value layer:

```lua
SaveData.Set("MyMod", "score", 1234)
SaveData.Set("MyMod", "unlocked", { "glow_ore", "deep_battery" })

-- Later, after a load:
local score = SaveData.Get("MyMod", "score")
```

---

## Caveats

- Sidecars only round-trip values JSON can represent — see
  [`Config`](config.md) for the supported types.
- Save / load hooks rely on the SN2 save UFunction being identified by
  the SDK dump. Mariana's `main.lua` registers best-guess paths
  (`/Script/Subnautica2.SN2SaveManager.SaveGame`,
   `/Script/Engine.GameplayStatics.SaveGameToSlot`) — if those don't
  exist yet the registration is a no-op with a warning, and the mod
  loader continues normally.
