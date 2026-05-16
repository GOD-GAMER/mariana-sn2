export function cn(...classes: Array<string | false | null | undefined>): string {
  return classes.filter(Boolean).join(" ");
}

export function shortenAuthor(full: string | null | undefined): string {
  if (!full) return "Unknown";
  return full.length > 24 ? full.slice(0, 22) + "…" : full;
}

export function formatDownloads(n: number | undefined): string {
  if (!n) return "—";
  if (n > 1_000_000) return (n / 1_000_000).toFixed(1) + "M";
  if (n > 1_000)     return (n / 1_000).toFixed(1) + "k";
  return String(n);
}
