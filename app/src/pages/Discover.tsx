import { useMemo, useState } from "react";
import { useQuery, useMutation, useQueryClient } from "@tanstack/react-query";
import { Search } from "lucide-react";
import { bridge } from "../lib/bridge";
import ModCard from "../components/ModCard";
import { useToasts } from "../components/ToastHost";

export default function Discover() {
  const qc = useQueryClient();
  const push = useToasts((s) => s.push);
  const [q, setQ] = useState("");
  const [activeCat, setActiveCat] = useState<string>("all");

  const registry = useQuery({
    queryKey: ["registry"],
    queryFn: () => bridge.loadRegistry(false),
  });

  const installed = useQuery({
    queryKey: ["installed"],
    queryFn: () => bridge.listInstalled().catch(() => []),
  });

  const install = useMutation({
    mutationFn: (m: { ns: string; pkg: string }) =>
      bridge.installFromThunderstore(m.ns, m.pkg),
    onSuccess: (_d, vars) => {
      push({ title: "Installed", body: `${vars.pkg} is ready.`, kind: "success" });
      qc.invalidateQueries({ queryKey: ["installed"] });
    },
    onError: (e: Error, vars) =>
      push({ title: `Install failed: ${vars.pkg}`, body: e.message, kind: "error" }),
  });

  const installedNames = useMemo(
    () => new Set((installed.data ?? []).map((m) => m.name)),
    [installed.data],
  );

  const filtered = useMemo(() => {
    if (!registry.data) return [];
    const needle = q.trim().toLowerCase();
    return registry.data.mods.filter((m) => {
      if (activeCat !== "all" && m.category !== activeCat) return false;
      if (!needle) return true;
      return (
        m.name.toLowerCase().includes(needle) ||
        m.author.toLowerCase().includes(needle) ||
        m.description.toLowerCase().includes(needle) ||
        (m.tags ?? []).some((t) => t.toLowerCase().includes(needle))
      );
    });
  }, [registry.data, q, activeCat]);

  const recommended = useMemo(
    () => filtered.filter((m) => m.recommended),
    [filtered],
  );

  return (
    <div className="p-6">
      <div className="mb-6">
        <h1 className="text-2xl font-bold">Discover mods</h1>
        <p className="text-abyss-300 text-sm">
          Hand-picked recommendations from the Mariana team.
          {registry.data?.updated && (
            <span className="text-abyss-400"> · Updated {registry.data.updated}</span>
          )}
        </p>
      </div>

      <div className="flex items-center gap-3 mb-4">
        <div className="relative flex-1 max-w-md">
          <Search className="h-4 w-4 absolute left-3 top-1/2 -translate-y-1/2 text-abyss-400" />
          <input
            value={q}
            onChange={(e) => setQ(e.target.value)}
            placeholder="Search recommendations…"
            className="w-full pl-9 pr-3 py-2 rounded-lg bg-abyss-900/60 border border-abyss-700/60 focus:outline-none focus:border-abyss-400 text-sm"
          />
        </div>
        <div className="flex flex-wrap gap-1">
          <CategoryChip active={activeCat === "all"} onClick={() => setActiveCat("all")}>All</CategoryChip>
          {registry.data?.categories.map((c) => (
            <CategoryChip
              key={c.id}
              active={activeCat === c.id}
              onClick={() => setActiveCat(c.id)}
            >
              {c.label}
            </CategoryChip>
          ))}
        </div>
      </div>

      {registry.isLoading && <SkeletonGrid />}
      {registry.error && (
        <div className="glass p-4 text-coral-400 text-sm">
          Failed to load registry: {(registry.error as Error).message}
        </div>
      )}

      {recommended.length > 0 && q === "" && activeCat === "all" && (
        <>
          <h2 className="text-sm uppercase tracking-wide text-abyss-300 mb-2">Recommended</h2>
          <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4 mb-6">
            {recommended.map((m) => (
              <ModCard
                key={m.id}
                mod={m}
                installed={installedNames.has(m.thunderstore.package)}
                busy={install.isPending && install.variables?.pkg === m.thunderstore.package}
                onInstall={() =>
                  install.mutate({ ns: m.thunderstore.namespace, pkg: m.thunderstore.package })
                }
              />
            ))}
          </div>
        </>
      )}

      <h2 className="text-sm uppercase tracking-wide text-abyss-300 mb-2">
        {q || activeCat !== "all" ? "Matches" : "All curated mods"}
      </h2>
      <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
        {filtered.map((m) => (
          <ModCard
            key={m.id}
            mod={m}
            installed={installedNames.has(m.thunderstore.package)}
            busy={install.isPending && install.variables?.pkg === m.thunderstore.package}
            onInstall={() =>
              install.mutate({ ns: m.thunderstore.namespace, pkg: m.thunderstore.package })
            }
          />
        ))}
      </div>
      {!registry.isLoading && filtered.length === 0 && (
        <div className="text-abyss-300 text-sm">No mods match your filters.</div>
      )}
    </div>
  );
}

function CategoryChip({ children, active, onClick }: { children: React.ReactNode; active: boolean; onClick: () => void }) {
  return (
    <button
      onClick={onClick}
      className={`px-3 py-1 rounded-full text-xs font-medium transition-colors ${
        active ? "bg-coral-500 text-white" : "bg-abyss-900/60 text-abyss-200 hover:bg-abyss-800"
      }`}
    >
      {children}
    </button>
  );
}

function SkeletonGrid() {
  return (
    <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
      {Array.from({ length: 6 }).map((_, i) => (
        <div key={i} className="glass p-4 h-44 animate-pulse" />
      ))}
    </div>
  );
}
