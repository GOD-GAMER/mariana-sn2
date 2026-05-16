import { describe, it, expect, beforeEach, afterEach } from "vitest";
import fs from "node:fs/promises";
import path from "node:path";
import os from "node:os";
import { setEnabled, readEnabledSet, uninstall } from "../electron/services/ue4ssMods";

let modsDir: string;

beforeEach(async () => {
  modsDir = await fs.mkdtemp(path.join(os.tmpdir(), "mariana-mods-"));
});

afterEach(async () => {
  await fs.rm(modsDir, { recursive: true, force: true });
});

describe("ue4ssMods", () => {
  it("setEnabled appends a missing entry", async () => {
    await setEnabled(modsDir, "Mariana", true);
    const text = await fs.readFile(path.join(modsDir, "mods.txt"), "utf8");
    expect(text).toContain("Mariana : 1");
  });

  it("setEnabled toggles an existing entry without disturbing comments", async () => {
    await fs.writeFile(
      path.join(modsDir, "mods.txt"),
      "; preamble comment\nMariana : 1\nOther : 1\n",
      "utf8",
    );
    await setEnabled(modsDir, "Mariana", false);
    const text = await fs.readFile(path.join(modsDir, "mods.txt"), "utf8");
    expect(text).toContain("; preamble comment");
    expect(text).toContain("Mariana : 0");
    expect(text).toContain("Other : 1");
  });

  it("readEnabledSet ignores disabled and commented lines", async () => {
    await fs.writeFile(
      path.join(modsDir, "mods.txt"),
      "; head\nA : 1\nB : 0\n; C : 1\nD : 1\n",
      "utf8",
    );
    const enabled = await readEnabledSet(modsDir);
    expect(enabled.has("A")).toBe(true);
    expect(enabled.has("D")).toBe(true);
    expect(enabled.has("B")).toBe(false);
    expect(enabled.has("C")).toBe(false);
  });

  it("uninstall moves a mod into .trash/ and clears its mods.txt entry", async () => {
    const target = path.join(modsDir, "ToRemove");
    await fs.mkdir(target);
    await fs.writeFile(path.join(target, "manifest.json"), "{}", "utf8");
    await setEnabled(modsDir, "ToRemove", true);
    await uninstall(modsDir, "ToRemove");

    expect(
      await fs.access(target).then(() => true).catch(() => false),
    ).toBe(false);

    const trash = await fs.readdir(path.join(modsDir, ".trash"));
    expect(trash.some((n) => n.endsWith("ToRemove"))).toBe(true);

    const text = await fs.readFile(path.join(modsDir, "mods.txt"), "utf8");
    expect(text).not.toContain("ToRemove");
  });
});
