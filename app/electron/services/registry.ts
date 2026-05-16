import path from "node:path";
import fs from "node:fs/promises";
import { app } from "electron";
import { RegistryFileSchema } from "../../shared/registry-schema.js";
import type { RegistryFile } from "../preload.js";
import type { Settings } from "../preload.js";
import { logger } from "./logger.js";

const REMOTE_DEFAULT =
  "https://raw.githubusercontent.com/god-gamer/mariana-sn2/main/registry/mods-registry.json";

export function registryUrlFromSettings(s: Settings): string {
  return s.registryUrl?.trim() || REMOTE_DEFAULT;
}

const CACHE_FILE = "registry-cache.json";
const CACHE_TTL_MS = 30 * 60 * 1000;

function cachePath(): string {
  return path.join(app.getPath("userData"), "cache", CACHE_FILE);
}

async function readCache(): Promise<RegistryFile | null> {
  try {
    const stat = await fs.stat(cachePath());
    if (Date.now() - stat.mtimeMs > CACHE_TTL_MS) return null;
    const raw = await fs.readFile(cachePath(), "utf8");
    return JSON.parse(raw) as RegistryFile;
  } catch {
    return null;
  }
}

async function writeCache(reg: RegistryFile): Promise<void> {
  await fs.mkdir(path.dirname(cachePath()), { recursive: true });
  await fs.writeFile(cachePath(), JSON.stringify(reg), "utf8");
}

async function fetchRemote(url: string): Promise<RegistryFile | null> {
  try {
    const res = await fetch(url, {
      headers: { "User-Agent": "MarianaModManager/0.1" },
    });
    if (!res.ok) {
      logger.warn(`registry fetch ${res.status} ${url}`);
      return null;
    }
    const raw = (await res.json()) as unknown;
    const parsed = RegistryFileSchema.safeParse(raw);
    if (!parsed.success) {
      logger.warn(`registry schema mismatch: ${parsed.error.message}`);
      return null;
    }
    return parsed.data as RegistryFile;
  } catch (e) {
    logger.warn(`registry fetch threw: ${(e as Error).message}`);
    return null;
  }
}

async function loadBundled(bundledPath: string): Promise<RegistryFile> {
  const raw = await fs.readFile(bundledPath, "utf8");
  const parsed = RegistryFileSchema.parse(JSON.parse(raw));
  return parsed as RegistryFile;
}

export async function loadCuratedRegistry(opts: {
  url: string;
  bundledPath: string;
  forceRefresh: boolean;
}): Promise<RegistryFile> {
  if (!opts.forceRefresh) {
    const cached = await readCache();
    if (cached) return cached;
  }
  const remote = await fetchRemote(opts.url);
  if (remote) {
    await writeCache(remote);
    return remote;
  }
  return loadBundled(opts.bundledPath);
}
