# Mariana Mod Manager

The mod manager is split into two surfaces that complement each other:

| Surface | What it does | Where it lives |
|---|---|---|
| **Desktop app** | Browse and one-click install mods, manage updates, scaffold new mods. | A standalone Windows installer downloaded from GitHub Releases. |
| **In-game panel** | Toggle installed mods, run console commands, jump to the desktop app. | Built into Mariana itself — appears once Mariana is installed. |

The two surfaces share the same data: the desktop app writes into
`Subnautica2/Binaries/Win64/ue4ss/Mods/`, and the in-game panel reads the same
directory at startup via the native `MarianaCPP_ListMods()` helper.

## Quick links

- [Install the desktop app](install.md)
- [Browse and install mods](browse-and-install-mods.md)
- [Use the in-game panel](in-game-mod-manager.md)
- [Submit a mod to the curated registry](registry-schema.md)

## How it relates to r2modman / Thunderstore Mod Manager

The Mariana app coexists with [r2modman](https://thunderstore.io/c/subnautica2/p/ebkr/r2modman/)
and Thunderstore Mod Manager — it writes into the same Mods/ directory and
respects `mods.txt`, but it does **not** manipulate r2's profile data. If you
already use r2modman, both tools will see each other's installed mods.

## How it relates to Mariana itself

Mariana is the *runtime framework* — the Lua API every mod uses. The Mariana
Mod Manager is the *distribution layer* on top of it. You can use mods written
for Mariana without the desktop app (drop a mod folder into `ue4ss/Mods/` and
add it to `mods.txt`), and you can use the desktop app to install mods that
don't depend on Mariana. They're independent shipments.
