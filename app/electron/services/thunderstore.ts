import { app } from "electron";
import path from "node:path";
import fs from "node:fs/promises";
import type { ThunderstorePackage } from "../preload.js";
import { logger } from "./logger.js";

const COMMUNITY = "subnautica2";
const LIST_URL = `https://thunderstore.io/c/${COMMUNITY}/api/v1/package/`;
const DETAIL_URL = (ns: string, pkg: string) =>
  `https://thunderstore.io/api/experimental/package/${ns}/${pkg}/`;

const CACHE_TTL_MS = 10 * 60 * 1000;

function cachePath(filename: string): string {
  return path.join(app.getPath("userData"), "cache", filename);
}

async function readCache<T>(filename: string): Promise<T | null> {
  try {
    const stat = await fs.stat(cachePath(filename));
    if (Date.now() - stat.mtimeMs > CACHE_TTL_MS) return null;
    const raw = await fs.readFile(cachePath(filename), "utf8");
    return JSON.parse(raw) as T;
  } catch {
    return null;
  }
}

async function writeCache(filename: string, data: unknown): Promise<void> {
  const dir = path.dirname(cachePath(filename));
  await fs.mkdir(dir, { recursive: true });
  await fs.writeFile(cachePath(filename), JSON.stringify(data), "utf8");
}

export async function fetchCommunityPackages(): Promise<ThunderstorePackage[]> {
  const cached = await readCache<ThunderstorePackage[]>("thunderstore-list.json");
  if (cached) return cached;

  logger.info(`fetching ${LIST_URL}`);
  const res = await fetch(LIST_URL, {
    headers: { "User-Agent": "MarianaModManager/0.1" },
  });
  if (!res.ok) throw new Error(`Thunderstore list failed: ${res.status}`);
  const data = (await res.json()) as ThunderstorePackage[];
  await writeCache("thunderstore-list.json", data);
  return data;
}

export async function fetchPackageDetail(
  ns: string,
  pkg: string,
): Promise<ThunderstorePackage> {
  const url = DETAIL_URL(ns, pkg);
  logger.info(`fetching ${url}`);
  const res = await fetch(url, {
    headers: { "User-Agent": "MarianaModManager/0.1" },
  });
  if (!res.ok) throw new Error(`Thunderstore detail failed: ${res.status}`);
  return (await res.json()) as ThunderstorePackage;
}
