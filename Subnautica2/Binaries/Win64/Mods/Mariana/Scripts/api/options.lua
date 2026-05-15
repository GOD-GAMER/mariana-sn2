-- ============================================================
--  Mariana API — api/options.lua
--  In-game mod options panel.
--
--  Mods call Options.GetPanel() to obtain a panel handle, then
--  add entries (toggles, sliders, dropdowns).  Values are
--  persisted via the Config subsystem and restored on load.
--  The panel is injected into SN2's options UI on game start.
-- ============================================================

local Core = Mariana and Mariana.Core or require("api/core")

local Options = {}

-- _panels[modId] = { modId, title, entries[] }
local _panels = {}

Options.OptionTypes = {
    Toggle   = "Toggle",
    Slider   = "Slider",
    Dropdown = "Dropdown",
    Keybind  = "Keybind",
}

-- ---- Panel management --------------------------------------

--- Get (or create) the options panel for a mod.
---@param modId string  Unique mod identifier — also used as Config file key
---@param title string  Human-readable panel title shown in the options menu
---@return table  Panel handle; pass to AddToggle / AddSlider / AddDropdown
function Options.GetPanel(modId, title)
    if not _panels[modId] then
        _panels[modId] = { modId = modId, title = title or modId, entries = {} }
        Core.Log("Options panel created: " .. modId)
    end
    return _panels[modId]
end

-- ---- Entry builders ----------------------------------------

--- Add a boolean toggle to a panel.
---@param panel    table     Panel from GetPanel()
---@param key      string    Config key; also the persistent storage key
---@param label    string    UI label shown next to the toggle
---@param default  boolean
---@param onChange function  Called with (newBool) when the player changes the value
function Options.AddToggle(panel, key, label, default, onChange)
    panel.entries[#panel.entries + 1] = {
        type     = Options.OptionTypes.Toggle,
        key      = key,
        label    = label,
        default  = default,
        onChange = onChange,
    }
end

--- Add a numeric slider to a panel.
---@param panel    table
---@param key      string
---@param label    string
---@param default  number
---@param min      number
---@param max      number
---@param step     number
---@param onChange function  Called with (newNumber)
function Options.AddSlider(panel, key, label, default, min, max, step, onChange)
    panel.entries[#panel.entries + 1] = {
        type     = Options.OptionTypes.Slider,
        key      = key,
        label    = label,
        default  = default,
        min      = min  or 0,
        max      = max  or 1,
        step     = step or 0.1,
        onChange = onChange,
    }
end

--- Add a dropdown (enum) to a panel.
---@param panel    table
---@param key      string
---@param label    string
---@param default  any        Must match one of the choices' value fields
---@param choices  table      Array of { value=any, label=string }
---@param onChange function   Called with (newValue)
function Options.AddDropdown(panel, key, label, default, choices, onChange)
    panel.entries[#panel.entries + 1] = {
        type     = Options.OptionTypes.Dropdown,
        key      = key,
        label    = label,
        default  = default,
        choices  = choices,
        onChange = onChange,
    }
end

--- Add a keybind option to a panel.
---@param panel    table
---@param key      string
---@param label    string
---@param default  string  Key name, e.g. "F5"
---@param onChange function  Called with (newKeyName)
function Options.AddKeybind(panel, key, label, default, onChange)
    panel.entries[#panel.entries + 1] = {
        type     = Options.OptionTypes.Keybind,
        key      = key,
        label    = label,
        default  = default,
        onChange = onChange,
    }
end

-- ---- Value access ------------------------------------------

--- Get the current persisted value for a panel entry (falls back to default).
---@param modId string
---@param key   string
---@return any
function Options.GetValue(modId, key)
    if Mariana and Mariana.Config then
        local cfg = Mariana.Config.Load(modId .. "_options") or {}
        if cfg[key] ~= nil then return cfg[key] end
    end
    local panel = _panels[modId]
    if panel then
        for _, entry in ipairs(panel.entries) do
            if entry.key == key then return entry.default end
        end
    end
    return nil
end

-- ---- UI callback -------------------------------------------

--- Called by the options UI layer when the player changes a value.
--- This persists the change and fires the entry's onChange handler.
---@param modId    string
---@param key      string
---@param newValue any
function Options._onValueChanged(modId, key, newValue)
    local panel = _panels[modId]
    if not panel then return end

    if Mariana and Mariana.Config then
        local cfg = Mariana.Config.Load(modId .. "_options") or {}
        cfg[key] = newValue
        Mariana.Config.Save(modId .. "_options", cfg)
    end

    for _, entry in ipairs(panel.entries) do
        if entry.key == key and entry.onChange then
            Core.SafeCall(entry.onChange, newValue)
        end
    end
end

-- ---- Iterate panels ----------------------------------------

function Options.ForEach(fn)
    for modId, panel in pairs(_panels) do Core.SafeCall(fn, modId, panel) end
end

-- ---- UE5 injection -----------------------------------------

local _uiCandidates = {
    "SN2OptionsPanel",
    "ModOptionsUI",
    "OptionsMenuWidget",
    "SN2ModMenuManager",
    "GameOptionsWidget",
}

function Options._flushPendingInjects()
    local UI = nil
    for _, name in ipairs(_uiCandidates) do
        UI = Core.FindFirst(name)
        if UI then
            Core.Log("Options: using UI '" .. name .. "'")
            break
        end
    end

    if not UI then
        Core.Warn("Options: options UI not found — panels queued until menu opens.")
        return
    end

    for modId, panel in pairs(_panels) do
        local ok, err = pcall(function()
            if     UI.AddModPanel    then UI:AddModPanel(modId, panel)
            elseif UI.RegisterPanel  then UI:RegisterPanel(modId, panel)
            end
            Core.Log("Options: panel registered for '" .. modId .. "'")
        end)
        if not ok then
            Core.Error("Options: panel registration failed for '" .. modId .. "': " .. tostring(err))
        end
    end
end

return Options
