import { create } from "zustand";
import { useEffect } from "react";

interface Toast {
  id: number;
  title: string;
  body?: string;
  kind?: "info" | "success" | "error";
}

interface ToastStore {
  toasts: Toast[];
  push: (t: Omit<Toast, "id">) => void;
  dismiss: (id: number) => void;
}

let _nextId = 1;

export const useToasts = create<ToastStore>((set) => ({
  toasts: [],
  push: (t) =>
    set((s) => ({ toasts: [...s.toasts, { ...t, id: _nextId++ }] })),
  dismiss: (id) =>
    set((s) => ({ toasts: s.toasts.filter((x) => x.id !== id) })),
}));

export default function ToastHost() {
  const { toasts, dismiss } = useToasts();

  useEffect(() => {
    const timers = toasts.map((t) =>
      setTimeout(() => dismiss(t.id), t.kind === "error" ? 6000 : 3500),
    );
    return () => timers.forEach(clearTimeout);
  }, [toasts, dismiss]);

  return (
    <div className="fixed bottom-4 right-4 space-y-2 z-50 max-w-sm">
      {toasts.map((t) => (
        <div
          key={t.id}
          className={`glass p-3 shadow-glow border-l-4 ${
            t.kind === "error"   ? "border-l-coral-500" :
            t.kind === "success" ? "border-l-emerald-400" :
                                   "border-l-abyss-400"
          }`}
        >
          <div className="font-medium text-sm">{t.title}</div>
          {t.body && <div className="text-xs text-abyss-200 mt-1">{t.body}</div>}
        </div>
      ))}
    </div>
  );
}
