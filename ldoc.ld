-- LDoc configuration for Mariana API documentation
-- Run: ldoc -c ldoc.ld .

project      = "Mariana"
title        = "Mariana — Subnautica 2 Modding API"
description  = "Comprehensive Lua + C++ modding framework for Subnautica 2 (UE5 / UE4SS v3)"
format       = "markdown"
output       = "docs"
dir          = "docs/api"
style        = "!fixed"
template     = "!fixed"

-- Source files to document.
file = {
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/core.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/language.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/items.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/crafting.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/sprites.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/prefabs.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/events.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/console.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/config.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/biome.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/sound.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/creature.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/options.lua",
    "Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/api/savedata.lua",
}

-- Map module file names to friendly display names.
new_type("subsystem", "Subsystems", true)

-- GitHub Pages base URL (update when the repo is public).
-- base_url = "https://your-org.github.io/mariana/"
