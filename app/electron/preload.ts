import { contextBridge, ipcRenderer } from "electron";

// Single typed bridge exposed to the renderer. Every channel call returns a
// promise that resolves with the main-process handler's return value.
const invoke = <T = unknown>(channel: string, ...args: unknown[]): Promise<T> =>
  ipcRenderer.invoke(channel, ...args) as Promise<T>;

contextBridge.exposeInMainWorld("marianaBridge", {
  // Install path
  detectInstallPath:    ()                    => invoke<string | null>("installPath:detect"),
  getInstallPath:       ()                    => invoke<string | null>("installPath:get"),
  setInstallPath:       (p: string)           => invoke<void>("installPath:set", p),
  pickInstallPath:      ()                    => invoke<string | null>("installPath:pick"),

  // Mods filesystem
  listInstalled:        ()                    => invoke<unknown[]>("mods:list"),
  setEnabled:           (name: string, on: boolean) => invoke<void>("mods:setEnabled", name, on),
  uninstall:            (name: string)        => invoke<void>("mods:uninstall", name),
  openModFolder:        (name: string)        => invoke<void>("mods:openFolder", name),
  openConfig:           (name: string)        => invoke<void>("mods:openConfig", name),

  // Installer
  installFromThunderstore: (ns: string, pkg: string, version?: string) =>
    invoke<void>("mods:install", ns, pkg, version),

  // Thunderstore browse
  fetchCommunityPackages: ()                  => invoke<unknown[]>("thunderstore:list"),
  fetchPackageDetail:    (ns: string, pkg: string) =>
    invoke<unknown>("thunderstore:detail", ns, pkg),

  // Curated registry
  loadRegistry:         (forceRefresh?: boolean) =>
    invoke<unknown>("registry:load", forceRefresh ?? false),

  // Settings
  getSettings:          ()                    => invoke<unknown>("settings:get"),
  saveSettings:         (s: unknown)          => invoke<void>("settings:save", s),

  // Scaffold mod
  scaffoldMod:          (opts: unknown)       => invoke<string>("scaffold:create", opts),

  // Deep link listener
  onDeepLink:           (cb: (url: string) => void) => {
    const handler = (_: unknown, url: string) => cb(url);
    ipcRenderer.on("deep-link", handler);
    return () => ipcRenderer.removeListener("deep-link", handler);
  },
});

export type MarianaBridge = {
  detectInstallPath: () => Promise<string | null>;
  getInstallPath: () => Promise<string | null>;
  setInstallPath: (p: string) => Promise<void>;
  pickInstallPath: () => Promise<string | null>;
  listInstalled: () => Promise<InstalledMod[]>;
  setEnabled: (name: string, on: boolean) => Promise<void>;
  uninstall: (name: string) => Promise<void>;
  openModFolder: (name: string) => Promise<void>;
  openConfig: (name: string) => Promise<void>;
  installFromThunderstore: (ns: string, pkg: string, version?: string) => Promise<void>;
  fetchCommunityPackages: () => Promise<ThunderstorePackage[]>;
  fetchPackageDetail: (ns: string, pkg: string) => Promise<ThunderstorePackage>;
  loadRegistry: (forceRefresh?: boolean) => Promise<RegistryFile>;
  getSettings: () => Promise<Settings>;
  saveSettings: (s: Settings) => Promise<void>;
  scaffoldMod: (opts: ScaffoldOptions) => Promise<string>;
  onDeepLink: (cb: (url: string) => void) => () => void;
};

export interface InstalledMod {
  name: string;
  version: string | null;
  author: string | null;
  description: string | null;
  enabled: boolean;
  path: string;
  manifestPresent: boolean;
}

export interface ThunderstorePackage {
  name: string;
  full_name: string;
  owner: string;
  package_url: string;
  date_created: string;
  date_updated: string;
  rating_score: number;
  is_pinned: boolean;
  is_deprecated: boolean;
  has_nsfw_content: boolean;
  categories: string[];
  versions: Array<{
    name: string;
    version_number: string;
    description: string;
    icon: string;
    download_url: string;
    downloads: number;
    dependencies: string[];
  }>;
}

export interface RegistryFile {
  version: number;
  updated: string;
  categories: Array<{ id: string; label: string }>;
  mods: Array<{
    id: string;
    name: string;
    author: string;
    category: string;
    channel?: string;
    tags?: string[];
    description: string;
    thunderstore: { namespace: string; package: string; url: string };
    icon_url?: string | null;
    version_pinned?: string | null;
    mariana_min_version: string;
    dependencies?: string[];
    recommended?: boolean;
    added: string;
  }>;
}

export interface Settings {
  installPathOverride: string | null;
  registryUrl: string;
  theme: "dark" | "light";
  autoUpdate: boolean;
  channel: "stable" | "beta";
}

export interface ScaffoldOptions {
  name: string;
  author: string;
  template: "basic" | "item" | "options-panel";
  into?: string;
  noInstall?: boolean;
}
