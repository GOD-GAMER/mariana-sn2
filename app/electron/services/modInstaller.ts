import path from "node:path";
import fs from "node:fs/promises";
import { existsSync } from "node:fs";
import AdmZip from "adm-zip";
import { app } from "electron";
import { fetchPackageDetail } from "./thunderstore.js";
import { logger } from "./logger.js";

/**
 * A few Thunderstore packages install at the *game root* (BepInEx, UE4SS,
 * the shimloader) rather than under ue4ss/Mods/. We special-case them here
 * by a hard-coded allowlist keyed on `<namespace>-<package>`.
 */
const ROOT_LEVEL_PACKAGES = new Set([
  "bbepis-BepInExPack",
  "RE-UE4SS",
  "Thunderstore-unreal_shimloader",
]);

export interface InstallArgs {
  installRoot: string;       // …/Subnautica2/Binaries/Win64/
  namespace: string;
  packageName: string;
  version?: string;          // defaults to latest
}

async function downloadToTemp(url: string): Promise<string> {
  const res = await fetch(url, {
    headers: { "User-Agent": "MarianaModManager/0.1" },
  });
  if (!res.ok) throw new Error(`download failed: ${res.status} ${url}`);
  const buf = Buffer.from(await res.arrayBuffer());
  const tmpDir = path.join(app.getPath("temp"), "mariana-installer");
  await fs.mkdir(tmpDir, { recursive: true });
  const zipPath = path.join(tmpDir, `pkg-${Date.now()}.zip`);
  await fs.writeFile(zipPath, buf);
  return zipPath;
}

function fullName(ns: string, pkg: string): string {
  return `${ns}-${pkg}`;
}

function parseDependencyString(dep: string): { ns: string; pkg: string; ver: string } | null {
  // Format: Author-Package-X.Y.Z
  const m = dep.match(/^([A-Za-z0-9_]+)-([A-Za-z0-9_]+)-(\d+\.\d+\.\d+.*)$/);
  if (!m) return null;
  return { ns: m[1], pkg: m[2], ver: m[3] };
}

async function extractZipTo(zipPath: string, dest: string): Promise<void> {
  await fs.mkdir(dest, { recursive: true });
  const zip = new AdmZip(zipPath);
  zip.extractAllTo(dest, /* overwrite */ true);
}

export async function installFromThunderstore(args: InstallArgs): Promise<void> {
  const visited = new Set<string>();
  await installRecursive(args, visited);
}

async function installRecursive(
  args: InstallArgs,
  visited: Set<string>,
): Promise<void> {
  const key = fullName(args.namespace, args.packageName);
  if (visited.has(key)) return;
  visited.add(key);

  const detail = await fetchPackageDetail(args.namespace, args.packageName);
  if (!detail.versions || detail.versions.length === 0) {
    throw new Error(`no versions for ${key}`);
  }
  const target =
    detail.versions.find((v) => !args.version || v.version_number === args.version) ??
    detail.versions[0];

  logger.info(`installing ${key} ${target.version_number}`);
  const zipPath = await downloadToTemp(target.download_url);

  const destBase = ROOT_LEVEL_PACKAGES.has(key)
    ? args.installRoot
    : path.join(args.installRoot, "ue4ss", "Mods", args.packageName);

  await extractZipTo(zipPath, destBase);
  await fs.unlink(zipPath).catch(() => {});

  // Recurse on dependencies (skip Mariana itself if already present to avoid loops).
  for (const dep of target.dependencies ?? []) {
    const parsed = parseDependencyString(dep);
    if (!parsed) continue;
    const depKey = `${parsed.ns}-${parsed.pkg}`;
    if (depKey === key) continue;
    // Optimisation: if the dependency dir already exists at the expected
    // location, skip re-downloading.
    const depDest = ROOT_LEVEL_PACKAGES.has(depKey)
      ? args.installRoot
      : path.join(args.installRoot, "ue4ss", "Mods", parsed.pkg);
    if (existsSync(depDest) && !ROOT_LEVEL_PACKAGES.has(depKey)) continue;

    await installRecursive(
      { ...args, namespace: parsed.ns, packageName: parsed.pkg, version: parsed.ver },
      visited,
    );
  }
}
