// ============================================================
//  MarianaCPP — hooks/PlayerHooks.cpp
//
//  Native hooks for the player character.
//
//  Guessed UFunction paths are based on SN1 class names + UE5
//  conventions.  After running GenerateUHTCompatibleHeaders() in
//  the UE4SS console, confirm/replace the paths below with the
//  names found in <Win64>/UE4SS_Output/CXXHeaderDump/.
// ============================================================

#include "../MarianaAPI.h"

// Candidate paths — update leading entries after SDK dump.
static constexpr const wchar_t* kTakeDamage  = STR("/Script/Subnautica2.SN2Character.TakeDamage");
static constexpr const wchar_t* kOnDeath     = STR("/Script/Subnautica2.SN2Character.OnDeath");
static constexpr const wchar_t* kOnInteract  = STR("/Script/Subnautica2.SN2Character.OnInteract");
static constexpr const wchar_t* kGetInventory= STR("/Script/Subnautica2.SN2Character.GetInventory");

void RegisterPlayerHooks()
{
    // TakeDamage — pre-hook fires before damage is applied so mods can
    // read or clamp the incoming value via Parms once SDK structs are known.
    Mariana::SafeRegisterHook(
        kTakeDamage,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"PlayerHooks: TakeDamage pre");
        },
        nullptr);

    // OnDeath — post-hook; the character is already dead when this fires.
    Mariana::SafeRegisterHook(
        kOnDeath,
        nullptr,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"PlayerHooks: OnDeath post");
        });

    // OnInteract — pre-hook lets mods intercept or extend interaction logic.
    Mariana::SafeRegisterHook(
        kOnInteract,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"PlayerHooks: OnInteract pre");
        },
        nullptr);

    // GetInventory — post-hook; cache the inventory UObject for quick access.
    Mariana::SafeRegisterHook(
        kGetInventory,
        nullptr,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"PlayerHooks: GetInventory post");
        });

    Mariana::Log(L"PlayerHooks: registration complete (paths are SDK-guesses until dump confirms them).");
}
