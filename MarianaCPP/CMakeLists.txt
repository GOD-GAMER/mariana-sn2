cmake_minimum_required(VERSION 3.22)

set(TARGET MarianaCPP)

# ---------------------------------------------------------------
#  MarianaCPP — UE4SS C++ companion mod for the Mariana API
#
#  This mod exposes additional native hooks to the Lua layer that
#  aren't easily achievable in pure Lua, such as:
#    • Low-level memory / offset patching
#    • FMOD audio hooks
#    • Performance-sensitive hot-path interceptors
# ---------------------------------------------------------------

add_library(${TARGET} SHARED
    src/dllmain.cpp
    src/ModScanner.cpp
    src/hooks/PlayerHooks.cpp
    src/hooks/ItemHooks.cpp
    src/hooks/SaveHooks.cpp
)

target_include_directories(${TARGET} PRIVATE
    src
)

target_link_libraries(${TARGET} PUBLIC UE4SS)

target_compile_features(${TARGET} PRIVATE cxx_std_23)

# Copy DLL to the game's mod directory after a successful build.
# Adjust the path to match your SN2 installation.
set(SN2_WIN64 "" CACHE PATH "Path to Subnautica2/Binaries/Win64")
if(SN2_WIN64)
    add_custom_command(TARGET ${TARGET} POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E make_directory
            "${SN2_WIN64}/Mods/${TARGET}/dlls"
        COMMAND ${CMAKE_COMMAND} -E copy
            "$<TARGET_FILE:${TARGET}>"
            "${SN2_WIN64}/Mods/${TARGET}/dlls/${TARGET}.dll"
        COMMENT "Deploying ${TARGET}.dll to SN2 mod directory"
    )
endif()
