# Curated registry — schema and contribution guide

The **Discover** page in the desktop app is fed by
[`registry/mods-registry.json`](../../registry/mods-registry.json), a JSON
file committed to this repository. The Mariana team reviews PRs to that file;
anything merged appears in the app within minutes (the app pulls the file
from `raw.githubusercontent.com` and caches it for 30 minutes).

## Schema

The file is validated against
[`registry/mods-registry.schema.json`](../../registry/mods-registry.schema.json)
in CI. Key fields per mod entry:

| Field | Required | Description |
|---|---|---|
| `id` | yes | URL-safe slug, unique within the file. |
| `name` | yes | Display name as it appears on Thunderstore. |
| `author` | yes | Thunderstore namespace (the package owner). |
| `category` | yes | One of the IDs in the `categories` array (`qol`, `gameplay`, `creatures`, `ui`, `developer`). |
| `channel` | no | `stable` (default) or `beta`. |
| `tags` | no | Array of short keywords for search. |
| `description` | yes | ≤ 280 chars. Shown on the card. |
| `long_description_md` | no | Markdown body for the future detail view. |
| `thunderstore.namespace` / `package` / `url` | yes | Identifies the package. The installer uses `namespace` and `package` to call the Thunderstore API. |
| `icon_url` | no | URL to a 256×256 icon. If absent, the card shows a placeholder. |
| `version_pinned` | no | If set, the installer pins to this exact version; otherwise always installs latest. Useful when SN2 patches break a mod. |
| `mariana_min_version` | yes | Semver string; the app warns/dims entries that require a newer Mariana than the user's install. |
| `sn2_min_build` | no | Game-build gate for the same purpose. |
| `dependencies` | no | Thunderstore-style `Author-Package-Version` strings. The installer recurses on these. |
| `recommended` | no | `true` surfaces the entry in the **Recommended** lane at the top of Discover. |
| `added` | yes | `YYYY-MM-DD`. |

## Submission checklist

Before opening a PR adding a mod:

- [ ] The mod is published on the Thunderstore SN2 community page.
- [ ] The mod's `manifest.json` declares Mariana as a dependency.
- [ ] You've tested the mod with the latest SN2 build.
- [ ] The `description` is ≤ 280 chars and accurately summarises the mod.
- [ ] You've picked a sensible `category` and, optionally, 1-3 `tags`.
- [ ] The mod's license is compatible with our distribution (link in
      `long_description_md` if it differs from Thunderstore's standard).

## Local validation

```bash
cd app
npm run validate-registry
```

This runs the same Zod schema check that CI runs in
[`.github/workflows/registry-validate.yml`](../../.github/workflows/registry-validate.yml).

## Example entry

```json
{
  "id": "stackall",
  "name": "StackAll",
  "author": "MarianaTeam",
  "category": "qol",
  "tags": ["inventory", "stacking"],
  "description": "Bumps every container's slot count so storage feels generous.",
  "thunderstore": {
    "namespace": "MarianaTeam",
    "package": "StackAll",
    "url": "https://thunderstore.io/c/subnautica2/p/MarianaTeam/StackAll/"
  },
  "mariana_min_version": "1.1.0",
  "dependencies": [
    "MarianaTeam-Mariana-1.1.0",
    "bbepis-BepInExPack-5.4.2100"
  ],
  "recommended": true,
  "added": "2026-05-16"
}
```
