import path from "node:path";
import fs from "node:fs/promises";
import { existsSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { findSn2InstallRoot } from "../../electron/services/steamLibrary.js";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const TEMPLATES_DIR = path.resolve(__dirname, "..", "templates");

const NAME_RE = /^[A-Za-z][A-Za-z0-9_]{0,63}$/;

export interface NewModOpts {
  template: "basic" | "item" | "options-panel";
  author: string;
  into?: string;
  install?: boolean;
  force?: boolean;
}

export interface ScaffoldArgs {
  name: string;
  author: string;
  template: NewModOpts["template"];
  destBase: string;
  force: boolean;
}

/**
 * CLI entrypoint for `mariana new-mod`. Commander's --no-install flag flips
 * the `install` field to false, hence the inverse default below.
 */
export async function newModCommand(name: string, opts: NewModOpts): Promise<void> {
  if (!NAME_RE.test(name)) {
    throw new Error(`invalid mod name: ${name} (alphanumeric + underscore, leading letter)`);
  }

  let destBase = opts.into;
  if (!destBase) {
    if (opts.install !== false) {
      const root = await findSn2InstallRoot();
      destBase = root ? path.join(root, "ue4ss", "Mods") : process.cwd();
    } else {
      destBase = process.cwd();
    }
  }

  await createMod({
    name,
    author: opts.author,
    template: opts.template,
    destBase,
    force: !!opts.force,
  });

  const finalPath = path.join(destBase, name);
  console.log(`✓ Created ${finalPath}`);
  console.log(`  Template: ${opts.template}`);
  console.log(`  Next: open Scripts/main.lua and start editing.`);
}

/**
 * Pure scaffolding logic, callable from the CLI or the Electron renderer.
 * Renders every template file with the placeholder substitutions below.
 */
export async function createMod(args: ScaffoldArgs): Promise<void> {
  const templateDir = path.join(TEMPLATES_DIR, args.template);
  if (!existsSync(templateDir)) {
    throw new Error(`unknown template: ${args.template}`);
  }
  const dest = path.join(args.destBase, args.name);
  if (existsSync(dest) && !args.force) {
    throw new Error(`destination exists: ${dest} (pass --force to overwrite)`);
  }
  await fs.mkdir(dest, { recursive: true });

  await copyRendered(templateDir, dest, {
    "{{NAME}}":       args.name,
    "{{NAME_LOWER}}": args.name.toLowerCase(),
    "{{AUTHOR}}":     args.author,
    "{{DATE}}":       new Date().toISOString().slice(0, 10),
  });
}

async function copyRendered(
  srcDir: string,
  destDir: string,
  vars: Record<string, string>,
): Promise<void> {
  const entries = await fs.readdir(srcDir, { withFileTypes: true });
  for (const ent of entries) {
    const src = path.join(srcDir, ent.name);
    const renderedName = renderString(ent.name, vars);
    const dst = path.join(destDir, renderedName);
    if (ent.isDirectory()) {
      await fs.mkdir(dst, { recursive: true });
      await copyRendered(src, dst, vars);
    } else {
      const raw = await fs.readFile(src, "utf8");
      await fs.writeFile(dst, renderString(raw, vars), "utf8");
    }
  }
}

function renderString(s: string, vars: Record<string, string>): string {
  let out = s;
  for (const [k, v] of Object.entries(vars)) {
    out = out.split(k).join(v);
  }
  return out;
}
