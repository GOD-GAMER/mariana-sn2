import path from "node:path";
import fs from "node:fs/promises";
import { existsSync } from "node:fs";
import { execFile } from "node:child_process";
import { promisify } from "node:util";
import { logger } from "./logger.js";

const pExecFile = promisify(execFile);

const SN2_RELATIVE_EXE =
  "Subnautica2/Binaries/Win64/Subnautica2-Win64-Shipping.exe";

// Default Steam roots probed when registry lookup fails.
const STEAM_FALLBACK_PATHS = [
  "C:\\Program Files (x86)\\Steam",
  "C:\\Program Files\\Steam",
];

async function readSteamInstallPathFromRegistry(): Promise<string | null> {
  if (process.platform !== "win32") return null;
  try {
    const { stdout } = await pExecFile("reg.exe", [
      "query",
      "HKLM\\Software\\WOW6432Node\\Valve\\Steam",
      "/v",
      "InstallPath",
    ]);
    const match = stdout.match(/InstallPath\s+REG_SZ\s+(.+)/);
    return match ? match[1].trim() : null;
  } catch {
    return null;
  }
}

/** Tiny VDF parser tailored to libraryfolders.vdf — extracts each library's `path`. */
function parseLibraryFolders(vdf: string): string[] {
  const libs: string[] = [];
  const pathRegex = /"path"\s+"([^"]+)"/g;
  let m: RegExpExecArray | null;
  while ((m = pathRegex.exec(vdf)) !== null) {
    libs.push(m[1].replace(/\\\\/g, "\\"));
  }
  return libs;
}

async function readLibraryFolders(steamRoot: string): Promise<string[]> {
  const candidates = [
    path.join(steamRoot, "steamapps", "libraryfolders.vdf"),
    path.join(steamRoot, "config", "libraryfolders.vdf"),
  ];
  for (const file of candidates) {
    try {
      const content = await fs.readFile(file, "utf8");
      const libs = parseLibraryFolders(content);
      // Always include the steam root itself as a library.
      return Array.from(new Set([steamRoot, ...libs]));
    } catch {
      /* try next */
    }
  }
  return [steamRoot];
}

/**
 * Returns `<…>/Subnautica2/Binaries/Win64/` if SN2 is found in any Steam
 * library on this machine; null otherwise.
 */
export async function findSn2InstallRoot(): Promise<string | null> {
  const fromReg = await readSteamInstallPathFromRegistry();
  const steamRoots = [fromReg, ...STEAM_FALLBACK_PATHS].filter(
    (s): s is string => typeof s === "string" && existsSync(s),
  );

  for (const steamRoot of steamRoots) {
    const libs = await readLibraryFolders(steamRoot);
    for (const lib of libs) {
      const exe = path.join(lib, "steamapps", "common", SN2_RELATIVE_EXE);
      if (existsSync(exe)) {
        const installRoot = path.dirname(exe); // …/Win64/
        logger.info(`SN2 detected at ${installRoot}`);
        return installRoot;
      }
    }
  }
  logger.warn("SN2 not detected via Steam libraries");
  return null;
}

export const _internals = { parseLibraryFolders };
