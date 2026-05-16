import { app } from "electron";
import path from "node:path";
import fs from "node:fs/promises";
import type { Settings } from "../preload.js";

const DEFAULTS: Settings = {
  installPathOverride: null,
  registryUrl: "",
  theme: "dark",
  autoUpdate: true,
  channel: "stable",
};

function settingsPath(): string {
  return path.join(app.getPath("userData"), "settings.json");
}

export async function loadSettings(): Promise<Settings> {
  try {
    const raw = await fs.readFile(settingsPath(), "utf8");
    return { ...DEFAULTS, ...(JSON.parse(raw) as Partial<Settings>) };
  } catch {
    return { ...DEFAULTS };
  }
}

export async function saveSettings(s: Settings): Promise<void> {
  await fs.mkdir(path.dirname(settingsPath()), { recursive: true });
  await fs.writeFile(settingsPath(), JSON.stringify(s, null, 2), "utf8");
}

export async function getInstallPath(): Promise<string | null> {
  return (await loadSettings()).installPathOverride;
}

export async function setInstallPath(p: string): Promise<void> {
  const s = await loadSettings();
  s.installPathOverride = p;
  await saveSettings(s);
}
