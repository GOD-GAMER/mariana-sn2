# Installation

This page walks through getting Mariana running inside a fresh Subnautica 2
install. The whole process takes about five minutes once you've downloaded
the files.

## Requirements

| Requirement | Minimum | Notes |
| --- | --- | --- |
| **Subnautica 2** | CL-113109, build 34 | Confirmed working on Steam build 13 (May 2026 release). |
| **UE4SS** | `experimental-latest` | The stable v3.0.1 release does **not** ship UE 5.5/5.6 AOB signatures, which Subnautica 2 needs. Always grab the experimental build. |
| **Windows** | 10 / 11 (64-bit) | UE4SS is Windows-only. |

> Subnautica 2's engine identifies itself in crash reports as
> `5.6.1-113109`. UE4SS needs to be told this explicitly — the
> [step-3 settings file](#3-configure-ue4ss-settingsini) does that.

---

## 1. Install UE4SS

1. Download **`UE4SS_v3.0.1-…-experimental-latest.zip`** from
   <https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/experimental-latest>.
2. Open the zip — it contains a `ue4ss/` folder and a `dwmapi.dll` at the
   top level.
3. Copy **both** of them into your Subnautica 2 install folder:
   ```
   <Steam>\steamapps\common\Subnautica2\Subnautica2\Binaries\Win64\
   ├─ Subnautica2-Win64-Shipping.exe   ← the game exe (already there)
   ├─ dwmapi.dll                        ← from the zip
   └─ ue4ss\
      ├─ UE4SS.dll
      ├─ UE4SS-settings.ini
      └─ Mods\
   ```

That's it for UE4SS itself. Launching the game now will show a popup if
it works, and the GUI debug console will float on screen.

---

## 2. Install Mariana

1. From this repository copy
   [`Subnautica2/Binaries/Win64/Mods/Mariana/`](../Subnautica2/Binaries/Win64/Mods/Mariana/)
   into your game's `ue4ss/Mods/` folder so you end up with:
   ```
   <game>\Binaries\Win64\ue4ss\Mods\Mariana\
   ├─ main.lua
   └─ api\…
   ```
2. Open `ue4ss/Mods/mods.txt` and add `Mariana : 1` to the list, **before**
   any mods that depend on it:
   ```
   Mariana : 1
   CheatManagerEnablerMod : 1
   ConsoleCommandsMod : 1
   ConsoleEnablerMod : 1
   BPML_GenericFunctions : 1
   BPModLoaderMod : 1
   Keybinds : 1
   ```

---

## 3. Configure `UE4SS-settings.ini`

Open `ue4ss/UE4SS-settings.ini` and apply these two changes — they are the
single most common cause of "UE4SS crashes on launch":

```ini
[General]
bUseUObjectArrayCache = false        ; CRITICAL — UE 5.6 layout

[EngineVersionOverride]
MajorVersion = 5
MinorVersion = 6                     ; CRITICAL — without this, AObs are wrong
```

Recommended but optional:

```ini
[Debug]
ConsoleEnabled    = 1
GuiConsoleEnabled = 1
GuiConsoleVisible = 1

[Hooks]
HookAActorTick             = 0       ; reduces overhead; not needed by Mariana
HookEngineTick             = 0
HookGameViewportClientTick = 0
HookUObjectProcessEvent    = 0
HookUStructLink            = 0
```

---

## 4. Launch and verify

1. Start Subnautica 2 from Steam (or directly).
2. The UE4SS GUI console (a small floating window) should appear.
3. Once you reach the main menu, the log should include:
   ```
   [Lua] [Mariana] v1.1.0 initialised for Subnautica2
   [Lua] [Mariana] Lifecycle hooks registered.
   ```
4. Click *New Game* / *Load Game*. After the world loads you should see:
   ```
   [Lua] [Mariana] Options: using UI 'SN2OptionsPanel'
   ```
   That line means Mariana successfully found a real SN2 class via its
   multi-candidate lookup — the framework is working.

---

## 5. (Optional) Install the sample mod

If you want to confirm the framework can affect gameplay before you write
your own mod, install [StackAll](../examples/StackAll/):

1. Copy [`examples/StackAll/`](../examples/StackAll/) into
   `<game>\Binaries\Win64\ue4ss\Mods\`.
2. Add `StackAll : 1` to `mods.txt`, below `Mariana : 1`.
3. Relaunch the game and load your save.
4. Press **F7** — the log shows `enabled=true limit=99 boosted=N`.
5. Open a locker — slot count is bumped to 99.
6. Press **F6** to toggle off / **F8** to refresh after building new lockers.

---

## Updating

To update Mariana, replace the `Mods/Mariana/` folder with the newer
version. Your installed mods don't need to be touched.

To update UE4SS, delete `Win64/dwmapi.dll` and `Win64/ue4ss/UE4SS.dll`,
then re-extract the newer zip. Settings and mods are preserved.

---

## Uninstalling

Deleting `Win64/dwmapi.dll` and the `Win64/ue4ss/` folder removes everything
mod-related from the game install. The vanilla game is untouched.

---

## Troubleshooting

If something goes wrong on launch:

1. Look at `Win64/ue4ss/UE4SS.log` first — search for `Scan failed` or
   `Fatal Error`. Those almost always mean the engine version override or
   `bUseUObjectArrayCache` is wrong.
2. See [docs/reference/troubleshooting.md](reference/troubleshooting.md)
   for the full list of common failures with fixes.
