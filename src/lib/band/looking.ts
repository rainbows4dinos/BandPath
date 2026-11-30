// Looking for Shows (#409): a band's date range, read and worded. Pure and
// import-light, so the tests run it directly.
import { formatDay, todayISO } from "../outreach/labels.ts";

export type Looking = { open_from: string; open_until: string };

/** How long a new range runs by default, and the longest one can run. */
export const DEFAULT_DAYS = 60;
export const MAX_DAYS = 366;

/** Still counts: the range hasn't ended. */
export function isLooking(l: Looking | null | undefined, today = todayISO()): l is Looking {
  return Boolean(l && l.open_until >= today);
}

/** "Jan 10 to Feb 28", or "until Feb 28" once it's started. */
export function lookingRange(l: Looking, today = todayISO()) {
  return l.open_from <= today
    ? `until ${formatDay(l.open_until, today)}`
    : `${formatDay(l.open_from, today)} to ${formatDay(l.open_until, today)}`;
}

/** An ISO date this many days after another. */
export function addDays(iso: string, days: number) {
  const d = new Date(`${iso}T12:00:00Z`);
  d.setUTCDate(d.getUTCDate() + days);
  return d.toISOString().slice(0, 10);
}
