# In-game mod manager

Once Mariana is installed, it adds a **Mod Manager** subsystem that exposes a
runtime view of every mod in `Mods/`. Two surfaces:

1. The UE4SS floating console (F10 / `@`) — text commands.
2. SN2's native options menu — a "Mod Manager" tab with toggles.

## Console commands

| Command | What it does |
|---|---|
| `mariana_mods_list` | Print every detected mod with version, author, and pending state. |
| `mariana_mods_info <name>` | Detailed info for a single mod: description, deps, config path. |
| `mariana_mods_enable <name>` | Schedule this mod to enable on next launch. |
| `mariana_mods_disable <name>` | Schedule this mod to disable on next launch. |
| `mariana_mods_open_config <name>` | Print the absolute path to the mod's `config.json`. |
| `mariana_mods_refresh` | Re-scan `Mods/` (useful if you dropped one in mid-session). |
| `mariana_mods_open_app` | Launch the desktop app via the `mariana://` URL scheme. |

All commands are also listed by `mariana_help`.

## Options panel

Open SN2's options menu and look for the **Mod Manager** tab. You'll see:

- An **Open Mariana desktop app** entry — clicking it opens the app via the
  `mariana://` URL scheme.
- A **Curated mod channel** dropdown that lets the desktop app honour stable
  vs beta recommendations.
- One toggle per installed mod labelled `<name> v<version> (next launch)`.

> **Restart required.** UE4SS reads `ue4ss/Mods/mods.txt` once at process
> start, so enable/disable changes don't take effect until you relaunch the
> game. The panel writes a `mariana_modmanager.json` sidecar so the desktop
> app (or a startup hook) can apply pending changes before next launch.

## Discovery internals

Discovery is backed by a native helper, `MarianaCPP_ListMods()`, exposed from
`MarianaCPP/src/ModScanner.cpp`. It enumerates every subdirectory of
`Mods/` and returns each entry's name plus the path of its `manifest.json`,
which the Lua side parses for version/author/description.

If `MarianaCPP` isn't installed (it's an optional native companion), the
subsystem logs a warning and discovery returns an empty list.
