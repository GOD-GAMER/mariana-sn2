# Credits & Acknowledgements

Mariana stands on the work of several open-source projects and communities.
This page records who gets the credit.

---

## Project lead

**[@GOD-GAMER](https://github.com/GOD-GAMER)** — concept, scope, in-game
verification, repository ownership.

---

## AI assistance disclosure

> Most of the code, prose, and structure in this repository was produced
> with the help of **[Anthropic Claude](https://www.anthropic.com/claude)**
> (model: `claude-opus-4-7`) acting as a pair-programming assistant.
>
> The human author drove the goals, made every design decision, ran the
> game, captured the logs, and tested every change in a live Subnautica 2
> session. Claude wrote the code, generated the documentation, and helped
> diagnose runtime failures using the logs that the author provided back.
>
> No code in this repository was committed without being reviewed by the
> author. Every file is licensed GPL-3.0-or-later under the author's
> copyright.

If you are downstream from this work, you should still treat Mariana like
any other community-maintained project — review the code, test it, and
file issues for anything that surprises you.

---

## Upstream open-source projects

### [UE4SS / RE-UE4SS](https://github.com/UE4SS-RE/RE-UE4SS)
The Unreal Engine 4/5 scripting system this whole framework runs on top of.
Lua hooks, UObject lookups, AOB scanning, the C++ API surface, the in-game
GUI console — all of it comes from UE4SS. Mariana is essentially a curated,
Subnautica-specific API on top of UE4SS's primitives.

**License**: MIT. See <https://github.com/UE4SS-RE/RE-UE4SS/blob/main/LICENSE>.

### [Nautilus](https://github.com/SubnauticaModding/Nautilus)
The de-facto Subnautica 1 modding API. Mariana's surface area — `Items.Define`,
`Crafting.SetRecipe`, `Sprites.Register`, `Language.Set`, the events bus —
mirrors Nautilus's ergonomics on purpose so SN1 modders feel at home.

**License**: GPL-3.0. See <https://github.com/SubnauticaModding/Nautilus/blob/master/LICENSE>.

### [Subnautica 2](https://store.steampowered.com/app/2658280/Subnautica_2/)
Made by [Unknown Worlds Entertainment (UWE)](https://unknownworlds.com/).
Mariana is an *unofficial* community framework targeting the public release
build. Trademarks, asset names, and game code belong to UWE; this repository
contains none of UWE's code or assets — only stub identifiers extracted at
runtime via UE4SS's UHT dumper.

If UWE publishes an official modding SDK later, Mariana should be replaced
or rebased on it.

### [FMOD Studio](https://www.fmod.com/)
Subnautica 2's audio engine. The `Mariana.Sound` module wraps FMOD Studio
event-path / bank-file APIs that Subnautica exposes through Blueprints.

**FMOD License**: see <https://www.fmod.com/legal>. End-user mods using FMOD
are covered by the game's own FMOD license.

### [LDoc](https://github.com/lunarmodules/LDoc)
Used for autogenerating the API reference HTML site from inline Lua
docstrings.

**License**: MIT.

---

## Build tooling

- **[.NET 8](https://dotnet.microsoft.com/)** — Mariana.Tools header processor.
- **[PowerShell 5.1](https://learn.microsoft.com/powershell/)** — Watch-AndPatch.ps1 watcher.
- **[GitHub Actions](https://github.com/features/actions)** — CI for SDK regeneration.
- **[Thunderstore](https://thunderstore.io/)** / **[NexusMods](https://www.nexusmods.com/)** — distribution platforms targeted by `manifest.json`.

---

## Contributors

Open a PR adding yourself here when you contribute. See
[CONTRIBUTING.md](CONTRIBUTING.md) for the workflow.

<!-- ALL-CONTRIBUTORS-LIST:START -->
<!-- ALL-CONTRIBUTORS-LIST:END -->
