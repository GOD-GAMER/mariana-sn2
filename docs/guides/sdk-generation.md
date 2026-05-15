# Generating SDK stubs from UE4SS headers

Mariana ships with **best-guess class candidates** that fall back gracefully
when the real Subnautica 2 class names aren't known. To upgrade those
candidates into direct, single-class lookups, you need to run UE4SS's
**UHT header dumper** once, then post-process the output with the
companion `.NET 8` tool.

This page walks through the whole flow.

---

## What the dump produces

UE4SS's `GenerateUHTCompatibleHeaders()` Lua function generates `.h` files
covering **every UClass and UFunction in the loaded game build**. The dump
takes ~30 seconds and writes ~17,000 files to:

```
<game>\Binaries\Win64\ue4ss\UHTHeaderDump\
```

(Older UE4SS builds wrote to `UE4SS_Output/CXXHeaderDump/`. Mariana's
watcher handles both.)

---

## Two ways to trigger the dump

### Option A — bundled `MarianaDump` mod (recommended)

Mariana ships with a tiny mod whose only job is to call
`GenerateUHTCompatibleHeaders()` on the next game start.

1. Open `<game>\Binaries\Win64\ue4ss\Mods\mods.txt`.
2. Find the line `MarianaDump : 0` and change it to `MarianaDump : 1`.
3. Launch the game, load any save. UHT dump fires once on the first
   `InitGameStatePostHook` after launch.
4. After it completes you'll see:
   ```
   [Lua] [MarianaDump] Done! Headers written to UE4SS_Output/CXXHeaderDump/
   ```
5. Set it back to `MarianaDump : 0` so it doesn't re-dump every level
   load.

### Option B — runtime console command

If you don't want to relaunch the game:

1. Type into the UE4SS GUI Console tab (the Lua REPL):
   ```lua
   mariana_dump_enable
   ```
2. Restart the game. The dump runs once on the next `InitGameState`,
   then auto-clears the flag.

---

## Processing the dump

The [`Mariana/`](../../Mariana/) folder is a small .NET 8 project that
parses the dumped headers and emits Lua + C++ stubs.

```powershell
cd "E:\app dev\new api"
dotnet run --project Mariana/Mariana.csproj -- `
    "E:\SteamLibrary\steamapps\common\Subnautica2\Subnautica2\Binaries\Win64\ue4ss\UHTHeaderDump" `
    "Subnautica2\Binaries\Win64\Mods\Mariana\Scripts\generated"
```

Output:

```
Scripts/generated/
├─ SN2Classes.lua      -- 17,677 entries
├─ SN2Functions.lua    -- 18,509 entries
└─ SN2HookStubs.cpp    -- ready-to-paste C++ hooks
```

These are git-ignored — regenerate them whenever the game updates.

---

## Auto-patching everything

The big-button workflow is [`tools/Watch-AndPatch.ps1`](../../tools/Watch-AndPatch.ps1).
Launch it before the game starts:

```powershell
powershell -ExecutionPolicy Bypass `
    -File "tools\Watch-AndPatch.ps1" `
    -GameWin64 "E:\SteamLibrary\steamapps\common\Subnautica2\Subnautica2\Binaries\Win64"
```

The watcher:

1. Polls `<GameWin64>\ue4ss\UHTHeaderDump\` until it appears.
2. Waits 3 seconds for writes to settle.
3. Runs `dotnet run --project Mariana/Mariana.csproj` against the dump.
4. Reads the resulting `SN2Classes.lua` + `SN2Functions.lua` into a map.
5. For each Mariana subsystem with a `_dbCandidates` array, finds the
   best matching class name (wildcard-based) and rewrites the leading
   entry.
6. For each `MarianaCPP` hook constant, finds the matching UFunction
   path and rewrites it.

Output is colour-coded; green `[patch]` lines mean an array/constant
was updated. `[skip]` means no match was found and the original
candidate list was kept.

---

## When to regenerate

| Trigger | Why |
| --- | --- |
| Game updates (new patch / build) | Class layouts can shift; candidates may rename |
| New Mariana subsystem added | Its `_dbCandidates` array won't have ever been auto-patched |
| You see runtime warnings about UFunction paths not found | The recorded path is stale; a fresh dump may have the new name |

The CI workflow [`.github/workflows/sdk-gen.yml`](../../.github/workflows/sdk-gen.yml)
exists to keep the **build-attached generated stubs** up to date — but the
runtime dump has to come from someone running the game.

---

## Troubleshooting

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| `[MarianaDump] Loaded - will dump headers when game state initialises` but no dump appears | You're at the main menu; `InitGameState` only fires when a *level* loads | Click *New Game* or *Load Game* |
| Watcher prints "FindAllOf returned 0 instances" | UE4SS hasn't finished its second-pass scan | Wait for the green "PS scan successful" line in `UE4SS.log` first |
| Dump completes but watcher says "no matching class in headers" | `_dbCandidates` patterns are wrong for the subsystem | Either tweak the patterns in `Watch-AndPatch.ps1` or update the Lua module's array manually; see [docs/reference/sn2-classes.md](../reference/sn2-classes.md) |
