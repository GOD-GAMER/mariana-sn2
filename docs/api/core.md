# `Mariana.Core`

Foundational utilities used by every other Mariana subsystem. You can use
these directly in your mod — they are stable, defensive, and don't depend
on any SN2 class names being known.

**Source:** [`api/core.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/core.lua)

---

## Logging

### `Core.Log(msg)`

```lua
---@param msg any   Converted via tostring()
function Core.Log(msg) end
```

Prefix-prints with `[Mariana] `. Output goes to the UE4SS GUI console
*and* `UE4SS.log`.

### `Core.Warn(msg)` / `Core.Error(msg)`

Same as `Log` but prefixed `[Mariana] WARN ` / `[Mariana] ERROR `.

---

## Defensive execution

### `Core.SafeCall(fn, ...)`

```lua
---@param fn function
---@vararg any
---@return any  (return value of fn, or nil on error)
function Core.SafeCall(fn, ...) end
```

`pcall` wrapper that logs the error via `Core.Error`. Use this around any
callback that touches UObjects so a single bad call can't crash the mod.

**Example:**
```lua
Core.SafeCall(function()
    SomePlayerActor:TakeDamage(10, nil, nil)
end)
```

### `Core.RunOnGameThread(fn)`

```lua
function Core.RunOnGameThread(fn) end
```

Forwards to UE4SS `ExecuteInGameThread`. Use when you're in a callback
that might not be on the game thread (FMOD callbacks, timers).

---

## OOP factory

### `Core.Class([parent])`

```lua
---@param parent  table|nil
---@return table
function Core.Class(parent) end
```

Returns a class table. Define an optional `:init(...)` method; call
`MyClass.new(...)` to construct.

**Example:**
```lua
local Animal = Core.Class()
function Animal:init(name) self.name = name end
function Animal:speak() print(self.name) end

local Dog = Core.Class(Animal)
function Dog:speak() Animal.speak(self); print("woof") end

local d = Dog.new("Rex")
d:speak()   -- Rex \n woof
```

---

## String helpers

### `Core.ToDisplayName(id)`

```lua
---@param  id string
---@return string
function Core.ToDisplayName(id) end
```

`"some_class_id"` → `"Some Class Id"`. Capitalises each underscored word.

### `Core.SanitiseClassId(id)`

```lua
---@param  id string
---@return string
function Core.SanitiseClassId(id) end
```

Lower-case, no spaces, alphanumeric + underscore only. Used by
`Items.Define` to normalise user-supplied identifiers.

---

## Table helpers

### `Core.DeepCopy(orig)`

Deep-copies a table, including metatables. Doesn't follow upvalues or
function closures.

### `Core.Merge(dst, src)`

Shallow merge of `src` into `dst`. Returns `dst` for chaining.

---

## UObject access

### `Core.GetProp(obj, name)`

```lua
---@param  obj  UObject
---@param  name string
---@return any|nil
function Core.GetProp(obj, name) end
```

Safe `obj[name]` read. Returns `nil` on error or if `obj` is invalid.

### `Core.SetProp(obj, name, value)`

```lua
---@param  obj   UObject
---@param  name  string
---@param  value any
---@return boolean
function Core.SetProp(obj, name, value) end
```

Safe `obj[name] = value` write. Returns `true` on success. Logs an error
via `Core.Error` on failure.

### `Core.FindFirst(shortName)`

```lua
---@param  shortName string   e.g. "PlayerController"
---@return UObject|nil
function Core.FindFirst(shortName) end
```

Wraps UE4SS's `FindFirstOf(...)`. Returns the first live instance, or
`nil`. **Only valid after `OnGameStart`** — call earlier and you'll get
nil because UObjects don't exist yet.

### `Core.FindAll(shortName)`

```lua
---@param  shortName string
---@return UObject[]
function Core.FindAll(shortName) end
```

Wraps UE4SS's `FindAllOf(...)`. Returns an empty array on error or if no
instances exist. Don't call this in a per-tick hook — it iterates GUObjectArray.

---

## Examples

### Wait for a class to exist

```lua
local function whenReady(className, callback)
    local function attempt()
        local obj = Core.FindFirst(className)
        if obj then callback(obj) return end
        -- Try again on the next map load
        Mariana.Events.Once("OnMapLoaded", attempt)
    end
    Mariana.Events.On("OnGameStart", attempt)
end

whenReady("SN2InventoryActor", function(inv)
    Core.Log("Inventory ready: " .. inv:GetFullName())
end)
```

### Log every player damage event

```lua
Mariana.Events.On("OnPlayerDamage", function(ev)
    Core.Log(("damage %.1f from %s"):format(ev.amount, tostring(ev.source)))
end)
```
