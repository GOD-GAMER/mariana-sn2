import { useMemo, useState } from "react";
import { useQuery, useMutation, useQueryClient } from "@tanstack/react-query";
import { Search, Download, ExternalLink } from "lucide-react";
import { bridge } from "../lib/bridge";
import { useToasts } from "../components/ToastHost";
import { formatDownloads } from "../lib/format";

export default function Browse() {
  const qc = useQueryClient();
  const push = useToasts((s) => s.push);
  const [q, setQ] = useState("");

  const packages = useQuery({
    queryKey: ["thunderstore-list"],
    queryFn: () => bridge.fetchCommunityPackages(),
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
    const needle = q.trim().toLowerCase();
    const all = packages.data ?? [];
    const visible = all.filter((p) => !p.is_deprecated && !p.has_nsfw_content);
    if (!needle) return visible;
    return visible.filter(
      (p) =>
        p.name.toLowerCase().includes(needle) ||
        p.owner.toLowerCase().includes(needle) ||
        p.versions?.[0]?.description.toLowerCase().includes(needle),
    );
  }, [packages.data, q]);

  return (
    <div className="p-6">
      <div className="mb-6">
        <h1 className="text-2xl font-bold">Browse Thunderstore</h1>
        <p className="text-abyss-300 text-sm">
          Every SN2 mod published on Thunderstore. {packages.data?.length ?? 0} packages.
        </p>
      </div>

      <div className="mb-4 max-w-md relative">
        <Search className="h-4 w-4 absolute left-3 top-1/2 -translate-y-1/2 text-abyss-400" />
        <input
          value={q}
          onChange={(e) => setQ(e.target.value)}
          placeholder="Search packages…"
          className="w-full pl-9 pr-3 py-2 rounded-lg bg-abyss-900/60 border border-abyss-700/60 focus:outline-none focus:border-abyss-400 text-sm"
        />
      </div>

      {packages.isLoading && <div className="text-abyss-300">Loading packages…</div>}
      {packages.error && (
        <div className="glass p-4 text-coral-400 text-sm">
          Failed to fetch packages: {(packages.error as Error).message}
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-3">
        {filtered.slice(0, 100).map((p) => {
          const latest = p.versions?.[0];
          const ns = p.owner;
          const isInstalled = installedNames.has(p.name);
          return (
            <div key={p.full_name} className="glass p-3 flex gap-3 items-start">
              {latest?.icon ? (
                <img src={latest.icon} alt="" className="h-12 w-12 rounded-md object-cover" loading="lazy" />
              ) : (
                <div className="h-12 w-12 rounded-md bg-abyss-800" />
              )}
              <div className="flex-1 min-w-0">
                <div className="flex items-center gap-2">
                  <span className="font-medium truncate">{p.name}</span>
                  <span className="text-xs text-abyss-400">v{latest?.version_number}</span>
                </div>
                <div className="text-xs text-abyss-300">
                  by {p.owner} · {formatDownloads(latest?.downloads)} downloads
                </div>
                <p className="text-sm text-abyss-100 mt-1 line-clamp-2">
                  {latest?.description}
                </p>
              </div>
              <div className="flex flex-col gap-1">
                <button
                  className="btn-primary !px-3 !py-1.5 text-xs disabled:bg-abyss-700"
                  disabled={install.isPending || isInstalled}
                  onClick={() => install.mutate({ ns, pkg: p.name })}
                >
                  <Download className="h-3 w-3" />
                  {isInstalled ? "Installed" : "Install"}
                </button>
                <a className="btn-ghost !px-3 !py-1 text-xs" href={p.package_url} target="_blank" rel="noreferrer">
                  <ExternalLink className="h-3 w-3" />
                </a>
              </div>
            </div>
          );
        })}
      </div>
      {filtered.length > 100 && (
        <div className="text-abyss-400 text-xs mt-4">
          Showing first 100 of {filtered.length} matches — refine search to narrow.
        </div>
      )}
    </div>
  );
}
