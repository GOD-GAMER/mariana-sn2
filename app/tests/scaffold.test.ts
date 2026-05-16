import { describe, it, expect, beforeEach, afterEach } from "vitest";
import fs from "node:fs/promises";
import path from "node:path";
import os from "node:os";
import { createMod } from "../cli/commands/newMod";

let tmp: string;

beforeEach(async () => {
  tmp = await fs.mkdtemp(path.join(os.tmpdir(), "mariana-scaffold-"));
});

afterEach(async () => {
  await fs.rm(tmp, { recursive: true, force: true });
});

describe("createMod", () => {
  it("writes a basic template with substitutions applied", async () => {
    await createMod({
      name: "HelloMariana",
      author: "Test Author",
      template: "basic",
      destBase: tmp,
      force: false,
    });

    const root = path.join(tmp, "HelloMariana");
    const main = await fs.readFile(path.join(root, "Scripts", "main.lua"), "utf8");
    expect(main).toContain("local MOD_ID = \"HelloMariana\"");
    expect(main).toContain("hellomariana_status");

    const manifest = JSON.parse(
      await fs.readFile(path.join(root, "manifest.json"), "utf8"),
    );
    expect(manifest.name).toBe("HelloMariana");
    expect(manifest.dependencies).toContain("MarianaTeam-Mariana-1.1.0");

    const readme = await fs.readFile(path.join(root, "README.md"), "utf8");
    expect(readme).toContain("Test Author");
  });

  it("refuses to overwrite an existing destination unless force=true", async () => {
    await createMod({
      name: "ExistingMod", author: "A", template: "basic",
      destBase: tmp, force: false,
    });
    await expect(
      createMod({
        name: "ExistingMod", author: "A", template: "basic",
        destBase: tmp, force: false,
      }),
    ).rejects.toThrow(/destination exists/);
  });

  it("supports the item template", async () => {
    await createMod({
      name: "RelicMod", author: "X", template: "item",
      destBase: tmp, force: false,
    });
    const main = await fs.readFile(
      path.join(tmp, "RelicMod", "Scripts", "main.lua"), "utf8",
    );
    expect(main).toContain("Items.Define(\"relicmod_relic\"");
  });

  it("supports the options-panel template", async () => {
    await createMod({
      name: "PanelMod", author: "X", template: "options-panel",
      destBase: tmp, force: false,
    });
    const main = await fs.readFile(
      path.join(tmp, "PanelMod", "Scripts", "main.lua"), "utf8",
    );
    expect(main).toContain("Options.AddToggle");
    expect(main).toContain("Options.AddSlider");
    expect(main).toContain("Options.AddDropdown");
  });
});
