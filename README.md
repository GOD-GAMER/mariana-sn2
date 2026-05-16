# Mariana — Subnautica 2 Modding API

> A Lua + C++ modding framework for **Subnautica 2** built on top of
> [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS).
> Inspired by [Nautilus](https://github.com/SubnauticaModding/Nautilus) — the
> de-facto SN1 modding API — but designed from scratch for SN2's
> Unreal Engine 5 runtime.

[![License](https://img.shields.io/badge/license-GPL--3.0-blue.svg)](LICENSE)
[![Game](https://img.shields.io/badge/game-Subnautica%202-1f6feb.svg)](https://store.steampowered.com/app/2658280/Subnautica_2/)
[![Engine](https://img.shields.io/badge/engine-Unreal%205.6-313131.svg)](https://www.unrealengine.com/)
[![Powered by](https://img.shields.io/badge/powered%20by-UE4SS%20v3-success.svg)](https://github.com/UE4SS-RE/RE-UE4SS)
[![Status](https://img.shields.io/badge/status-tested%20in%20game-brightgreen.svg)](#status)

Mariana is a **modding framework and API layer** for **Subnautica 2** that makes
writing gameplay mods approachable without requiring deep knowledge of the
Unreal Engine 5 runtime. It bundles:

- **A high-level Lua API** — define items, recipes, biomes, sounds, creatures,
  options panels, save data, console commands, events, prefabs, sprites,
  localised strings — all from a single global `Mariana` table.
- **A native C++ companion** ([MarianaCPP](MarianaCPP/)) — handles the
  low-level `RegisterHook` calls and high-frequency interception points.
- **A .NET 8 developer tool** ([Mariana](Mariana/)) — parses UE4SS's UHT
  header dump and emits ready-to-include Lua/C++ stubs.
- **A toolchain** ([tools/](tools/)) — watch-and-patch script that wires
  freshly discovered SN2 class names into the API automatically.
- **A working sample mod** ([examples/StackAll](examples/StackAll/)) — proves
  the API end-to-end by raising every locker / inventory's slot capacity in
  the live game.
- **A one-click mod manager** ([app/](app/)) — Electron + React desktop app
  for browsing, installing, and managing mods, plus a `mariana new-mod`
  scaffolding CLI. See [docs/mod-manager/](docs/mod-manager/index.md).

---

## Documentation map

| Topic | Where |
| --- | --- |
| **Getting started in 5 minutes** | [docs/getting-started.md](docs/getting-started.md) |
| **Installing UE4SS + Mariana** | [docs/installation.md](docs/installation.md) |
| **How the pieces fit together** | [docs/architecture.md](docs/architecture.md) |
| **Lifecycle hooks & event order** | [docs/lifecycle.md](docs/lifecycle.md) |
| **All 14 API modules — full reference** | [docs/api/](docs/api/) |
| **Write your first mod** | [docs/guides/first-mod.md](docs/guides/first-mod.md) |
| **Generate SDK stubs from headers** | [docs/guides/sdk-generation.md](docs/guides/sdk-generation.md) |
| **Debugging mods with UE4SS** | [docs/guides/debugging.md](docs/guides/debugging.md) |
| **Cross-mod communication** | [docs/guides/cross-mod.md](docs/guides/cross-mod.md) |
| **Publishing to Thunderstore / Nexus** | [docs/guides/publishing.md](docs/guides/publishing.md) |
| **Mariana Mod Manager (desktop app)** | [docs/mod-manager/](docs/mod-manager/index.md) |
| **`mariana new-mod` CLI** | [docs/guides/scaffolding-cli.md](docs/guides/scaffolding-cli.md) |
| **Live SN2 class catalogue** | [docs/reference/sn2-classes.md](docs/reference/sn2-classes.md) |
| **Troubleshooting** | [docs/reference/troubleshooting.md](docs/reference/troubleshooting.md) |
| **FAQ** | [docs/reference/faq.md](docs/reference/faq.md) |
| **Roadmap** | [ROADMAP.md](ROADMAP.md) |
| **Contributing** | [CONTRIBUTING.md](CONTRIBUTING.md) |
| **Credits & AI disclosure** | [CREDITS.md](CREDITS.md) |
| **Changelog** | [CHANGELOG.md](CHANGELOG.md) |

---

## Quick-start

```lua
-- Mods/MyAwesomeMod/Scripts/main.lua

-- Wait for Mariana to publish its global, then build your mod.
RegisterInitGameStatePostHook(function()
    local Items    = Mariana.Items
    local Crafting = Mariana.Crafting
    local Language = Mariana.Language

    Language.Set("exotic_mineral",         "Exotic Mineral")
    Language.Set("exotic_mineral_Tooltip", "Glows faintly in the dark.")

    Items.Define("exotic_mineral",
                 Language.Get("exotic_mineral"),
                 Language.Get("exotic_mineral_Tooltip"))
         :WithStackSize(99)
         :InCategory("Materials")
         :Register()

    Crafting.SetRecipe("exotic_mineral", Crafting.Recipe({
        { classId = "titanium",  count = 2 },
        { classId = "quartz",    count = 1 },
    }))

    Mariana.Events.On("OnPlayerSpawn", function(ev)
        print("[MyAwesomeMod] welcome aboard, captain.")
    end)
end)
```

A walk-through of this snippet plus the supporting file layout is at
[docs/guides/first-mod.md](docs/guides/first-mod.md).

---

## API at a glance

| Module | What it does | Reference |
| --- | --- | --- |
| `Mariana.Core` | Logging, OOP factory, UObject lookups, game-thread dispatch | [docs/api/core.md](docs/api/core.md) |
| `Mariana.Items` | Item / TechType registry with a builder pattern | [docs/api/items.md](docs/api/items.md) |
| `Mariana.Crafting` | Recipes, fabricator tree tabs / nodes | [docs/api/crafting.md](docs/api/crafting.md) |
| `Mariana.Language` | Per-language string tables with FText fallback | [docs/api/language.md](docs/api/language.md) |
| `Mariana.Sprites` | Icon / texture registry, asset path helpers | [docs/api/sprites.md](docs/api/sprites.md) |
| `Mariana.Prefabs` | Spawn actors by Blueprint path, component helpers | [docs/api/prefabs.md](docs/api/prefabs.md) |
| `Mariana.Events` | Pub/sub event bus and UFunction → event bridge | [docs/api/events.md](docs/api/events.md) |
| `Mariana.Console` | Custom console commands routed via ProcessConsoleExec | [docs/api/console.md](docs/api/console.md) |
| `Mariana.Config` | JSON-backed persistent per-mod configuration | [docs/api/config.md](docs/api/config.md) |
| `Mariana.Biome` | Custom biomes (fog / lighting / music / spawns) | [docs/api/biome.md](docs/api/biome.md) |
| `Mariana.Sound` | FMOD bank + event registration and playback | [docs/api/sound.md](docs/api/sound.md) |
| `Mariana.Creature` | Custom creatures and spawn rules | [docs/api/creature.md](docs/api/creature.md) |
| `Mariana.Options` | In-game mod options panel (toggle / slider / dropdown / keybind) | [docs/api/options.md](docs/api/options.md) |
| `Mariana.SaveData` | Per-mod JSON sidecar tied to a save slot | [docs/api/savedata.md](docs/api/savedata.md) |

---

## Requirements

| Requirement | Notes |
| --- | --- |
| Subnautica 2 | Build ≥ CL-113109 (UE 5.6) |
| [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS/releases) | The `experimental-latest` build is required for UE 5.5/5.6 signatures. Drop into `<game>/Binaries/Win64/`. |
| .NET 8 SDK *(optional)* | Only needed if you want to regenerate SDK stubs locally. |
| VS 2022 + CMake 3.22 *(optional)* | Only needed if you want to build [MarianaCPP](MarianaCPP/). |

See [docs/installation.md](docs/installation.md) for the full UE4SS-settings,
mods.txt, and engine-version-override walkthrough.

---

## Repository layout

```
mariana-sn2/
├─ Subnautica2/Binaries/Win64/Mods/Mariana/Scripts/   ← THE LUA API (drop into game)
│  ├─ main.lua                  bootstrap + lifecycle hooks
│  ├─ api/                      14 subsystem modules
│  └─ generated/                SDK stubs (regenerated from UHT dump)
├─ MarianaCPP/                  native C++ companion mod (UE4SS C++ API)
├─ Mariana/                     .NET 8 UHT-header → Lua/C++ stub processor
├─ tools/                       Watch-AndPatch.ps1 — auto-patches Lua/C++ after dump
├─ examples/                    sample mods (StackAll, etc.)
├─ tests/                       Lua unit tests (run with `lua tests/run_tests.lua`)
├─ docs/                        all documentation lives here
├─ manifest.json                Thunderstore package metadata
├─ ldoc.ld                      LDoc config for autogenerated reference site
├─ README.md                    (this file)
├─ ROADMAP.md
├─ CHANGELOG.md
├─ CONTRIBUTING.md
├─ CREDITS.md                   acknowledgements + AI disclosure
└─ LICENSE                      GPL-3.0-or-later
```

---

## Status

| Phase | Status |
| --- | :---: |
| Phase 1 — Foundation (modules, bootstrap, C++ scaffold) | ✅ |
| Phase 2 — Symbol discovery (SDK dump → patch candidate lists) | ✅ |
| Phase 3 — Injection wired (multi-candidate lookups, deferred flush) | ✅ |
| Phase 4 — Extended API (biome, sound, creature, options, savedata) | ✅ |
| Phase 5 — Packaging (manifest, CI, LDoc, tests) | ✅ |
| Phase 6 — In-game verification (StackAll sample mod) | ✅ |

Full breakdown: [ROADMAP.md](ROADMAP.md). Changes are recorded in
[CHANGELOG.md](CHANGELOG.md).

---

## License & credits

Mariana is licensed under **GPL-3.0-or-later** — see [LICENSE](LICENSE).

Acknowledgements (UE4SS, Unknown Worlds, Nautilus prior art) and the **AI
disclosure** for this project are in [CREDITS.md](CREDITS.md).

---

## Issues, contributions, and contact

- **Bug reports & feature requests** → open an issue on this repo.
- **Pull requests** → see [CONTRIBUTING.md](CONTRIBUTING.md) for the workflow.
- **Mod showcase / questions** → start a Discussion on this repo.
