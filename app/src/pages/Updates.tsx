import { useMemo } from "react";
import { useQuery, useMutation, useQueryClient } from "@tanstack/react-query";
import { ArrowUpCircle } from "lucide-react";
import { bridge } from "../lib/bridge";
import { useToasts } from "../components/ToastHost";

function compareVersions(a: string, b: string): number {
  const pa = a.split(".").map(Number);
  const pb = b.split(".").map(Number);
  for (let i = 0; i < Math.max(pa.length, pb.length); i++) {
    const da = pa[i] ?? 0;
    const db = pb[i] ?? 0;
    if (da !== db) return da - db;
  }
  return 0;
}

export default function Updates() {
  const qc = useQueryClient();
  const push = useToasts((s) => s.push);

  const installed = useQuery({
    queryKey: ["installed"],
    queryFn: () => bridge.listInstalled(),
  });

  const packages = useQuery({
    queryKey: ["thunderstore-list"],
    queryFn: () => bridge.fetchCommunityPackages(),
  });

  const updates = useMemo(() => {
    if (!installed.data || !packages.data) return [];
    return installed.data
      .map((m) => {
        const pkg = packages.data.find((p) => p.name === m.name);
        const latest = pkg?.versions?.[0]?.version_number;
        if (!m.version || !latest) return null;
        return compareVersions(m.version, latest) < 0
          ? { mod: m, latest, ns: pkg!.owner }
          : null;
      })
      .filter((x): x is NonNullable<typeof x> => x !== null);
  }, [installed.data, packages.data]);

  const update = useMutation({
    mutationFn: (v: { ns: string; name: string }) =>
      bridge.installFromThunderstore(v.ns, v.name),
    onSuccess: (_d, v) => {
      push({ title: "Updated", body: v.name, kind: "success" });
      qc.invalidateQueries({ queryKey: ["installed"] });
    },
    onError: (e: Error, v) =>
      push({ title: `Update failed: ${v.name}`, body: e.message, kind: "error" }),
  });

  return (
    <div className="p-6">
      <div className="mb-6 flex items-center justify-between">
        <div>
          <h1 className="text-2xl font-bold">Updates</h1>
          <p className="text-abyss-300 text-sm">
            {updates.length} update{updates.length === 1 ? "" : "s"} available.
          </p>
        </div>
        {updates.length > 0 && (
          <button
            className="btn-primary"
            disabled={update.isPending}
            onClick={() => {
              updates.forEach((u) =>
                update.mutate({ ns: u.ns, name: u.mod.name }),
              );
            }}
          >
            <ArrowUpCircle className="h-4 w-4" /> Update all
          </button>
        )}
      </div>

      <div className="space-y-2">
        {updates.map((u) => (
          <div key={u.mod.name} className="glass p-3 flex items-center gap-3">
            <div className="flex-1 min-w-0">
              <div className="font-medium">{u.mod.name}</div>
              <div className="text-xs text-abyss-300">
                Installed v{u.mod.version} → Latest v{u.latest}
              </div>
            </div>
            <button
              className="btn-primary !px-3 !py-1.5 text-xs"
              disabled={update.isPending}
              onClick={() => update.mutate({ ns: u.ns, name: u.mod.name })}
            >
              Update
            </button>
          </div>
        ))}
        {!installed.isLoading && updates.length === 0 && (
          <div className="text-abyss-300 text-sm">All installed mods are up to date.</div>
        )}
      </div>
    </div>
  );
}
