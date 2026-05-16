#!/usr/bin/env tsx
/**
 * Validates a curated mods-registry.json file against the Zod schema.
 * Used by CI (registry-validate.yml) and locally via `npm run validate-registry`.
 *
 * Exit codes: 0 on success, 1 on validation failure.
 */
import fs from "node:fs";
import path from "node:path";
import { RegistryFileSchema } from "./registry-schema.js";

const file = process.argv[2];
if (!file) {
  console.error("usage: validate-registry <path-to-registry.json>");
  process.exit(2);
}

const abs = path.resolve(file);
const raw = JSON.parse(fs.readFileSync(abs, "utf8"));
const result = RegistryFileSchema.safeParse(raw);

if (!result.success) {
  console.error(`registry validation FAILED for ${abs}`);
  for (const issue of result.error.issues) {
    console.error(`  ${issue.path.join(".") || "<root>"}: ${issue.message}`);
  }
  process.exit(1);
}

console.log(
  `registry OK — ${result.data.mods.length} mod(s), ` +
  `${result.data.categories.length} categor(ies), updated ${result.data.updated}`,
);
