# Mariana Mod Manager

The desktop companion to [Mariana](../) — a one-click mod manager for Subnautica 2.

## Develop

```bash
cd app
npm install
npm run dev          # Vite + Electron in HMR mode
npm test             # vitest
npm run lint         # type-check renderer + electron sides
```

## Build a Windows installer

```bash
npm run dist
```

Outputs an NSIS installer and a portable zip under `release/`.

## Scaffold a mod from the CLI

```bash
npm run cli -- new-mod HelloMariana --template basic --author "Your Name"
npm run cli -- doctor
```

The same scaffolder is wired into the **New Mod** page of the desktop app.

## Architecture

- `electron/`   — Node-side main + preload, IPC, filesystem and network services.
- `src/`        — React renderer (Vite, Tailwind, TanStack Query, Zustand).
- `shared/`     — Zod schemas shared by both halves and by CI registry validation.
- `cli/`        — `mariana` CLI, reused by the renderer's scaffold wizard.

The renderer never touches Node directly — every filesystem or network operation
goes through `contextBridge` (`window.marianaBridge`).
