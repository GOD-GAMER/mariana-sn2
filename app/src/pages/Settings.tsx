import { useEffect, useState } from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { FolderOpen, RefreshCw } from "lucide-react";
import { bridge } from "../lib/bridge";
import { useToasts } from "../components/ToastHost";
import type { Settings as SettingsType } from "../../electron/preload";

export default function Settings() {
  const qc = useQueryClient();
  const push = useToasts((s) => s.push);

  const { data } = useQuery({ queryKey: ["settings"], queryFn: () => bridge.getSettings() });
  const installPath = useQuery({
    queryKey: ["install-path-effective"],
    queryFn: async () => (await bridge.getInstallPath()) ?? bridge.detectInstallPath(),
  });

  const [draft, setDraft] = useState<SettingsType | null>(null);
  useEffect(() => { if (data && !draft) setDraft(data as SettingsType); }, [data, draft]);

  const save = useMutation({
    mutationFn: (s: SettingsType) => bridge.saveSettings(s),
    onSuccess: () => {
      push({ title: "Settings saved", kind: "success" });
      qc.invalidateQueries({ queryKey: ["settings"] });
      qc.invalidateQueries({ queryKey: ["registry"] });
    },
  });

  const refreshRegistry = useMutation({
    mutationFn: () => bridge.loadRegistry(true),
    onSuccess: () => {
      push({ title: "Registry refreshed", kind: "success" });
      qc.invalidateQueries({ queryKey: ["registry"] });
    },
  });

  if (!draft) return <div className="p-6 text-abyss-300">Loading…</div>;

  return (
    <div className="p-6 max-w-2xl">
      <h1 className="text-2xl font-bold mb-6">Settings</h1>

      <Section title="Subnautica 2 location">
        <div className="flex items-center gap-2">
          <code className="flex-1 px-3 py-2 rounded-lg bg-abyss-900/60 border border-abyss-700/60 text-xs truncate">
            {installPath.data ?? "(not detected)"}
          </code>
          <button
            className="btn-primary"
            onClick={async () => {
              const p = await bridge.pickInstallPath();
              if (p) qc.invalidateQueries({ queryKey: ["install-path-effective"] });
            }}
          >
            <FolderOpen className="h-4 w-4" /> Change
          </button>
        </div>
      </Section>

      <Section title="Curated registry">
        <label className="block text-sm text-abyss-200 mb-1">
          Registry URL (leave blank for the official one)
        </label>
        <input
          className="w-full px-3 py-2 rounded-lg bg-abyss-900/60 border border-abyss-700/60 text-sm"
          value={draft.registryUrl}
          onChange={(e) => setDraft({ ...draft, registryUrl: e.target.value })}
          placeholder="https://raw.githubusercontent.com/god-gamer/mariana-sn2/main/registry/mods-registry.json"
        />
        <div className="mt-3 flex items-center gap-3">
          <select
            className="px-3 py-2 rounded-lg bg-abyss-900/60 border border-abyss-700/60 text-sm"
            value={draft.channel}
            onChange={(e) => setDraft({ ...draft, channel: e.target.value as SettingsType["channel"] })}
          >
            <option value="stable">Stable</option>
            <option value="beta">Beta</option>
          </select>
          <button
            className="btn-ghost"
            onClick={() => refreshRegistry.mutate()}
            disabled={refreshRegistry.isPending}
          >
            <RefreshCw className={`h-4 w-4 ${refreshRegistry.isPending ? "animate-spin" : ""}`} />
            Refresh now
          </button>
        </div>
      </Section>

      <Section title="Updates">
        <label className="inline-flex items-center gap-2 text-sm">
          <input
            type="checkbox"
            checked={draft.autoUpdate}
            onChange={(e) => setDraft({ ...draft, autoUpdate: e.target.checked })}
            className="h-4 w-4 accent-coral-500"
          />
          Check for app updates on launch
        </label>
      </Section>

      <button className="btn-primary mt-2" onClick={() => save.mutate(draft)} disabled={save.isPending}>
        Save
      </button>
    </div>
  );
}

function Section({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <section className="glass p-4 mb-4">
      <h2 className="font-medium mb-3">{title}</h2>
      {children}
    </section>
  );
}
