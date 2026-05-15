// ============================================================
//  MarianaCPP — MarianaAPI.h
//
//  Thin helper layer over UE4SS APIs that mirrors Mariana's
//  Lua ergonomics in C++.  Include this in any hook .cpp file.
// ============================================================

#pragma once

#include <DynamicOutput/DynamicOutput.hpp>
#include <Unreal/UObjectGlobals.hpp>
#include <Unreal/UObject.hpp>
#include <Unreal/UClass.hpp>
#include <Unreal/AActor.hpp>
#include <Unreal/UFunction.hpp>
#include <Unreal/FString.hpp>

using namespace RC;
using namespace RC::Unreal;

namespace Mariana
{
    // ---- Logging -------------------------------------------

    inline void Log(std::wstring_view msg)
    {
        Output::send<LogLevel::Verbose>(std::format(L"[MarianaCPP] {}\n", msg));
    }

    inline void Warn(std::wstring_view msg)
    {
        Output::send<LogLevel::Warning>(std::format(L"[MarianaCPP] WARN {}\n", msg));
    }

    inline void Error(std::wstring_view msg)
    {
        Output::send<LogLevel::Error>(std::format(L"[MarianaCPP] ERROR {}\n", msg));
    }

    // ---- UObject helpers -----------------------------------

    /// Find the first live instance of a class by short name.
    inline UObject* FindFirst(const wchar_t* shortName)
    {
        UObject* result = nullptr;
        UObjectGlobals::ForEachUObject([&](UObject* obj, ...) -> LoopAction {
            if (obj && obj->GetClass() &&
                obj->GetClass()->GetName() == FName(shortName))
            {
                result = obj;
                return LoopAction::Break;
            }
            return LoopAction::Continue;
        });
        return result;
    }

    /// Safe property getter — returns false if the property doesn't exist.
    template<typename T>
    inline bool GetProperty(UObject* obj, const wchar_t* propName, T& out)
    {
        if (!obj) return false;
        auto* prop = obj->GetPropertyByNameInChain(propName);
        if (!prop) return false;
        out = *prop->ContainerPtrToValuePtr<T>(obj);
        return true;
    }

    // ---- Hook helpers --------------------------------------

    /// Wrapper around UE4SS RegisterHook that logs on failure.
    inline void SafeRegisterHook(
        const wchar_t*                                                      funcPath,
        std::function<void(UObject*, UFunction*, void*)> preCallback,
        std::function<void(UObject*, UFunction*, void*)> postCallback = nullptr)
    {
        try
        {
            RegisterHook(funcPath, preCallback, postCallback);
            Log(std::format(L"Hooked: {}", funcPath));
        }
        catch (const std::exception& ex)
        {
            Warn(std::format(L"Hook failed for {}: {}",
                 funcPath, std::wstring(ex.what(), ex.what() + strlen(ex.what()))));
        }
    }

} // namespace Mariana
