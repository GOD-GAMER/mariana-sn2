# Scaffolding CLI — `mariana new-mod`

The Mariana CLI generates a working mod skeleton in seconds, so you can skip
the boilerplate and jump straight to writing logic.

## Install

The CLI ships inside the [Mariana Mod Manager](../mod-manager/install.md). If
you have the desktop app installed, run the CLI from its install directory:

```bash
"%LocalAppData%\Programs\mariana-mod-manager\resources\app\cli\bin\mariana.js" --help
```

For terminal use, the CLI is also publishable as a standalone `mariana-cli`
npm package (run `npm i -g mariana-cli`). Both code paths invoke the same
scaffolder.

## Commands

### `mariana new-mod <name>`

Scaffold a new mod. `<name>` must start with a letter and contain only
alphanumerics and underscores.

| Flag | Default | Description |
|---|---|---|
| `-t, --template <type>` | `basic` | `basic`, `item`, or `options-panel`. |
| `-a, --author <name>` | `Anonymous` | Used in README + manifest. |
| `--into <dir>` | auto-detect | Destination directory. |
| `--no-install` | (off) | Skip the auto-drop into the SN2 install. |
| `--force` | (off) | Overwrite an existing destination. |

Examples:

```bash
mariana new-mod HelloMariana --author "You"
mariana new-mod GlowOre --template item --author "You"
mariana new-mod CinematicTuner --template options-panel
mariana new-mod LocalDev --no-install --into ./mods
```

### `mariana doctor`

Sanity-checks your environment:

- Can Mariana detect your SN2 install?
- Does `ue4ss/Mods/` exist?
- Is the Mariana framework installed (i.e. `Mariana/Scripts/main.lua` present)?

Exits non-zero if anything fails — useful in CI.

## Templates

| Template | What it gives you |
|---|---|
| `basic` | A minimal `main.lua` with one Options toggle, one Console command, and JSON config. Best starting point. |
| `item` | Uses `Mariana.Items` to register a custom item. Good for learning the items subsystem. |
| `options-panel` | Demonstrates all three Options entry types (toggle, slider, dropdown) with `Mariana.Config` persistence. |

Each template renders the following substitutions into every file:

| Placeholder | Replaced with |
|---|---|
| `{{NAME}}` | The mod name as passed. |
| `{{NAME_LOWER}}` | The mod name, lowercased. |
| `{{AUTHOR}}` | The `--author` value. |
| `{{DATE}}` | Today's ISO date. |

## Programmatic use

The renderer's **New Mod** wizard is a thin GUI on top of the same scaffolder
(`app/cli/commands/newMod.ts`), exposed via the `marianaBridge.scaffoldMod()`
IPC call. So anything the wizard can produce, the CLI can too — and vice
versa.
