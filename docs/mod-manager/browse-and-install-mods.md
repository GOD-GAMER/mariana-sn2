# Browsing and installing mods

The app gives you three ways to find mods:

1. **Discover** — hand-picked recommendations from the Mariana team. This is
   the default landing page and the easiest way to start.
2. **Browse** — every SN2 mod on Thunderstore, searchable.
3. **Updates** — a focused view of installed mods that have newer versions
   available on Thunderstore.

## One-click install

Click **Install** on any card. The app:

1. Resolves the mod's manifest from Thunderstore.
2. Downloads the package zip.
3. Walks its dependency tree (BepInEx, UE4SS, Mariana, shimloader as needed).
4. Unzips each into the right spot:
   - Mods go into `Subnautica2/Binaries/Win64/ue4ss/Mods/<ModName>/`.
   - Loader packages (BepInEx, UE4SS, shimloader) go into the game root.
5. Appends the mod to `ue4ss/Mods/mods.txt` with state `1` (enabled).

There's no "applying changes" step — the next time you launch the game, UE4SS
reads the updated `mods.txt` and loads your mods.

## Toggling and uninstalling

Open **Installed**. Each card has:

- An **Enabled** checkbox. Unchecking it sets the mod's `mods.txt` line to
  `0` so UE4SS skips it next launch.
- A **Settings (gear)** button that opens the mod's `config.json` in your
  default editor (creates the file if it doesn't exist yet).
- A **Folder** button that opens the mod's directory in Explorer.
- A **Trash** button. Uninstalling moves the folder into
  `ue4ss/Mods/.trash/<timestamp>-<name>/` rather than deleting outright,
  so you can recover a mod by moving it back.

## Updating

The **Updates** page diffs every installed `manifest.json` version against the
latest version on Thunderstore. Click **Update** on a row, or **Update all**
at the top.

Updates work by re-downloading and overwriting in place — your `config.json`
files are not touched.

## Where do the recommended mods come from?

The **Discover** list is loaded from
[`registry/mods-registry.json`](https://github.com/god-gamer/mariana-sn2/blob/main/registry/mods-registry.json)
on this repo. To suggest a mod for inclusion, see [registry-schema.md](registry-schema.md).
