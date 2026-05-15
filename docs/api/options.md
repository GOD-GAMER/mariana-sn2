# `Mariana.Options`

In-game mod options panel. Mods request a panel by `modId`, attach
toggle / slider / dropdown / keybind entries, and the values persist via
[`Mariana.Config`](config.md).

**Source:** [`api/options.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/options.lua)

---

## Panels

### `Options.GetPanel(modId, title)` → `panel`

```lua
---@param  modId string  Unique mod id — also the Config storage key
---@param  title string  Title shown in the options menu
---@return table  Panel handle for AddXxx
```

### `Options.ForEach(fn)`

```lua
fn(modId, panel)   -- called for each registered panel
```

---

## Entries

### `Options.AddToggle(panel, key, label, default, onChange)`

```lua
---@param panel    table     from GetPanel
---@param key      string    config key (also the persistent storage key)
---@param label    string    UI label
---@param default  boolean
---@param onChange function  (newBool) -> ()
```

### `Options.AddSlider(panel, key, label, default, min, max, step, onChange)`

```lua
---@param panel    table
---@param key      string
---@param label    string
---@param default  number
---@param min      number
---@param max      number
---@param step     number
---@param onChange function   (newNumber) -> ()
```

### `Options.AddDropdown(panel, key, label, default, choices, onChange)`

```lua
---@param panel    table
---@param key      string
---@param label    string
---@param default  any
---@param choices  { { value=any, label=string }, ... }
---@param onChange function    (newValue) -> ()
```

### `Options.AddKeybind(panel, key, label, default, onChange)`

```lua
---@param panel    table
---@param key      string
---@param label    string
---@param default  string     key name e.g. "F5"
---@param onChange function   (newKeyName) -> ()
```

---

## Reading values

### `Options.GetValue(modId, key)` → `any`

Returns the current persisted value, falling back to the entry default.

---

## Internal

### `Options._onValueChanged(modId, key, newValue)`

Called by the SN2 options UI layer when the player edits a value. Persists
via `Config.Save` and fires the entry's `onChange`. Mods don't call this
directly.

### `Options._flushPendingInjects()`

Wires the panels into the live SN2 options UI on game start.

---

## Example

```lua
local Options = Mariana.Options

local p = Options.GetPanel("MyMod", "My Awesome Mod")

Options.AddToggle(p, "enabled", "Enabled", true,
    function(v) Mariana.Core.Log("enabled -> " .. tostring(v)) end)

Options.AddSlider(p, "spawn_rate", "Spawn Rate",
    0.5, 0.0, 1.0, 0.05,
    function(v) MyMod.spawnRate = v end)

Options.AddDropdown(p, "difficulty", "Difficulty",
    "normal",
    {
        { value = "easy",   label = "Easy"   },
        { value = "normal", label = "Normal" },
        { value = "hard",   label = "Hard"   },
    },
    function(v) MyMod.difficulty = v end)

Options.AddKeybind(p, "hotkey", "Toggle Hotkey", "F5",
    function(k) Mariana.Core.Log("rebound to " .. k) end)
```

---

## Caveats

- Mariana probes the SN2 options-UI class via candidate lookup
  (`SN2OptionsPanel`, `ModOptions`, `OptionsWidget`, `ModMenu`).
  `SN2OptionsPanel` was confirmed at runtime — see Mariana's startup
  log line `Options: using UI 'SN2OptionsPanel'`.
- Until the actual UI injection is wired, panels are stored in the
  Mariana registry but **not** visible in-game. Mods can still read
  values via `Options.GetValue` to seed their own UMG menus.
