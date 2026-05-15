# SN2 class catalogue

A curated list of the Subnautica 2 UClasses Mariana cares about, extracted
from the live game's UHT header dump (UE4SS experimental-latest, May 2026
release, CL-113109 / UE 5.6.1).

This is a **living document**. Re-run the SDK dump when the game updates
and update this file with anything that changed.

---

## Item / inventory

| Class | Module | What it is |
| --- | --- | --- |
| `SN2BaseItem` | `/Game/Subnautica2/Public/` | Item actor base, inherits `AUWEBaseItem` |
| `SN2PickupItem` | `/Game/Subnautica2/Public/` | Pickupable variant of `SN2BaseItem` |
| `SN2InventoryActor` | `/Game/Subnautica2/Public/` | The actor in the world that owns an inventory |
| `SN2InventoryViewModel` | `/Game/Subnautica2/Public/` | UMG view model — has `InventorySize`, `Columns`, `ItemViewModels` |
| `SN2InventoryItemViewModel` | `/Game/Subnautica2/Public/` | Per-item UMG view model — has `StackSize`, `ItemName`, `Thumbnail` |
| `SN2InventoryScreenViewModel` | `/Game/Subnautica2/Public/` | Top-level inventory screen UMG; references InventoryComponent + ToolbarComponent |
| `SN2EquippedItemsViewModel` | `/Game/Subnautica2/Public/` | View model for currently-equipped items |
| `UWEBaseItem` | `/Game/UWEInventory/Public/` | Parent of `SN2BaseItem` — has `ItemType`, `OnPostPickupItem` |
| `UWEInventoryComponent` | `/Game/UWEInventory/Public/` | The actual storage component — `MaxItems`, `Columns`, `AllowAddingAnyItems`, `bInventoryCanOverflow` |
| `UWEInventorySubsystem` | `/Game/UWEInventory/Public/` | World subsystem managing all inventories; has `IsInventoryFull`, `CanAddItemToInventory`, `GetMaxItemsForInventory` |
| `UWEInventoryStorage` | `/Game/UWEInventory/Public/` | Storage actor for lockers — owns `StorageContainers[]` |
| `UUWEItemType` | `/Game/UWEInventory/Public/` | DataAsset describing an item type (texture, gameplay abilities, drop tags) |
| `FUWEInventoryItem` | `/Game/UWEInventory/Public/` | The per-slot struct: `{ InventoryId, ItemId, ItemType, Count, Attributes }` |
| `FUWEInventoryStorageContainer` | `/Game/UWEInventory/Public/` | Inner container struct inside `UWEInventoryStorage` |

**Key UFunctions** (all `/Script/UWEInventory.UWEInventoryComponent:Foo`):

- `AddItemTypeToInventory(ItemType, Quantity)` → bool
- `AddItemByTypeToInventory(InventoryId, ItemType, Count)`
- `AddAsMuchAsPossibleToInventory(ItemType, Quantity)` → int32
- `RemoveItemByType(ItemType, Count)` → bool
- `RemoveAll()`
- `PickupItemAndGetID(Actor, OutId, bCanOverflow)` → bool
- `MoveItemBetweenInventories(ItemId, FromId, ToId)`
- `IsFull()` → bool  *(StackAll hooks this to return false)*
- `IsEmpty()` → bool
- `HasSpaceForItems(Items)` → bool  *(StackAll hooks this)*
- `CanPickupItemTypeWithQuantity(ItemType, OutReason, Quantity)` → bool
- `CanDropItem(ItemId, OutReason, FromInventory)` → bool
- `NumItems()` → int32

---

## Crafting / fabrication

| Class | What it is |
| --- | --- |
| `SN2Fabricator` | The fabricator actor / Blueprint root |
| `SN2CraftingMenu` | The craft menu UI |
| `SN2CraftingStatics` | Static library with helper UFunctions |
| `SN2VehicleCrafter` | The mobile vehicle bay |
| `SN2RecipeViewModel` | Per-recipe view model (UMG) |
| `SN2RecipesListViewModel` | The full recipe list view model |
| `SN2CraftingCategoryContainer` | A folder/tab in the craft menu |
| `SN2CraftingCategoryItem` | An entry inside a category |
| `SN2PinnedRecipesViewModel` | Player's pinned recipes |
| `SN2ProcessorStationRecipeSelection` | Mode selection on craft stations |
| `SN2FabricationPreviewMesh` | The translucent ghost mesh during fabrication |

---

## Save / load

| Class | What it is |
| --- | --- |
| `SN2SaveGameConversionSubsystem` | Handles save format migration on load |
| `SN2SaveGameConverter` | Per-record converter pieces |
| `SN2BaseCharacterSaveData` | Per-character save struct |
| `SN2GameTimeSaveInfoViewModel` | Game-time view model for save thumbnails |
| `SN2PlayersCustomSaveInfo` | Multiplayer slot data |
| `SN2PlayersSaveInfoViewModel` | View model for player slot |
| `UUWESaveHandle` | Generic save-data handle |
| `UUWESaveComponent` | Component attached to saveable actors |
| `IUWESaveCallbacks` | Save lifecycle interface |

UFunction hooks Mariana attempts on startup (best-guess until SDK
confirms):

- `/Script/Subnautica2.SN2SaveManager.SaveGame`
- `/Script/Subnautica2.SN2SaveManager.LoadGame`
- `/Script/Engine.GameplayStatics.SaveGameToSlot` *(fallback)*
- `/Script/Engine.GameplayStatics.LoadGameFromSlot` *(fallback)*

---

## Audio

| Class | What it is |
| --- | --- |
| `SN2AudioMixEffectsSubsystem` | High-level audio mixer subsystem |
| `SN2AudioSettings` | DataAsset with audio defaults |
| `SN2ActiveBaseModuleSound` | Per-base-module ambient audio handler |
| `SN2SettingValueDiscreteDynamic_AudioOutputDevice` | Audio output device selector |

(SN2 uses FMOD Studio under the hood; the bank/event APIs live in FMOD's
own UFunctions, not these classes.)

---

## Options / UI

| Class | What it is |
| --- | --- |
| `SN2OptionsPanel` | The settings UI panel (confirmed via runtime log: `Options: using UI 'SN2OptionsPanel'`) |
| `SN2RichTextBlockItemTypeDecorator` | Inline item-name rendering in rich-text |
| `ESN2*` (enum-prefix) | Various UENUMs — see the dump for the full set |

---

## Total counts (from the May 2026 dump)

- **393 packages** (game + engine + plugins)
- **17,677 UClasses**
- **18,509 UFunctions**
- **451 SN2-prefixed classes** in the `Subnautica2` package

---

## How to regenerate this page

1. Run a fresh SDK dump (see [guides/sdk-generation.md](../guides/sdk-generation.md)).
2. Open `Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/generated/SN2Classes.lua`.
3. Search for the prefix of interest:
   ```powershell
   Select-String -Path SN2Classes.lua -Pattern '^SN2Classes\.SN2[A-Z]' | Select-Object -First 200
   ```
4. Update the tables above with new / renamed classes.
