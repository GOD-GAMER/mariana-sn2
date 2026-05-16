import { useQuery, useMutation, useQueryClient } from "@tanstack/react-query";
import { Trash2, FolderOpen, Settings as SettingsIcon } from "lucide-react";
import { bridge } from "../lib/bridge";
import { useToasts } from "../components/ToastHost";

export default function Installed() {
  const qc = useQueryClient();
  const push = useToasts((s) => s.push);

  const { data: mods = [], isLoading, error } = useQuery({
    queryKey: ["installed"],
    queryFn: () => bridge.listInstalled(),
  });

  const toggle = useMutation({
    mutationFn: (v: { name: string; on: boolean }) => bridge.setEnabled(v.name, v.on),
    onSuccess: () => qc.invalidateQueries({ queryKey: ["installed"] }),
  });

  const remove = useMutation({
    mutationFn: (name: string) => bridge.uninstall(name),
    onSuccess: (_d, name) => {
      push({ title: "Uninstalled", body: name, kind: "success" });
      qc.invalidateQueries({ queryKey: ["installed"] });
    },
    onError: (e: Error, name) =>
      push({ title: `Uninstall failed: ${name}`, body: e.message, kind: "error" }),
  });

  return (
    <div className="p-6">
      <div className="mb-6">
        <h1 className="text-2xl font-bold">Installed mods</h1>
        <p className="text-abyss-300 text-sm">
          {mods.length} mod{mods.length === 1 ? "" : "s"} in your Mods/ folder. Changes apply on next game launch.
        </p>
      </div>

      {isLoading && <div className="text-abyss-300">Scanning…</div>}
      {error && (
        <div className="glass p-4 text-coral-400 text-sm">
          {(error as Error).message}
        </div>
      )}

      <div className="space-y-2">
        {mods.map((m) => (
          <div key={m.name} className="glass p-4 flex items-center gap-4">
            <div className="flex-1 min-w-0">
              <div className="flex items-center gap-2">
                <span className="font-medium">{m.name}</span>
                {m.version && <span className="pill">v{m.version}</span>}
                {!m.manifestPresent && <span className="pill text-coral-400 border-coral-400/40">no manifest</span>}
              </div>
              {m.author && <div className="text-xs text-abyss-300">by {m.author}</div>}
              {m.description && (
                <p className="text-sm text-abyss-100 mt-1 line-clamp-2">{m.description}</p>
              )}
            </div>
            <label className="inline-flex items-center gap-2 text-sm">
              <input
                type="checkbox"
                checked={m.enabled}
                onChange={(e) => toggle.mutate({ name: m.name, on: e.target.checked })}
                className="h-4 w-4 accent-coral-500"
              />
              {m.enabled ? "Enabled" : "Disabled"}
            </label>
            <button className="btn-ghost" onClick={() => bridge.openConfig(m.name)}>
              <SettingsIcon className="h-4 w-4" />
            </button>
            <button className="btn-ghost" onClick={() => bridge.openModFolder(m.name)}>
              <FolderOpen className="h-4 w-4" />
            </button>
            <button
              className="btn-ghost hover:text-coral-400"
              onClick={() => remove.mutate(m.name)}
              disabled={remove.isPending}
            >
              <Trash2 className="h-4 w-4" />
            </button>
          </div>
        ))}
        {!isLoading && mods.length === 0 && (
          <div className="glass p-6 text-center text-abyss-300">
            No mods installed yet — head to <b>Discover</b> to add some.
          </div>
        )}
      </div>
    </div>
  );
}
