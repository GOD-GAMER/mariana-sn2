# Install the Mariana Mod Manager

## Download

Grab the latest installer from the
[GitHub Releases](https://github.com/god-gamer/mariana-sn2/releases) page.

Pick the asset that matches your situation:

- `Mariana-Mod-Manager-Setup-x.y.z.exe` — NSIS installer (recommended).
- `Mariana-Mod-Manager-x.y.z-portable.zip` — extract and run; no install.

> The app is Windows-only for now. SN2 + UE4SS are Windows-only too, so a
> Mac/Linux build wouldn't be able to actually launch the game anyway.

## First launch

1. The app tries to auto-detect your Subnautica 2 install by reading the Steam
   library folders on your machine. If it finds it, you'll see the install
   path in the bottom-right of the **Settings** screen.
2. If it can't find SN2, a banner asks you to pick the
   `Subnautica2/Binaries/Win64/` folder manually.
3. Once the install is set, head to **Discover** and one-click install any
   recommended mod. The first install also pulls in Mariana itself plus its
   dependencies (BepInEx, UE4SS, shimloader).
4. Launch SN2. Mods take effect on next game start.

## Updating the app

If you enabled **Settings → Check for app updates on launch**, the app uses
GitHub Releases to fetch updates in the background. Otherwise re-download
manually.

## Uninstall

Either remove the app via Windows **Add/Remove Programs**, or just delete the
portable folder. Your installed mods stay in the SN2 folder either way — the
app doesn't store any state inside the game install.
