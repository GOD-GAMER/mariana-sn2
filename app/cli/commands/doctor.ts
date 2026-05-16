import { existsSync } from "node:fs";
import path from "node:path";
import { findSn2InstallRoot } from "../../electron/services/steamLibrary.js";

export async function doctorCommand(): Promise<void> {
  const checks: Array<{ name: string; pass: boolean; detail: string }> = [];

  const root = await findSn2InstallRoot();
  checks.push({
    name: "Subnautica 2 install",
    pass: !!root,
    detail: root ?? "not detected — set --into manually or open the desktop app",
  });

  if (root) {
    const modsDir = path.join(root, "ue4ss", "Mods");
    checks.push({
      name: "UE4SS Mods/ directory",
      pass: existsSync(modsDir),
      detail: modsDir,
    });
    const mariana = path.join(modsDir, "Mariana", "Scripts", "main.lua");
    checks.push({
      name: "Mariana framework installed",
      pass: existsSync(mariana),
      detail: existsSync(mariana) ? mariana : "Mariana mod not found — install it via the desktop app",
    });
  }

  let failed = 0;
  for (const c of checks) {
    const tag = c.pass ? "✓" : "✗";
    console.log(`${tag} ${c.name}`);
    console.log(`    ${c.detail}`);
    if (!c.pass) failed++;
  }
  if (failed > 0) process.exit(1);
}
