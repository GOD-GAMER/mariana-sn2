// ============================================================
//  MarianaCPP — ModScanner.cpp
//
//  Lua-callable mod directory enumeration. UE4SS's Lua API
//  cannot list directories directly, so we expose a small C++
//  helper backed by std::filesystem.
//
//  Lua usage:
//      local list = MarianaCPP_ListMods()
//      for _, entry in ipairs(list) do
//          print(entry.name, entry.manifest_path)
//      end
// ============================================================

#include "ModScanner.h"
#include "MarianaAPI.h"

#include <LuaMadeSimple/LuaMadeSimple.hpp>
#include <UE4SSProgram.hpp>

#include <filesystem>
#include <string>

namespace fs = std::filesystem;

namespace
{
    // Resolve <Win64>/Mods/ relative to the running game executable.
    // UE4SS sets the working directory to Win64 when injected, but be
    // defensive and use the program's mods directory if available.
    fs::path ResolveModsDir()
    {
        try
        {
            auto& program = RC::UE4SSProgram::get_program();
            auto modsDir = program.get_mods_directory();
            if (!modsDir.empty() && fs::exists(modsDir))
            {
                return modsDir;
            }
        }
        catch (...)
        {
            // Fall through to cwd-based lookup.
        }

        std::error_code ec;
        auto cwd = fs::current_path(ec);
        if (ec) return fs::path{L"Mods"};
        return cwd / L"Mods";
    }

    int ListMods(const RC::LuaMadeSimple::Lua& lua)
    {
        lua.new_table();

        const auto modsDir = ResolveModsDir();
        std::error_code ec;

        if (!fs::exists(modsDir, ec) || !fs::is_directory(modsDir, ec))
        {
            Mariana::Warn(std::format(L"ModScanner: Mods/ not found at {}",
                modsDir.wstring()));
            return 1;
        }

        int index = 1;
        for (const auto& entry : fs::directory_iterator(modsDir, ec))
        {
            if (ec) break;
            if (!entry.is_directory(ec)) continue;

            const auto name = entry.path().filename().wstring();
            if (name.empty() || name[0] == L'.') continue;  // skip .trash etc.

            const auto manifestPath = entry.path() / L"manifest.json";
            const bool hasManifest = fs::exists(manifestPath, ec);

            lua.push_integer(index++);
            lua.new_table();
            {
                lua.push_string("name");
                lua.push_string(std::string{name.begin(), name.end()}.c_str());
                lua.set_table();

                lua.push_string("manifest_path");
                if (hasManifest)
                {
                    const auto mp = manifestPath.string();
                    lua.push_string(mp.c_str());
                }
                else
                {
                    lua.push_nil();
                }
                lua.set_table();

                lua.push_string("path");
                const auto p = entry.path().string();
                lua.push_string(p.c_str());
                lua.set_table();
            }
            lua.set_table();
        }

        return 1;
    }
}

void RegisterModScanner()
{
    try
    {
        auto& lua = RC::UE4SSProgram::get_program().get_lua();
        lua.register_function("MarianaCPP_ListMods", ListMods);
        Mariana::Log(L"ModScanner: MarianaCPP_ListMods() registered.");
    }
    catch (const std::exception& ex)
    {
        Mariana::Warn(std::format(L"ModScanner: registration failed: {}",
            std::wstring(ex.what(), ex.what() + strlen(ex.what()))));
    }
}
