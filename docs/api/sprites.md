# `Mariana.Sprites`

Icon / texture registry for mod items. Maps mod-assigned `classId`s to
UE content paths and resolves them to `UTexture2D` instances on game start.

**Source:** [`api/sprites.lua`](../../Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/sprites.lua)

---

## Functions

### `Sprites.Register(classId, assetPath)`

```lua
---@param classId   string  Item/entity class identifier
---@param assetPath string  UE content path
```

Register an asset-path icon for a classId. The asset is **not** loaded
yet — it's queued and resolved on game start.

### `Sprites.IsRegistered(classId)` → `boolean`

### `Sprites.Get(classId)` → `{ path, texture } | nil`

Returns the entry; `texture` is `nil` until `_load(classId)` has run.

### `Sprites.GetTexture(classId)` → `UTexture2D | nil`

Lazy-loads the texture and returns it. Returns `nil` if the asset path
is invalid or the call happens before UObjects exist.

### `Sprites.LoadAll()`

Force-load every registered sprite that hasn't been resolved. Called
automatically on `OnGameStart`.

### `Sprites.ModAssetPath(modName, assetName)` → `string`

```lua
---@param modName   string  e.g. "MyAwesomeMod"
---@param assetName string  e.g. "Icons/MyItem"
---@return string  e.g. "/Game/Mods/MyAwesomeMod/Icons/MyItem"
```

Convention helper for content-browser paths.

### `Sprites.LoadFromFile(filePath)` → `UObject | nil`

Editor/dev only — most mods will not use this. Loading raw `.png` files
from disk at runtime requires a separate UE4SS C++ mod or Blueprint.

---

## Internal

| Function | Purpose |
| --- | --- |
| `Sprites._load(classId)` | Resolve `LoadAsset(path)` and cache `texture` on the entry |

---

## Example

```lua
local Sprites = Mariana.Sprites

-- Mod packaged its icons at /Game/Mods/MyMod/Icons/...
Sprites.Register("glow_ore",
    Sprites.ModAssetPath("MyMod", "Icons/GlowOre"))

-- Later, e.g. in an Options panel icon callback:
local tex = Sprites.GetTexture("glow_ore")
if tex then
    -- use tex as UMG image
end
```

---

## Packaging icons

For a mod to ship custom icons:

1. Build a UE5 project, put your `.png` icons in `/Content/Mods/<YourMod>/Icons/`.
2. Cook your content into a `.pak` next to the mod's `Scripts/`.
3. Use UE4SS's pak loading (see UE4SS docs) so the cooked assets become
   visible at the `/Game/Mods/<YourMod>/Icons/...` content path.
4. Reference them from `Sprites.Register` via `Sprites.ModAssetPath`.

This requires the cooked-pak workflow; without it, your `Sprites.Register`
calls will queue entries but `LoadAsset` will return nil for them.
