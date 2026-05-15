# `Mariana.Events`

Type-safe publish / subscribe event bus. Wraps UE4SS lifecycle and
UFunction hooks behind a consistent `Events.On(name, fn)` API.

**Source:** [`api/events.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/events.lua)

---

## Subscribing

### `Events.On(eventName, fn)` → `integer (handle)`

```lua
---@param  eventName string
---@param  fn        function    (data) -> ()
---@return integer   handle      pass to Off() to unsubscribe
```

### `Events.Once(eventName, fn)`

Same as `On` but unsubscribes after the first dispatch.

### `Events.Off(eventName, handle)`

### `Events.Clear(eventName)`

Remove **all** handlers for `eventName`.

### `Events.HandlerCount(eventName)` → `integer`

---

## Internal — raise an event

### `Events._raise(eventName, data)`

Mariana modules and `main.lua` call this; mods shouldn't fire their own
custom names through `_raise` unless they're inventing a new event
namespace (in which case, prefix to avoid collision: `_raise("mymod_…")`).

---

## Hooking native UFunctions

### `Events.HookUFunction(uFunctionPath, eventName, [payloadFn])`

```lua
---@param uFunctionPath string  "/Script/SN2.SN2Character.OnDamaged"
---@param eventName     string  Mariana event to raise on each call
---@param payloadFn     function|nil   (self, params...) -> table
```

Registers a UE4SS `RegisterHook` and translates each invocation into a
Mariana event. If the UFunction doesn't exist (common before SDK dump),
the call logs a warning and continues — your mod won't crash.

---

## Well-known event names

Documented in [`api/events.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/events.lua) and reproduced here:

### Lifecycle
| Event | Payload |
| --- | --- |
| `OnGameStart` | `{ GameMode }` |
| `OnMapPreLoad` | `{ URL }` |
| `OnMapLoaded` | `{ URL }` |
| `OnPlayerSpawn` | `{ Actor }` |

### Items / Crafting
| Event | Payload |
| --- | --- |
| `OnItemRegistered` | `{ def }` *(Mariana internal)* |
| `OnItemPickup` | `{ Actor, Item }` |
| `OnItemCraft` | `{ Actor, classId, recipe }` |
| `OnItemDrop` | `{ Actor, Item }` |
| `OnItemEquip` | `{ Actor, Item, slot }` |

### Player / World
| Event | Payload |
| --- | --- |
| `OnPlayerDamage` | `{ Actor, amount, source }` |
| `OnPlayerDeath` | `{ Actor }` |
| `OnCreatureSpawn` | `{ Actor, classId }` |
| `OnBiomeEnter` | `{ Actor, biomeName }` |

### Save system
| Event | Payload |
| --- | --- |
| `OnBeforeSave` | `{ savePath }` |
| `OnAfterSave` | `{ savePath }` |
| `OnAfterLoad` | `{ savePath }` |

---

## Examples

### Track player health

```lua
local lastHealth = 100
Mariana.Events.On("OnPlayerDamage", function(ev)
    lastHealth = lastHealth - ev.amount
    if lastHealth <= 25 then
        Mariana.Core.Log("Low health warning!")
    end
end)

Mariana.Events.On("OnPlayerDeath", function(ev)
    Mariana.Core.Log("You died. Resetting tracker.")
    lastHealth = 100
end)
```

### Hook an SN2 UFunction manually

```lua
-- Path is best-guess until SDK dump confirms it.
Mariana.Events.HookUFunction(
    "/Script/Subnautica2.SN2Character.OnDeath",
    "OnPlayerDeath",
    function(self, ...)
        return { Actor = self:get() }
    end
)
```
