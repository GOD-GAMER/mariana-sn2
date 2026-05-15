# Contributing to Mariana

Thanks for thinking about contributing! Mariana is an early community project
for Subnautica 2 mod authors, and there is plenty of room for both code and
documentation contributions.

---

## Ways to help

| You want to… | Do this |
| --- | --- |
| Report a bug | Open an issue with steps to reproduce + the relevant `UE4SS.log` excerpt |
| Suggest an API addition | Open an issue tagged `enhancement` describing the use case |
| Fix a bug | Open a PR — small fixes can skip the issue step |
| Add a new API module | **Open an issue first** so we can align on scope before you write code |
| Improve a docs page | Just open a PR; docs PRs are very welcome |
| Add a sample mod under [examples/](examples/) | Open a PR; one mod per folder, each with its own README |
| Update the SN2 class catalogue ([docs/reference/sn2-classes.md](docs/reference/sn2-classes.md)) | PR with the build number you verified against |

---

## Development setup

1. Clone this repository.
2. Install **UE4SS** (experimental-latest build) into your Subnautica 2
   `Binaries/Win64/` folder. See [docs/installation.md](docs/installation.md).
3. Symlink (or copy) [Subnautica2/Binaries/Win64/Mods/Mariana](Subnautica2/Binaries/Win64/Mods/Mariana)
   into the game's `Mods/` folder so your edits run live.
4. *(Optional)* Install **.NET 8 SDK** if you want to run
   [Mariana.Tools](Mariana/) — only needed when regenerating SDK stubs.
5. *(Optional)* Install **CMake 3.22+** and **Visual Studio 2022** if you want
   to build [MarianaCPP](MarianaCPP/) — only needed if you're touching the
   native companion mod.

---

## Coding standards

### Lua

- **One module per file**, lowercase filename (`items.lua`, `crafting.lua`).
- Each public function annotated with **LuaLS / EmmyLua docstrings**:
  ```lua
  --- Brief one-liner.
  ---@param  classId string  Description
  ---@return UObject|nil
  function Items.Get(classId)
  ```
- Internal helpers prefixed with `_` (`_doRegister`, `_flushPendingInjects`).
- All UObject access wrapped in `Core.SafeCall` or local `pcall`. Mariana
  **never** crashes the mod loader.
- **No global pollution.** Modules end with `return M`. Only `main.lua`
  publishes the single `Mariana` global.
- Indent with 4 spaces. No tabs.

### C++ (MarianaCPP)

- Hooks register through `Mariana::SafeRegisterHook` so a missing UFunction
  logs and continues instead of crashing.
- One source file per subsystem (`PlayerHooks.cpp`, `ItemHooks.cpp`, …).
- UFunction path constants (`kPickupItem`, …) declared once at top of file
  so [tools/Watch-AndPatch.ps1](tools/Watch-AndPatch.ps1) can rewrite them.
- C++17. Match UE's surrounding style; no Hungarian, `PascalCase` for
  public symbols.

### Documentation

- One Markdown file per topic under [docs/](docs/), kebab-case filename.
- Cross-link generously — every page should be reachable from
  [README.md](README.md) in two clicks.
- Tables use the simple Markdown form (pipes), not HTML.
- API reference pages follow the template in
  [docs/api/core.md](docs/api/core.md).

---

## Commit & PR conventions

- **Conventional commit prefixes** are encouraged but not required:
  `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`.
- One logical change per PR. If a refactor is needed to enable a fix, split
  it into two PRs when practical.
- PR description should answer **why**, not just **what**. The diff already
  says what changed.
- If your change touches behaviour in-game, include a one-line test plan
  describing what you confirmed in the live game.

---

## Code of conduct

Be kind, be constructive, assume good faith. Disagreements happen — debate
the code, not the person. Maintainers reserve the right to lock or close
discussions that derail.

---

## Releasing

Maintainers cut releases by tagging `vX.Y.Z` on `main`; the
[`.github/workflows/sdk-gen.yml`](.github/workflows/sdk-gen.yml) workflow
takes care of regenerating SDK stubs, and Thunderstore picks up the tag via
[`manifest.json`](manifest.json).
