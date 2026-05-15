// ============================================================
//  MarianaCPP — hooks/SaveHooks.cpp
//
//  Native hooks for save / load lifecycle events.
//
//  UE5 save patterns vary: SN2 may use a custom GameSaveSubsystem,
//  UGameplayStatics::SaveGameToSlot, or an async save queue.
//  Update path constants after SDK dump reveals the actual class.
// ============================================================

#include "../MarianaAPI.h"

static constexpr const wchar_t* kSaveGame     = STR("/Script/Subnautica2.SN2SaveManager.SaveGame");
static constexpr const wchar_t* kLoadGame     = STR("/Script/Subnautica2.SN2SaveManager.LoadGame");
static constexpr const wchar_t* kDeleteSave   = STR("/Script/Subnautica2.SN2SaveManager.DeleteSave");

// Alternate paths targeting UE's built-in system — tried if the SN2 manager
// path above fails (SafeRegisterHook catches the exception).
static constexpr const wchar_t* kSaveGameAlt  = STR("/Script/Engine.GameplayStatics.SaveGameToSlot");
static constexpr const wchar_t* kLoadGameAlt  = STR("/Script/Engine.GameplayStatics.LoadGameFromSlot");

void RegisterSaveHooks()
{
    // SaveGame pre-hook — fires before data is flushed to disk.
    // Mods can use this to ensure any late data writes are complete.
    Mariana::SafeRegisterHook(
        kSaveGame,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"SaveHooks: SaveGame pre");
        },
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"SaveHooks: SaveGame post — slot written");
        });

    // LoadGame post-hook — fires after the save slot has been deserialised.
    Mariana::SafeRegisterHook(
        kLoadGame,
        nullptr,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"SaveHooks: LoadGame post — world state restored");
        });

    // DeleteSave — notify mods so they can clean up their sidecar files.
    Mariana::SafeRegisterHook(
        kDeleteSave,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"SaveHooks: DeleteSave pre");
        },
        nullptr);

    // Fallback: UE built-in save functions (in case SN2 delegates to them).
    Mariana::SafeRegisterHook(kSaveGameAlt,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"SaveHooks: SaveGameToSlot pre (fallback)");
        },
        nullptr);

    Mariana::SafeRegisterHook(kLoadGameAlt,
        nullptr,
        [](UObject* Context, UFunction* Function, void* Parms) {
            Mariana::Log(L"SaveHooks: LoadGameFromSlot post (fallback)");
        });

    Mariana::Log(L"SaveHooks: registration complete (paths are SDK-guesses until dump confirms them).");
}
