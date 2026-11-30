import type { WorkspaceKind } from "@/lib/band/kind";
// Customize Home (#313): which rows Home shows, and in what order, for one
// person in one band. Getting Started and the band header stay on top and
// aren't arranged.

export const HOME_ROWS = [
  // A label's bands lead its Home (#357).
  { key: "roster", label: "Roster", only: ["label"] },
  { key: "up_next", label: "Up Next" },
  { key: "homies", label: "Homies" },
  { key: "lets_play", label: "Both Down" },
  { key: "new_near_you", label: "New Near You" },
  { key: "might_know", label: "Bands You Might Know" },
  // Added with #313, so it goes last for anyone who already knows Home.
  { key: "prospect", label: "Down to Play" },
  // Bands that are up for local bills (#305), near you first. Everyone has
  // it; a promoter's Home leads with it (#304).
  { key: "local_bills", label: "Up for Local Bills" },
  // A promoter's bands and venues it's worked with (#304).
  { key: "worked_with", label: "Worked With", only: ["promoter"] },
] as const satisfies readonly { key: string; label: string; only?: readonly WorkspaceKind[] }[];

// Where a kind's Home starts, before the rest in the order above.
const LEADS: Partial<Record<WorkspaceKind, readonly string[]>> = {
  promoter: ["local_bills", "worked_with"],
};

export type HomeRowKey = (typeof HOME_ROWS)[number]["key"];
export type HomeLayout = { shown: HomeRowKey[]; hidden: HomeRowKey[] };

const KEYS = new Set<string>(HOME_ROWS.map((r) => r.key));
const isKey = (k: string): k is HomeRowKey => KEYS.has(k);

/** The rows this kind of workspace has, in the default order. */
export function rowsFor(kind: WorkspaceKind) {
  const rows = HOME_ROWS.filter((r) => !("only" in r) || (r.only as readonly WorkspaceKind[]).includes(kind));
  const lead = LEADS[kind] ?? [];
  return [...lead.flatMap((k) => rows.filter((r) => r.key === k)), ...rows.filter((r) => !lead.includes(r.key))];
}

/**
 * A saved layout, cleaned up: unknown keys dropped, duplicates dropped,
 * and rows added since it was saved shown at the end. Nothing saved: the
 * default.
 */
export function resolveLayout(saved: { shown: string[]; hidden: string[] } | null, kind: WorkspaceKind): HomeLayout {
  const all = rowsFor(kind).map((r) => r.key as HomeRowKey);
  if (!saved) return { shown: all, hidden: [] };
  const allowed = new Set<string>(all);
  const seen = new Set<string>();
  const take = (keys: string[]) =>
    keys.filter((k): k is HomeRowKey => isKey(k) && allowed.has(k) && !seen.has(k) && Boolean(seen.add(k)));
  const shown = take(saved.shown);
  const hidden = take(saved.hidden);
  return { shown: [...shown, ...all.filter((k) => !seen.has(k))], hidden };
}

/** Is this the default, so it needn't be saved? */
export function isDefault(layout: HomeLayout, kind: WorkspaceKind) {
  const all = rowsFor(kind).map((r) => r.key);
  return !layout.hidden.length && layout.shown.join() === all.join();
}
