# Mariana ROADMAP

## Phase 1 — Foundation (complete)

- [x] Confirm SN2 engine: Unreal Engine 5 (CL-113109, build 34)
- [x] Select modding stack: UE4SS v3 (Lua + C++ API)
- [x] Create UE4SS-settings.ini and mods.txt
- [x] Bootstrap main.lua with lifecycle hooks
- [x] Implement Lua subsystems: core, language, items, crafting,
      sprites, prefabs, events, console, config
- [x] Scaffold C++ companion mod (MarianaCPP) with hook stubs
- [x] Create fully-annotated example mod (ExampleMarianaItem)
- [x] Create Mariana.Tools: .NET 8 UHT header processor

## Phase 2 — Symbol discovery (next step — requires running game)

Run `GenerateUHTCompatibleHeaders()` in-game and process with Mariana.Tools.

- [ ] Identify SN2 item/inventory DataAsset class names
- [ ] Identify SN2 crafting/fabricator class names
- [ ] Identify SN2 language/localisation subsystem
- [ ] Identify SN2 save/load subsystem class names
- [ ] Identify SN2 player character class and key UFunctions
  - TakeDamage, OnDeath, OnInteract, GetInventory
- [ ] Map SN2 world streaming / map loading hooks

> Once headers are dumped, replace the leading entries in `_dbCandidates`
> arrays in items.lua, crafting.lua, biome.lua, creature.lua, sound.lua,
> options.lua, savedata.lua, and the `kXxx` path constants in the three
> MarianaCPP hook files.

## Phase 3 — Wire injection points (complete)

All `-- TODO` and `// TODO` stubs replaced with multi-candidate, graceful
injection logic.  Paths are best-guess until Phase 2 confirms class names.

- [x] Items._flushPendingInjects   → multi-candidate SN2 item DB lookup
- [x] Crafting._flushPendingInjects → multi-candidate recipe DB + tree-node flush
- [x] Crafting._flushTreeNodes      → tab/craft-node injection into DB
- [x] Sprites._load                → real LoadAsset asset paths (existing)
- [x] Prefabs.Spawn                → SpawnActor via FindFirst("World")
- [x] PlayerHooks.cpp              → SafeRegisterHook with guessed UFunction paths
- [x] ItemHooks.cpp                → SafeRegisterHook (pickup, drop, craft, equip)
- [x] SaveHooks.cpp                → SafeRegisterHook + UE built-in fallback paths

## Phase 4 — Extended API surface (complete)

- [x] BiomeHandler   (`api/biome.lua`)    — builder, registry, deferred UE injection
- [x] SoundHandler   (`api/sound.lua`)    — FMOD bank/event registration and playback
- [x] CreatureHandler(`api/creature.lua`) — Blueprint creature registration + spawn rules
- [x] OptionsPanelHandler(`api/options.lua`) — Toggle / Slider / Dropdown / Keybind
- [x] SaveDataHandler(`api/savedata.lua`) — per-mod JSON sidecar save/load

All five modules are wired into `main.lua` (global `Mariana.*`) and their
`_flushPendingInjects()` calls are triggered from `RegisterInitGameStatePostHook`.

## Phase 5 — Packaging and distribution (complete)

- [x] Thunderstore/NexusMods package manifest (`manifest.json`)
- [x] CI: auto-generate SDK stubs on new SN2 builds (`.github/workflows/sdk-gen.yml`)
- [x] Automated Lua unit tests (`tests/run_tests.lua` — run with `lua tests/run_tests.lua`)
- [x] LDoc configuration (`ldoc.ld` — run with `ldoc -c ldoc.ld .`)
- [ ] API documentation site — deploy `docs/` to GitHub Pages after first LDoc run

## Phase 6 — Mod manager (in progress)

- [x] In-game subsystem (`api/modmanager.lua`) with console commands and
      Options panel
- [x] Native helper `MarianaCPP_ListMods()` for `Mods/` enumeration
- [x] Electron + React desktop app (`app/`) — Discover / Browse / Installed /
      Updates / Scaffold / Settings
- [x] Curated registry (`registry/mods-registry.json`) + Zod schema
- [x] `mariana new-mod` scaffolding CLI with three templates
- [x] CI: app build + registry validation
- [ ] Seed the curated registry with 5–10 vetted SN2 mods
- [ ] First Windows installer release on GitHub Releases
- [ ] Optional: code-sign the installer (EV cert)
