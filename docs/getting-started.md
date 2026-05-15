# Getting started with Mariana

This is a five-minute orientation for someone who has just installed Mariana
and wants to understand what's where. If you haven't installed yet, see
[installation.md](installation.md) first.

---

## The mental model

```
┌────────────────────────────────────────────────────┐
│  Your mod                                          │
│      ↓ uses                                        │
│  Mariana (Lua API in this repo)                    │
│      ↓ uses                                        │
│  UE4SS (Lua runtime + UObject access)              │
│      ↓ hooks into                                  │
│  Subnautica 2 game process (UE 5.6)                │
└────────────────────────────────────────────────────┘
```

You write Lua. Mariana provides the friendly API (`Items.Define`,
`Crafting.SetRecipe`, etc). Mariana sits on UE4SS, which is the actual
glue into Unreal. The game process is what you affect.

---

## A mod is just a folder

```
<game>\Binaries\Win64\ue4ss\Mods\YourMod\
└─ Scripts\
   └─ main.lua          ← UE4SS auto-runs this when the mod is enabled
```

…plus a line `YourMod : 1` in `ue4ss/Mods/mods.txt`. That's it.

A minimal `main.lua`:

```lua
print("[YourMod] loaded")
```

Launch the game and you'll see `[Lua] [YourMod] loaded` in the UE4SS log.

---

## Talking to Mariana

Each UE4SS mod has its own **isolated Lua state** — globals from one mod
are *not* visible to another. So Mariana publishes a global table called
`Mariana` inside its own state, and consumer mods get at it by waiting
for the right lifecycle hook to fire and then reading the global *that
the host injects at hook-time* via the UE4SS shared API.

The simplest pattern that works everywhere is:

```lua
RegisterInitGameStatePostHook(function()
    -- Wait until Mariana has bootstrapped its global before reading it.
    if not Mariana then
        print("[YourMod] Mariana not loaded — make sure Mariana is enabled in mods.txt")
        return
    end

    local Items    = Mariana.Items
    local Crafting = Mariana.Crafting
    -- … your mod logic …
end)
```

> Heads-up: in current UE4SS builds, `Mariana` is *not* visible to other
> mods through a shared Lua state — each mod has its own state. The
> recommended pattern for cross-mod use is documented in
> [guides/cross-mod.md](guides/cross-mod.md). For simple in-engine tweaks
> (like the StackAll sample), you don't need Mariana at all and can hit
> UE4SS directly via `FindAllOf`, `RegisterHook`, etc.

---

## Three useful hooks

| Hook | When it fires | Use for |
| --- | --- | --- |
| `RegisterInitGameStatePostHook` | When the game state for a level is created (level load, new game) | Anything that needs UObjects to exist |
| `RegisterLoadMapPostHook` | After any new map streams in | Re-applying patches when terrain loads |
| `RegisterBeginPlayPostHook` | Per actor, as each one's `BeginPlay` runs | Catching player spawn / item spawn |

These are UE4SS primitives — Mariana's `Mariana.Events.On("OnGameStart", …)`
wraps the first one with a friendlier name.

Full list at [docs/lifecycle.md](lifecycle.md).

---

## Where to go next

- Want to actually write a mod? → [guides/first-mod.md](guides/first-mod.md)
- Want to know what `Mariana.Foo` exposes? → [api/](api/)
- Want to understand how class lookups work? → [architecture.md](architecture.md)
- Want to read a real working mod? → [`examples/StackAll`](../examples/StackAll/)

---

## A note on logging

`print("[YourMod] …")` writes to:

- The UE4SS GUI console (floating window on screen)
- `Win64/ue4ss/UE4SS.log` (text file, append-only)
- `stdout` if UE4SS's external console is enabled

For the StackAll sample we write to a separate file
(`Mods/StackAll/StackAll.log`) so the user can scroll it normally in
Notepad — the UE4SS GUI console scrollback is limited. You can do the
same in your mod using Lua's `io.open(…)`.
