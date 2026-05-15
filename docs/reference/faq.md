# FAQ

Frequently-asked questions, with short answers.

---

### Q: Why "Mariana"?

A: The **Mariana Trench** is the deepest part of Earth's oceans. Subnautica
is an ocean-exploration game. The name fits, and it doesn't collide with
any existing UE5 mod framework.

---

### Q: Will this work on Subnautica 1?

A: **No.** SN1 is built on Unity. Mariana targets UE5 via UE4SS. For SN1,
use [Nautilus](https://github.com/SubnauticaModding/Nautilus).

---

### Q: Will Mariana work in multiplayer?

A: Inventory / item registration runs entirely client-side, so cosmetic
mods should work. Anything that affects authoritative game state
(`Server` UFunctions) won't replicate unless you're the host. SN2's
multiplayer architecture is still evolving — expect breakage with major
patches.

---

### Q: Does Mariana support Linux / Proton?

A: UE4SS is Windows-only as of v3. Mariana inherits that constraint.
Proton users have reported partial UE4SS function on a per-game basis;
your mileage may vary.

---

### Q: Does Mariana require the game to be cracked or modified?

A: No. Mariana is a **client-side runtime modification**, not a code
patch. The Subnautica 2 executable is untouched. UE4SS injects a DLL at
load time via the `dwmapi.dll` proxy.

---

### Q: Will mods break when Subnautica 2 updates?

A: **Probably, yes** — for any update that changes UFunction names or
struct layouts. Mariana mitigates this with multi-candidate class
lookups, so most mods will degrade gracefully (warning logs, no crash).
Re-run the SDK dump after each game patch and re-publish your mod.

---

### Q: Can I use Mariana in a commercial product?

A: Mariana is **GPL-3.0-or-later**. If you ship a derivative work it
must also be GPL-licensed and source-available. If you only ship a mod
that *consumes* the API (without redistributing Mariana's source), it
doesn't need to be GPL — but **check with a lawyer** if you're unsure.
Subnautica 2's own EULA likely prohibits commercial mods entirely.

---

### Q: Why two languages (Lua + C++)?

A: Lua is fast to iterate and easy for modders. C++ is needed for
hot paths (high-frequency hooks, per-tick) and direct UE5 API access.
Mariana uses C++ sparingly — the [MarianaCPP](../../MarianaCPP/)
companion is optional.

---

### Q: Why the multi-candidate class lookup?

A: When this framework was first written, the live SN2 class names
weren't known. Multi-candidate lists let the framework keep working
across game builds even when a class gets renamed — the watcher rewrites
the leading entry once a fresh SDK dump confirms it, and the rest serve
as a safety net for future renames.

---

### Q: Why doesn't Items.Define show my item in-game yet?

A: Item *registration* happens in mod-side code immediately, but the
**injection into SN2's data tables** requires the right inventory /
crafting subsystem class to be found. Until the SDK dump confirms the
exact UFunction, the injector is best-effort. Run the dump (see
[guides/sdk-generation.md](../guides/sdk-generation.md)) to wire it up.

---

### Q: Can I see what's in the game's inventory at runtime?

A: Yes:

```lua
RegisterConsoleCommandHandler("dump_inv", function()
    for _, inv in ipairs(FindAllOf("UWEInventoryComponent") or {}) do
        print(("%s  Max=%d"):format(inv:GetFullName(), inv.MaxItems))
    end
    return true
end)
```

Bind it to a key with `RegisterKeyBind(Key.F12, …)` if the console
isn't working.

---

### Q: How do I report a bug in Mariana itself?

A: Open an issue on the GitHub repo with:
1. Your `UE4SS.log` (the section from `Setting up mods...` onwards).
2. Your `mods.txt`.
3. Your `UE4SS-settings.ini`.
4. SN2 build (`version.json`).
5. Steps to reproduce.

---

### Q: How was this project built?

A: It was built in partnership with **Anthropic Claude** (model
`claude-opus-4-7`). The human author drove the scope and tested every
change in the live game; Claude wrote the code and docs. See
[CREDITS.md](../../CREDITS.md) for the full disclosure.

---

### Q: Will there be a graphical mod browser?

A: Maybe. Right now Thunderstore + r2modman handles install/uninstall
well. If a SN2-specific mod manager is wanted, it would live in its
own repo, not this one.

---

### Q: Why GPL-3.0 instead of MIT?

A: GPL keeps derivative frameworks open. If a closed-source competitor
forks Mariana and re-publishes, GPL forces them to publish source too.
For a community modding framework, that's the right tradeoff. Modders
building on top can still publish under any license they like as long
as they don't redistribute Mariana's code.
