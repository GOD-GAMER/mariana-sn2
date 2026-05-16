# Changelog

All notable changes to this project will be documented in this file.
The format is loosely based on [Keep a Changelog](https://keepachangelog.com),
and this project adheres to [Semantic Versioning](https://semver.org).

## [Unreleased]

### Added — Mariana Mod Manager
- `api/modmanager.lua` — in-game mod manager subsystem with console commands
  (`mariana_mods_list`, `mariana_mods_enable`, …) and an Options panel that
  lists every installed mod with a "next-launch" toggle.
- `MarianaCPP/src/ModScanner.{cpp,h}` — native helper exposing
  `MarianaCPP_ListMods()` so Lua can enumerate `Mods/` without UE4SS dir APIs.
- `app/` — Electron + React desktop mod manager. Auto-detects SN2 via Steam,
  one-click installs from Thunderstore, shows updates, manages enable state,
  and scaffolds new mods.
- `app/cli/` — `mariana` CLI (`new-mod`, `doctor`) with three templates
  (`basic`, `item`, `options-panel`).
- `registry/mods-registry.json` — curated list of recommended mods rendered
  on the app's Discover page, validated by a Zod schema in CI.
- `docs/mod-manager/*` — install, browse, in-game, and registry-schema docs.
- `.github/workflows/{app-build,registry-validate}.yml` — CI for the app and
  curated registry.

## [1.1.0] — 2026-05-15

### Added
- Phase 4 extended-API modules: `Mariana.Biome`, `Mariana.Sound`,
  `Mariana.Creature`, `Mariana.Options`, `Mariana.SaveData`.
- Phase 5 packaging: Thunderstore [`manifest.json`](manifest.json),
  GitHub Actions [`.github/workflows/sdk-gen.yml`](.github/workflows/sdk-gen.yml)
  for SDK regeneration, LDoc config at [`ldoc.ld`](ldoc.ld),
  unit-test runner at [`tests/run_tests.lua`](tests/run_tests.lua).
- Watch-and-patch tooling at [`tools/Watch-AndPatch.ps1`](tools/Watch-AndPatch.ps1)
  that detects new UHT dumps and rewrites the candidate class lists
  automatically.
- One-shot SDK-dump mod (`MarianaDump`) and developer console command
  `mariana_dump_enable` to trigger the dump on next game start.
- Sample mod [`examples/StackAll`](examples/StackAll/) — bumps every
  inventory's `MaxItems` to 99, hooks `IsFull` / `HasSpaceForItems` /
  `CanAddItemToInventory`, and proves the framework works end-to-end in
  the live game. Hotkeys F6/F7/F8 toggle, status, refresh.
- Full documentation tree under [`docs/`](docs/) with 30+ pages covering
  installation, every API module, guides, and reference material.
- [`CREDITS.md`](CREDITS.md) including upstream credits and an explicit
  AI-assistance disclosure.

### Changed
- Updated UE4SS engine override to `5.6` after confirming Subnautica 2's
  Sentry crash report identifies the engine as **UE 5.6.1-113109**.
- `items.lua` and `crafting.lua` candidate class lists rewritten to real
  SN2 names discovered in the UHT dump (`SN2InventoryActor`, `SN2Fabricator`,
  …) instead of pre-dump guesses.
- `main.lua` BeginPlay hook unwraps newer UE4SS `RemoteUnrealParam`
  arguments via `:get()` so it no longer errors per-actor on UE 5.6.

### Fixed
- Crash on level load caused by mismatched engine version (was set to 5.5,
  real game is 5.6).
- Silent skip in Watch-AndPatch when the dump directory moved from
  `UE4SS_Output/CXXHeaderDump` to `ue4ss/UHTHeaderDump` in the experimental
  UE4SS build.

## [1.0.0] — 2026-05-14

### Added
- Phase 1 foundation: `Mariana.Core`, `Items`, `Crafting`, `Language`,
  `Sprites`, `Prefabs`, `Events`, `Console`, `Config` Lua modules.
- Bootstrap `main.lua` that wires UE4SS lifecycle hooks (`InitGameState`,
  `LoadMap`, `BeginPlay`, `ProcessConsoleExec`) into a unified Mariana
  event bus.
- C++ companion mod ([`MarianaCPP/`](MarianaCPP/)) scaffold with
  `PlayerHooks.cpp`, `ItemHooks.cpp`, `SaveHooks.cpp`.
- .NET 8 [`Mariana/`](Mariana/) tool that reads UE4SS's UHT header dump
  and emits `SN2Classes.lua`, `SN2Functions.lua`, `SN2HookStubs.cpp`.
- Initial [`ROADMAP.md`](ROADMAP.md), [`README.md`](README.md),
  GPL-3.0-or-later [`LICENSE`](LICENSE).
