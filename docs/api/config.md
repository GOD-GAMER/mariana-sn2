# `Mariana.Config`

JSON-backed persistent configuration for mods. Each mod owns one config
file at `<game>/Binaries/Win64/Mods/<ModName>/config.json`.

**Source:** [`api/config.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/config.lua)

---

## Functions

### `Config.Load(modName, defaults)` → `table`

```lua
---@param modName  string  Used as folder + file name
---@param defaults table   Default values; merged with whatever is on disk.
---@return table
```

Reads `Mods/<modName>/config.json`, merges with `defaults`, returns the
result. If the file is missing or unreadable, returns a copy of
`defaults`. Pure Lua — no schema validation.

### `Config.Save(modName, data)` → `boolean`

```lua
---@param modName string
---@param data    table
---@return boolean  true on success
```

Serialises `data` to `Mods/<modName>/config.json` (pretty-printed JSON).
Returns `false` if the directory isn't writable.

### `Config.Reset(modName, defaults)`

Overwrites the file with a fresh `defaults` table.

---

## JSON limitations

The built-in serialiser handles:
- Strings, numbers, booleans, `nil`
- Arrays of any of the above
- Objects (tables with string keys) of any of the above
- Nested combinations of the above

It does **not** support:
- Functions, threads, userdata
- Cyclic tables
- Sparse arrays with `nil` holes
- Custom metatables (they're ignored)

For more complex needs, ship a Lua JSON library in your mod's `Scripts/`
folder.

---

## Example

```lua
local Config = Mariana.Config

local cfg = Config.Load("MyMod", {
    enabled      = true,
    spawn_rate   = 0.5,
    log_level    = "info",
    blocked_ids  = {},     -- array
})

if cfg.enabled then
    Mariana.Core.Log("MyMod enabled, spawn_rate=" .. cfg.spawn_rate)
end

-- Update + persist
cfg.spawn_rate = 0.8
Config.Save("MyMod", cfg)
```

---

## Cross-references

- [`Mariana.Options`](options.md) builds on `Config` for its persisted
  values — registering a panel entry automatically reads/writes
  `Mods/<modId>/config.json`.
- [`Mariana.SaveData`](savedata.md) uses `Config` internally for the
  per-save sidecar files.
