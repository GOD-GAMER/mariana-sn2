import path from "node:path";
import fs from "node:fs/promises";
import { logger } from "./logger.js";

const MODS_TXT = "mods.txt";

/**
 * UE4SS expects `mods.txt` to live next to the Mods/ directory. Each line is
 * `<ModName> : 1` (enabled) or `<ModName> : 0` (disabled). Comments start with
 * a semicolon; we preserve them verbatim.
 */
async function readModsTxt(modsDir: string): Promise<string[]> {
  try {
    const raw = await fs.readFile(path.join(modsDir, MODS_TXT), "utf8");
    return raw.split(/\r?\n/);
  } catch {
    return [];
  }
}

async function writeModsTxt(modsDir: string, lines: string[]): Promise<void> {
  const body = lines.join("\n").replace(/\n+$/, "") + "\n";
  await fs.writeFile(path.join(modsDir, MODS_TXT), body, "utf8");
}

export async function readEnabledSet(modsDir: string): Promise<Set<string>> {
  const lines = await readModsTxt(modsDir);
  const enabled = new Set<string>();
  for (const raw of lines) {
    const line = raw.trim();
    if (!line || line.startsWith(";")) continue;
    const m = line.match(/^([A-Za-z0-9._-]+)\s*:\s*([01])/);
    if (m && m[2] === "1") enabled.add(m[1]);
  }
  return enabled;
}

export async function setEnabled(
  modsDir: string,
  name: string,
  on: boolean,
): Promise<void> {
  const lines = await readModsTxt(modsDir);
  const target = on ? "1" : "0";
  let found = false;
  const updated = lines.map((raw) => {
    const line = raw.trim();
    if (!line || line.startsWith(";")) return raw;
    const m = line.match(/^([A-Za-z0-9._-]+)\s*:\s*[01]/);
    if (m && m[1] === name) {
      found = true;
      return `${name} : ${target}`;
    }
    return raw;
  });
  if (!found) updated.push(`${name} : ${target}`);
  await writeModsTxt(modsDir, updated);
  logger.info(`mods.txt: ${name} → ${target}`);
}

/**
 * Move a mod into `<modsDir>/.trash/<timestamp>-<name>/` rather than deleting
 * outright — keeps the operation reversible and safe across mid-uninstall
 * crashes.
 */
export async function uninstall(modsDir: string, name: string): Promise<void> {
  const src = path.join(modsDir, name);
  try {
    await fs.access(src);
  } catch {
    throw new Error(`mod not found: ${name}`);
  }
  const trashDir = path.join(modsDir, ".trash");
  await fs.mkdir(trashDir, { recursive: true });
  const stamped = `${new Date().toISOString().replace(/[:.]/g, "-")}-${name}`;
  const dst = path.join(trashDir, stamped);
  await fs.rename(src, dst);

  // Also remove the entry from mods.txt to keep the manifest tidy.
  const lines = await readModsTxt(modsDir);
  const kept = lines.filter((raw) => {
    const line = raw.trim();
    if (!line || line.startsWith(";")) return true;
    const m = line.match(/^([A-Za-z0-9._-]+)\s*:\s*[01]/);
    return !(m && m[1] === name);
  });
  await writeModsTxt(modsDir, kept);
  logger.info(`uninstalled ${name} → ${dst}`);
}
