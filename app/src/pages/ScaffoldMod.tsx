import { useState } from "react";
import { useMutation } from "@tanstack/react-query";
import { Wand2, CheckCircle2 } from "lucide-react";
import { bridge } from "../lib/bridge";
import { useToasts } from "../components/ToastHost";

type Template = "basic" | "item" | "options-panel";

const TEMPLATES: Array<{ id: Template; label: string; desc: string }> = [
  { id: "basic",          label: "Basic",          desc: "Minimal main.lua + manifest. Best starting point." },
  { id: "item",           label: "Item registration", desc: "Defines a custom item using Mariana.Items." },
  { id: "options-panel",  label: "Options panel",   desc: "Builds an in-game options page with Mariana.Options." },
];

export default function ScaffoldMod() {
  const push = useToasts((s) => s.push);
  const [name,   setName]     = useState("MyMod");
  const [author, setAuthor]   = useState("YourName");
  const [tpl,    setTpl]      = useState<Template>("basic");
  const [installLocal, setLocal] = useState(true);
  const [createdPath, setCreatedPath] = useState<string | null>(null);

  const create = useMutation({
    mutationFn: () =>
      bridge.scaffoldMod({ name, author, template: tpl, noInstall: !installLocal }),
    onSuccess: (p) => {
      setCreatedPath(p);
      push({ title: "Mod scaffolded", body: p, kind: "success" });
    },
    onError: (e: Error) =>
      push({ title: "Scaffold failed", body: e.message, kind: "error" }),
  });

  return (
    <div className="p-6 max-w-2xl">
      <div className="mb-6">
        <h1 className="text-2xl font-bold flex items-center gap-2">
          <Wand2 className="h-5 w-5 text-coral-400" /> New Mod
        </h1>
        <p className="text-abyss-300 text-sm">
          Scaffold a working Mariana mod in seconds. The basic template is enough to get a mod loading and printing to the UE4SS console.
        </p>
      </div>

      <section className="glass p-4 mb-4 space-y-3">
        <Field label="Mod name">
          <input
            value={name}
            onChange={(e) => setName(e.target.value.replace(/[^A-Za-z0-9_]/g, ""))}
            className="w-full px-3 py-2 rounded-lg bg-abyss-900/60 border border-abyss-700/60 text-sm"
          />
        </Field>
        <Field label="Author">
          <input
            value={author}
            onChange={(e) => setAuthor(e.target.value)}
            className="w-full px-3 py-2 rounded-lg bg-abyss-900/60 border border-abyss-700/60 text-sm"
          />
        </Field>
      </section>

      <section className="glass p-4 mb-4">
        <div className="font-medium mb-3">Template</div>
        <div className="grid grid-cols-1 sm:grid-cols-3 gap-2">
          {TEMPLATES.map((t) => (
            <button
              key={t.id}
              onClick={() => setTpl(t.id)}
              className={`text-left p-3 rounded-lg border transition-colors ${
                tpl === t.id
                  ? "border-coral-400 bg-coral-500/10"
                  : "border-abyss-700/60 hover:border-abyss-500"
              }`}
            >
              <div className="font-medium text-sm">{t.label}</div>
              <div className="text-xs text-abyss-300 mt-1">{t.desc}</div>
            </button>
          ))}
        </div>
      </section>

      <section className="glass p-4 mb-4">
        <label className="inline-flex items-center gap-2 text-sm">
          <input
            type="checkbox"
            checked={installLocal}
            onChange={(e) => setLocal(e.target.checked)}
            className="h-4 w-4 accent-coral-500"
          />
          Drop directly into the SN2 Mods folder (uncheck to scaffold next to the app)
        </label>
      </section>

      <button
        className="btn-primary"
        disabled={!name || create.isPending}
        onClick={() => create.mutate()}
      >
        <Wand2 className="h-4 w-4" /> Create mod
      </button>

      {createdPath && (
        <div className="mt-4 glass p-3 flex items-center gap-2 text-sm text-emerald-400">
          <CheckCircle2 className="h-4 w-4" />
          <code className="truncate">{createdPath}</code>
        </div>
      )}
    </div>
  );
}

function Field({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <label className="block">
      <div className="text-sm text-abyss-200 mb-1">{label}</div>
      {children}
    </label>
  );
}
