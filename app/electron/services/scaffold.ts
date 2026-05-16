import path from "node:path";
import fs from "node:fs/promises";
import { createMod, type ScaffoldArgs } from "../../cli/commands/newMod.js";

export interface ScaffoldRequest {
  name: string;
  author: string;
  template: "basic" | "item" | "options-panel";
  into?: string;
  noInstall?: boolean;
  installRoot?: string;
}

export async function scaffoldMod(req: ScaffoldRequest): Promise<string> {
  const destBase =
    req.into ??
    (req.noInstall || !req.installRoot
      ? process.cwd()
      : path.join(req.installRoot, "ue4ss", "Mods"));

  const args: ScaffoldArgs = {
    name: req.name,
    author: req.author,
    template: req.template,
    destBase,
    force: false,
  };
  await createMod(args);
  return path.join(destBase, req.name);
}

// Helper used by both UI and CLI to ensure templates resolve to the same
// shared directory regardless of caller.
export async function templatesRoot(): Promise<string> {
  return path.join(__dirname, "..", "..", "cli", "templates");
}

// Re-export for callers that want raw fs ops on scaffolded files.
export const _fs = fs;
