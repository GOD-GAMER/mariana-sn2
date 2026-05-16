import path from "node:path";
import fs from "node:fs/promises";
import { shell } from "electron";
import type { InstalledMod } from "../preload.js";
import { readEnabledSet } from "./ue4ssMods.js";
import { logger } from "./logger.js";

interface ThunderstoreManifest {
  name?: string;
  version_number?: string;
  description?: string;
  website_url?: string;
  dependencies?: string[];
  author?: string;
}

async function readManifest(modPath: string): Promise<ThunderstoreManifest | null> {
  try {
    const raw = await fs.readFile(path.join(modPath, "manifest.json"), "utf8");
    return JSON.parse(raw) as ThunderstoreManifest;
  } catch {
    return null;
  }
}

export async function listInstalled(modsDir: string): Promise<InstalledMod[]> {
  try {
    await fs.access(modsDir);
  } catch {
    logger.warn(`mods dir does not exist: ${modsDir}`);
    return [];
  }

  const entries = await fs.readdir(modsDir, { withFileTypes: true });
  const enabled = await readEnabledSet(modsDir);

  const mods: InstalledMod[] = [];
  for (const dirent of entries) {
    if (!dirent.isDirectory()) continue;
    if (dirent.name.startsWith(".")) continue;       // .trash etc.
    if (dirent.name.toLowerCase() === "shared")  continue;
    const full = path.join(modsDir, dirent.name);
    const manifest = await readManifest(full);

    mods.push({
      name: dirent.name,
      version: manifest?.version_number ?? null,
      author: manifest?.author ?? null,
      description: manifest?.description ?? null,
      enabled: enabled.has(dirent.name),
      path: full,
      manifestPresent: manifest !== null,
    });
  }
  mods.sort((a, b) => a.name.localeCompare(b.name));
  return mods;
}

export async function openModFolder(modPath: string): Promise<void> {
  await shell.openPath(modPath);
}

export async function openConfigFile(modPath: string): Promise<void> {
  const cfg = path.join(modPath, "config.json");
  try {
    await fs.access(cfg);
    await shell.openPath(cfg);
  } catch {
    await shell.openPath(modPath);
  }
}
