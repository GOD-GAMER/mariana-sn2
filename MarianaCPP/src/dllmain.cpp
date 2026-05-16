// ============================================================
//  MarianaCPP — dllmain.cpp
//  UE4SS C++ companion mod for the Mariana Lua API.
//
//  This module provides native hooks that complement the Lua
//  layer for performance-critical or low-level operations.
//
//  Build requirements:
//    - UE4SS C++ API (RE-UE4SS repository)
//    - C++23 capable MSVC toolset (VS 2022 17.13+)
//    - CMake 3.22+
// ============================================================

#include <Mod/CppUserModBase.hpp>
#include "MarianaAPI.h"

// ---- Forward declarations ----------------------------------
void RegisterPlayerHooks();
void RegisterItemHooks();
void RegisterSaveHooks();
void RegisterModScanner();

// ============================================================
//  MarianaCPP mod class
// ============================================================

class MarianaCPP : public CppUserModBase
{
public:
    MarianaCPP() : CppUserModBase()
    {
        ModName        = STR("MarianaCPP");
        ModVersion     = STR("1.0.0");
        ModDescription = STR("Mariana API — native C++ companion for Subnautica 2 modding");
        ModAuthors     = STR("Mariana Contributors");
    }

    ~MarianaCPP() override = default;

    // ---- Lifecycle callbacks --------------------------------

    // Called once UE4SS and Unreal Engine objects are fully initialised.
    // Safe to call any UObjectGlobals / UClass / UFunction APIs here.
    auto on_unreal_init() -> void override
    {
        Mariana::Log(L"on_unreal_init — wiring hooks");

        RegisterPlayerHooks();
        RegisterItemHooks();
        RegisterSaveHooks();
        RegisterModScanner();

        Mariana::Log(L"all hooks registered");
    }

    // Called every game tick — keep this lean.
    auto on_update() -> void override {}

    // Called when the mod is unloaded.
    auto on_uninstall() -> void override
    {
        Mariana::Log(L"uninstalled");
    }
};

// ============================================================
//  UE4SS DLL export symbols
// ============================================================

#define MARIANA_CPP_API __declspec(dllexport)

extern "C"
{
    MARIANA_CPP_API RC::CppUserModBase* start_mod()
    {
        return new MarianaCPP();
    }

    MARIANA_CPP_API void uninstall_mod(RC::CppUserModBase* mod)
    {
        delete mod;
    }
}
