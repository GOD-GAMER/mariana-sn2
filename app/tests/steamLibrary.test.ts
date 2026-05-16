import { describe, it, expect } from "vitest";
import { _internals } from "../electron/services/steamLibrary";

describe("parseLibraryFolders", () => {
  it("extracts paths from a libraryfolders.vdf snippet", () => {
    const vdf = `
"libraryfolders"
{
    "0"
    {
        "path"      "C:\\\\Program Files (x86)\\\\Steam"
        "apps"      { "1234" "100" }
    }
    "1"
    {
        "path"      "D:\\\\Games\\\\SteamLibrary"
        "apps"      { "5678" "200" }
    }
}`;
    const paths = _internals.parseLibraryFolders(vdf);
    expect(paths).toContain("C:\\Program Files (x86)\\Steam");
    expect(paths).toContain("D:\\Games\\SteamLibrary");
  });

  it("returns empty array for malformed input", () => {
    expect(_internals.parseLibraryFolders("not a vdf file")).toEqual([]);
  });
});
