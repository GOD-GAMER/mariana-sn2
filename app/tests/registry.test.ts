import { describe, it, expect } from "vitest";
import fs from "node:fs";
import path from "node:path";
import { RegistryFileSchema } from "../shared/registry-schema";

describe("curated registry", () => {
  it("validates against the Zod schema", () => {
    const file = path.resolve(__dirname, "..", "..", "registry", "mods-registry.json");
    const raw = JSON.parse(fs.readFileSync(file, "utf8"));
    const parsed = RegistryFileSchema.safeParse(raw);
    if (!parsed.success) {
      console.error(parsed.error.issues);
    }
    expect(parsed.success).toBe(true);
  });

  it("uses unique mod ids", () => {
    const file = path.resolve(__dirname, "..", "..", "registry", "mods-registry.json");
    const raw = JSON.parse(fs.readFileSync(file, "utf8"));
    const ids = new Set<string>();
    for (const m of raw.mods) {
      expect(ids.has(m.id)).toBe(false);
      ids.add(m.id);
    }
  });
});
