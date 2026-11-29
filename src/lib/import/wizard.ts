// The import wizard's state (#148, #378): one reducer for the whole flow, so
// what each step allows and where Back goes are in one place.

import type { ConnectionStatus } from "../connections/labels.ts";
import type { ImportResult, TownMatches } from "./actions.ts";
import { guessMapping, type SheetKind, type Target } from "./rows.ts";

// Heard Of is retired (#358).
export type Pickable = Exclude<ConnectionStatus, "neutral">;
export type Sheet = { fileName: string; headers: string[]; data: string[][] };
export type Step = "file" | "columns" | "towns" | "review" | "done";

/** What the import saved, for the last step. */
export type Saved = Extract<ImportResult, { ok: true }>;

export type WizardState = {
  step: Step;
  sheet: Sheet | null;
  kind: SheetKind;
  status: Pickable | null;
  mapping: Target[];
  defaultTown: string;
  towns: TownMatches[];
  /** Each town's picked place, by the town's text. Null: leave it blank. */
  placeFor: Record<string, number | null>;
  /** Lines unticked on Review. */
  excluded: Set<number>;
  error: string;
  result: Saved | null;
  /** Photo links to run through the copier once the import's saved (#321). */
  photos: { id: string; url: string }[];
};

export const initialWizard: WizardState = {
  step: "file",
  sheet: null,
  kind: "bands",
  status: null,
  mapping: [],
  defaultTown: "",
  towns: [],
  placeFor: {},
  excluded: new Set(),
  error: "",
  result: null,
  photos: [],
};

export type WizardAction =
  | { type: "reading" }
  | { type: "read"; sheet: Sheet }
  | { type: "failed"; error: string }
  | { type: "kind"; kind: SheetKind }
  | { type: "status"; status: Pickable | null }
  | { type: "toColumns" }
  | { type: "column"; index: number; target: Target }
  | { type: "defaultTown"; town: string }
  | { type: "noTowns" }
  | { type: "townsFound"; towns: TownMatches[] }
  | { type: "place"; text: string; id: number | null }
  | { type: "go"; step: Exclude<Step, "done"> }
  | { type: "toggle"; line: number; on: boolean }
  | { type: "saving" }
  | { type: "saved"; result: Saved; photos: WizardState["photos"] }
  | { type: "again" };

export function wizard(state: WizardState, action: WizardAction): WizardState {
  switch (action.type) {
    case "reading":
    case "saving":
      return { ...state, error: "" };
    case "read":
      return { ...state, sheet: action.sheet };
    case "failed":
      return { ...state, error: action.error };
    case "kind":
      return { ...state, kind: action.kind };
    case "status":
      return { ...state, status: action.status };
    // Columns are guessed from the headers each time, for the sheet's kind.
    case "toColumns":
      return state.sheet
        ? { ...state, mapping: guessMapping(state.sheet.headers, state.kind), step: "columns" }
        : state;
    case "column":
      return { ...state, mapping: state.mapping.map((t, j) => (j === action.index ? action.target : t)) };
    case "defaultTown":
      return { ...state, defaultTown: action.town };
    // No towns in the sheet: straight to Review.
    case "noTowns":
      return { ...state, towns: [], step: "review" };
    // A town keeps the place picked for it before; a new one takes its first match.
    case "townsFound":
      return {
        ...state,
        towns: action.towns,
        placeFor: Object.fromEntries(
          action.towns.map((t) => [t.text, state.placeFor[t.text] ?? t.options[0]?.id ?? null]),
        ),
        step: "towns",
      };
    case "place":
      return { ...state, placeFor: { ...state.placeFor, [action.text]: action.id } };
    case "go":
      return { ...state, step: action.step };
    case "toggle": {
      const excluded = new Set(state.excluded);
      if (action.on) excluded.delete(action.line);
      else excluded.add(action.line);
      return { ...state, excluded };
    }
    case "saved":
      return { ...state, result: action.result, photos: action.photos, step: "done" };
    // Import Another: a new file, keeping the kind, status, columns, and towns.
    case "again":
      return { ...state, sheet: null, result: null, photos: [], excluded: new Set(), step: "file" };
  }
}

/** Where Back goes from Review: Towns if there were any, else Columns. */
export function backFromReview(state: WizardState): "towns" | "columns" {
  return state.towns.length ? "towns" : "columns";
}
