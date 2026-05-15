# `Mariana.Language`

Localisation layer. Mods register `key → string` pairs per language;
lookups fall back from the active language → `en` → the raw key.

**Source:** [`api/language.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/language.lua)

---

## Functions

### `Language.SetActive(lang)`

```lua
---@param lang string   e.g. "en", "de", "fr"
function Language.SetActive(lang) end
```

Mods should rarely call this — Mariana mirrors the game's active language.
Setting it manually is useful for previewing translations.

### `Language.GetActive()` → `string`

### `Language.Set(key, value)`

```lua
---@param key   string
---@param value string
```

Register a string for the **currently active** language.

### `Language.SetForLanguage(lang, key, value)`

Register a string for a specific language.

### `Language.SetMany(tbl)`

```lua
---@param tbl table  { key = value, ... }
```

Bulk register for the active language.

### `Language.Get(key)` → `string`

Lookup. Fallback order: active language → `en` → the key itself.

### `Language.AllKeys()` → `string[]`

All registered keys for the active language.

### `Language.RegisterItem(classId, name, tooltip)`

Convenience helper called automatically by `Items.Register()`. Registers
both `classId` (display name) and `classId .. "_Tooltip"` keys for the
active language.

---

## Conventions

| Key suffix | What it is |
| --- | --- |
| `<classId>` | Display name (used by Items, Crafting tab labels, etc.) |
| `<classId>_Tooltip` | Description / tooltip text |
| `<modId>_<key>` | Recommended for free-form strings to avoid collisions |

---

## Example

```lua
local Language = Mariana.Language
local Items    = Mariana.Items

-- English (active)
Language.SetMany({
    glow_ore         = "Glow Ore",
    glow_ore_Tooltip = "A faintly luminescent mineral.",
})

-- German fallback
Language.SetForLanguage("de", "glow_ore",         "Leucht-Erz")
Language.SetForLanguage("de", "glow_ore_Tooltip", "Ein schwach leuchtendes Mineral.")

Items.Define("glow_ore", Language.Get("glow_ore"), Language.Get("glow_ore_Tooltip"))
    :Register()
```
