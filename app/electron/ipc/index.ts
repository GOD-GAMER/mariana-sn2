import { ipcMain, dialog, shell, app } from "electron";
import path from "node:path";
import fs from "node:fs/promises";
import { logger } from "../services/logger.js";
import { findSn2InstallRoot } from "../services/steamLibrary.js";
import { listInstalled, openConfigFile, openModFolder } from "../services/modScanner.js";
import { setEnabled, uninstall } from "../services/ue4ssMods.js";
import { installFromThunderstore } from "../services/modInstaller.js";
import {
  fetchCommunityPackages,
  fetchPackageDetail,
} from "../services/thunderstore.js";
import {
  loadCuratedRegistry,
  registryUrlFromSettings,
} from "../services/registry.js";
import { loadSettings, saveSettings, getInstallPath, setInstallPath } from "../services/settings.js";
import { scaffoldMod } from "../services/scaffold.js";

function resolveModsDir(installRoot: string): string {
  return path.join(installRoot, "ue4ss", "Mods");
}

async function requireInstallRoot(): Promise<string> {
  const explicit = await getInstallPath();
  if (explicit) return explicit;
  const detected = await findSn2InstallRoot();
  if (!detected) throw new Error("SN2 install path not configured. Open Settings to set it.");
  return detected;
}

export function registerIpcHandlers(): void {
  // ---- Install path -----------------------------------------
  ipcMain.handle("installPath:detect", async () => findSn2InstallRoot());
  ipcMain.handle("installPath:get",    async () => getInstallPath());
  ipcMain.handle("installPath:set",    async (_e, p: string) => setInstallPath(p));
  ipcMain.handle("installPath:pick",   async () => {
    const r = await dialog.showOpenDialog({
      title: "Locate Subnautica2/Binaries/Win64/",
      properties: ["openDirectory"],
    });
    if (r.canceled || r.filePaths.length === 0) return null;
    const picked = r.filePaths[0];
    await setInstallPath(picked);
    return picked;
  });

  // ---- Installed mods ---------------------------------------
  ipcMain.handle("mods:list", async () => {
    const root = await requireInstallRoot();
    return listInstalled(resolveModsDir(root));
  });

  ipcMain.handle("mods:setEnabled", async (_e, name: string, on: boolean) => {
    const root = await requireInstallRoot();
    return setEnabled(resolveModsDir(root), name, on);
  });

  ipcMain.handle("mods:uninstall", async (_e, name: string) => {
    const root = await requireInstallRoot();
    return uninstall(resolveModsDir(root), name);
  });

  ipcMain.handle("mods:openFolder", async (_e, name: string) => {
    const root = await requireInstallRoot();
    const p = path.join(resolveModsDir(root), name);
    return openModFolder(p);
  });

  ipcMain.handle("mods:openConfig", async (_e, name: string) => {
    const root = await requireInstallRoot();
    const p = path.join(resolveModsDir(root), name);
    return openConfigFile(p);
  });

  // ---- Installer --------------------------------------------
  ipcMain.handle(
    "mods:install",
    async (_e, ns: string, pkg: string, version?: string) => {
      const root = await requireInstallRoot();
      return installFromThunderstore({
        installRoot: root,
        namespace: ns,
        packageName: pkg,
        version,
      });
    },
  );

  // ---- Thunderstore -----------------------------------------
  ipcMain.handle("thunderstore:list",   async () => fetchCommunityPackages());
  ipcMain.handle("thunderstore:detail", async (_e, ns: string, pkg: string) =>
    fetchPackageDetail(ns, pkg),
  );

  // ---- Registry ---------------------------------------------
  ipcMain.handle("registry:load", async (_e, forceRefresh: boolean) => {
    const settings = await loadSettings();
    return loadCuratedRegistry({
      url: registryUrlFromSettings(settings),
      bundledPath: path.join(process.resourcesPath ?? app.getAppPath(), "mods-registry.json"),
      forceRefresh,
    });
  });

  // ---- Settings ---------------------------------------------
  ipcMain.handle("settings:get",  async () => loadSettings());
  ipcMain.handle("settings:save", async (_e, s) => saveSettings(s));

  // ---- Scaffold ---------------------------------------------
  ipcMain.handle("scaffold:create", async (_e, opts) => {
    const root = await getInstallPath();
    return scaffoldMod({ ...opts, installRoot: root ?? undefined });
  });

  logger.info("IPC handlers registered");

  // Best-effort: ensure %APPDATA%/Mariana exists for caches/settings/logs.
  fs.mkdir(path.join(app.getPath("userData")), { recursive: true }).catch(() => {});

  // Open external URLs in the user's browser, never inside Electron.
  app.on("web-contents-created", (_event, contents) => {
    contents.on("will-navigate", (e, url) => {
      if (!url.startsWith("file://") && !url.startsWith("http://localhost")) {
        e.preventDefault();
        shell.openExternal(url);
      }
    });
  });
}
