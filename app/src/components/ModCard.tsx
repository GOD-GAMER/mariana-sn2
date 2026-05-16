import { Download, ExternalLink, Star } from "lucide-react";
import type { RegistryFile } from "../../electron/preload";

interface Props {
  mod: RegistryFile["mods"][number];
  installed: boolean;
  busy: boolean;
  onInstall: () => void;
}

export default function ModCard({ mod, installed, busy, onInstall }: Props) {
  return (
    <div className="glass p-4 flex flex-col h-full hover:border-abyss-400/50 transition-colors">
      <div className="flex items-start gap-3 mb-2">
        {mod.icon_url ? (
          <img
            src={mod.icon_url}
            alt=""
            className="h-12 w-12 rounded-md object-cover bg-abyss-800"
            loading="lazy"
          />
        ) : (
          <div className="h-12 w-12 rounded-md bg-gradient-to-br from-abyss-700 to-abyss-900 flex items-center justify-center text-abyss-300 font-bold">
            {mod.name.slice(0, 2).toUpperCase()}
          </div>
        )}
        <div className="flex-1 min-w-0">
          <div className="flex items-center gap-2">
            <h3 className="font-semibold truncate">{mod.name}</h3>
            {mod.recommended && (
              <Star className="h-3.5 w-3.5 text-coral-400 fill-coral-400" />
            )}
          </div>
          <div className="text-xs text-abyss-300 truncate">by {mod.author}</div>
        </div>
      </div>

      <p className="text-sm text-abyss-100 mb-3 line-clamp-3 flex-1">
        {mod.description}
      </p>

      {mod.tags && mod.tags.length > 0 && (
        <div className="flex flex-wrap gap-1 mb-3">
          {mod.tags.slice(0, 3).map((t) => (
            <span key={t} className="pill text-[10px]">{t}</span>
          ))}
        </div>
      )}

      <div className="flex items-center gap-2">
        <button
          className="btn-primary flex-1 disabled:bg-abyss-700"
          disabled={busy || installed}
          onClick={onInstall}
        >
          <Download className="h-4 w-4" />
          {installed ? "Installed" : busy ? "Installing…" : "Install"}
        </button>
        <a
          className="btn-ghost"
          href={mod.thunderstore.url}
          target="_blank"
          rel="noreferrer"
          title="View on Thunderstore"
        >
          <ExternalLink className="h-4 w-4" />
        </a>
      </div>
    </div>
  );
}
