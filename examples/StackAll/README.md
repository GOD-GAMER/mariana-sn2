# StackAll — Mariana sample mod

A small UE4SS Lua mod that demonstrates the [Mariana](../../README.md) modding
API by lifting Subnautica 2's inventory slot limit on every container.

## What it does
* Iterates every live `UUWEInventoryComponent` instance on map load.
* Sets `MaxItems = 999`, `AllowAddingAnyItems = true`,
  `bInventoryCanOverflow = true` on each.
* Re-scans whenever a new map streams in or a new container is used,
  so freshly-built lockers and dropped backpacks are picked up too.

This effectively gives every container — player inventory, wall lockers,
chests, vehicle storage, base storage — room for hundreds of items of any
type. SN2's UWE inventory system has no per-item `MaxStackSize` property;
stack capacity is enforced by the container's `MaxItems`, which is what
StackAll raises.

## Console commands
| Command            | Effect                                         |
| ------------------ | ---------------------------------------------- |
| `stackall_refresh` | Re-scan and boost every inventory immediately. |
| `stackall_status`  | Print stats: how many inventories were boosted |

## Install
1. Copy this folder into `<game>/Binaries/Win64/ue4ss/Mods/`.
2. Add `StackAll : 1` to `<game>/Binaries/Win64/ue4ss/Mods/mods.txt`
   *below* the `Mariana : 1` line (it depends on the Mariana API).
3. Launch the game.

## Mariana APIs demonstrated
* `Mariana.Core.FindAll` — locate every live instance of a class
* `Mariana.Core.SafeCall` / `Core.RunOnGameThread` — defensive execution
* `Mariana.Events.On` (`OnGameStart`, `OnMapLoaded`) — lifecycle hooks
* `Mariana.Events.HookUFunction` — react to engine UFunction calls
* `Mariana.Console.Register` — expose runtime commands
