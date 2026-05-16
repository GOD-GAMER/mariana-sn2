import { useQuery } from "@tanstack/react-query";
import { AlertTriangle, FolderOpen } from "lucide-react";
import { bridge } from "../lib/bridge";

export default function InstallPathBanner() {
  const { data, refetch } = useQuery({
    queryKey: ["install-path"],
    queryFn: async () => {
      const override = await bridge.getInstallPath();
      if (override) return override;
      return bridge.detectInstallPath();
    },
  });

  if (data) return null;

  return (
    <div className="m-6 glass border-coral-400/40 bg-coral-500/10 p-4 flex items-start gap-3">
      <AlertTriangle className="h-5 w-5 text-coral-400 mt-0.5 shrink-0" />
      <div className="flex-1">
        <div className="font-medium">Subnautica 2 install not detected</div>
        <div className="text-sm text-abyss-200 mt-1">
          We couldn't find SN2 in any Steam library. Pick the
          <code className="mx-1 px-1 py-0.5 rounded bg-abyss-800/70 text-xs">
            Subnautica2/Binaries/Win64/
          </code>
          folder manually.
        </div>
      </div>
      <button
        className="btn-primary"
        onClick={async () => {
          const picked = await bridge.pickInstallPath();
          if (picked) refetch();
        }}
      >
        <FolderOpen className="h-4 w-4" />
        Locate
      </button>
    </div>
  );
}
