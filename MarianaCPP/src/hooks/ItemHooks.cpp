// ============================================================
//  MarianaCPP — hooks/ItemHooks.cpp
//
//  Native hooks for item pickup, craft, equip, and drop events.
//
//  Update the kXxx path constants after running
//  GenerateUHTCompatibleHeaders() and locating the inventory /
//  fabricator classes in the generated headers.
// ============================================================

#include "../MarianaAPI.h"

static constexpr const wchar_t* kPickupItem   = STR("/Script/Subnautica2.SN2InventoryComponent.PickupItem");
static constexpr const wchar_t* kDropItem     = STR("/Script/Subnautica2.SN2InventoryComponent.DropItem");
static constexpr const wchar_t* kCraftItem    = STR("/Script/Subnautica2.SN2Fabricator.CraftItem");
static constexpr const wchar_t* kEquipItem    = STR("/Script/Subnautica2.SN2EquipmentComponent.EquipItem");
static constexpr const wchar_t* kUnequipItem  = STR("/Script/Subnautica2.SN2EquipmentComponent.UnequipItem");

void RegisterItemHooks()
{
    // PickupItem — post-hook; item is now in the player's inventory.
    Mariana::SafeRegisterHook(
        kPickupItem,
        nullptr,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"ItemHooks: PickupItem post");
        });

    // DropItem — pre-hook; item still in inventory when this fires.
    Mariana::SafeRegisterHook(
        kDropItem,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"ItemHooks: DropItem pre");
        },
        nullptr);

    // CraftItem — post-hook; crafting has completed.
    Mariana::SafeRegisterHook(
        kCraftItem,
        nullptr,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"ItemHooks: CraftItem post");
        });

    // EquipItem — post-hook; item has been equipped.
    Mariana::SafeRegisterHook(
        kEquipItem,
        nullptr,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"ItemHooks: EquipItem post");
        });

    // UnequipItem — pre-hook; fires before the slot is cleared.
    Mariana::SafeRegisterHook(
        kUnequipItem,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"ItemHooks: UnequipItem pre");
        },
        nullptr);

    Mariana::Log(L"ItemHooks: registration complete (paths are SDK-guesses until dump confirms them).");
}
