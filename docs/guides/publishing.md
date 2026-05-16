# Publishing your mod

Once your mod is working locally, here's how to publish it for other
players.

---

## Choose a platform

| Platform | Audience | Format |
| --- | --- | --- |
| **[Thunderstore](https://thunderstore.io/)** | Active SN1/SN2 modding community; integrates with `r2modman` for one-click installs | Zip with `manifest.json` |
| **[NexusMods](https://www.nexusmods.com/)** | Largest UE5 modding audience; tagging + endorsements | Zip with installer script |
| **GitHub Releases** | Easiest for developers + power users | Zip attached to a release tag |

You can publish to multiple platforms with the same zip.

---

## The zip layout

```
MyAwesomeMod_v1.0.0.zip
├─ manifest.json                  ← Thunderstore metadata
├─ icon.png                       ← 256×256 cover image
├─ README.md                      ← what your mod does, how to use it
├─ CHANGELOG.md                   ← optional but recommended
└─ Mods/
   └─ MyAwesomeMod/
      ├─ Scripts/
      │  └─ main.lua
      └─ assets/                  ← optional .pak, .bank, etc.
```

The user extracts this into `<game>/Binaries/Win64/ue4ss/Mods/`. r2modman
does this automatically.

---

## `manifest.json`

Thunderstore-compatible manifest. Mariana ships a template at
[`manifest.json`](../../manifest.json):

```json
{
  "name": "MyAwesomeMod",
  "version_number": "1.0.0",
  "website_url": "https://github.com/you/myawesomemod",
  "description": "Adds a Glow Ore item to Subnautica 2.",
  "dependencies": [
    "UE4SS-RE-UE4SS-3.0.1",
    "GOD-GAMER-Mariana-1.1.0"
  ]
}
```

Fields:

| Key | Required | Notes |
| --- | --- | --- |
| `name` | yes | Must match the folder under `Mods/` and the Thunderstore namespace |
| `version_number` | yes | SemVer; Thunderstore enforces monotonic increase |
| `website_url` | recommended | Where players file bug reports |
| `description` | yes | One-line summary, ≤250 chars |
| `dependencies` | yes for Mariana mods | `GOD-GAMER-Mariana-1.1.0` makes Thunderstore pull Mariana in automatically |

---

## Versioning

Follow [SemVer](https://semver.org):

- **MAJOR** — anything that breaks an existing mod's save data or API
  consumers.
- **MINOR** — new feature, backward-compatible.
- **PATCH** — bug fix, no API change.

Mariana itself uses this scheme; check `Mariana.Version` in the live
log to see which version a player is running.

---

## Game build compatibility

Players will run your mod on whatever build of Subnautica 2 they have
installed. State the **minimum** SN2 build you tested on in your README:

```md
| Compatibility |          |
| ------------- | -------- |
| SN2 build     | ≥ CL-113109 (May 2026 release) |
| UE4SS         | experimental-latest |
| Mariana       | ≥ 1.1.0 |
```

When Subnautica 2 updates and a UFunction path changes, your mod will
silently fail — release a patch that updates the affected paths after
running a fresh SDK dump.

---

## CI for releases

A working GitHub Actions workflow that zips and uploads on a tag:

```yaml
name: Release
on:
  push:
    tags: ['v*']

jobs:
  release:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Build zip
        run: |
          mkdir -p dist
          zip -r dist/MyAwesomeMod-${GITHUB_REF#refs/tags/v}.zip \
              manifest.json icon.png README.md Mods/
      - uses: softprops/action-gh-release@v1
        with:
          files: dist/*.zip
```

---

## NexusMods quirks

- Upload as a "Main file" not "Optional".
- Tag with `UE4SS` and `Subnautica 2` so people can find it.
- Nexus doesn't auto-install dependencies; mention Mariana + UE4SS in
  the description with download links.

---

## Pre-publish checklist

- [ ] Tested on a fresh save (not just your dev save).
- [ ] `mods.txt` line documented in your README.
- [ ] Versioned README and CHANGELOG.
- [ ] `manifest.json` `version_number` bumped.
- [ ] Dependencies in `manifest.json` are up-to-date.
- [ ] No development-only logging spam (rebound to `Core.Log` with a
      reasonable verbosity setting).
- [ ] Confirmed in the UE4SS log that your mod loads and registers
      cleanly.

---

## Submit to the Mariana curated registry

If your mod is on Thunderstore, you can also submit it to the
[curated registry](../mod-manager/registry-schema.md) — the **Discover** page
in the Mariana Mod Manager that ships hand-picked mods. PRs that pass the
[submission checklist](../mod-manager/registry-schema.md#submission-checklist)
get merged within a few days.

The PR adds an entry to
[`registry/mods-registry.json`](../../registry/mods-registry.json); the
desktop app fetches the file on the next launch and shows your mod
without needing an app update.
