"use client";

import { useState, useTransition } from "react";
import { Choice } from "@/components/choice";
import { setLookingForShows } from "@/lib/band/looking-actions";
import { addDays, DEFAULT_DAYS, isLooking, lookingRange, MAX_DAYS, type Looking } from "@/lib/band/looking";

// Looking for Shows (#409) in Band Settings. Checking it saves right away,
// for the next 60 days; the dates can then be changed. Unchecking stops it.
export function LookingForShows({ initial, today }: { initial: Looking | null; today: string }) {
  const start0 = isLooking(initial, today) ? initial : null;
  const [saved, setSaved] = useState<Looking | null>(start0);
  const [from, setFrom] = useState(start0?.open_from ?? today);
  const [until, setUntil] = useState(start0?.open_until ?? addDays(today, DEFAULT_DAYS));
  const [message, setMessage] = useState("");
  const [pending, start] = useTransition();

  const save = (next: Looking | null) => {
    const before = saved;
    setSaved(next);
    setMessage("");
    start(async () => {
      const result = await setLookingForShows(next?.open_from ?? today, next?.open_until ?? null).catch(() => ({
        ok: false,
      }));
      if (!result.ok) {
        setSaved(before);
        setMessage("Couldn't save. Check the dates and try again.");
      } else {
        setMessage(next ? `Saved. Looking for shows ${lookingRange(next, today)}.` : "Saved. Not looking for shows.");
      }
    });
  };

  const rangeError =
    until < from
      ? "Until has to be after From."
      : until < today
        ? "Until can't be in the past."
        : until > addDays(from, MAX_DAYS)
          ? "Pick dates within a year."
          : "";

  return (
    <div className="flex flex-col gap-3">
      <Choice
        className="self-start"
        checked={saved !== null}
        disabled={pending}
        aria-describedby="looking-hint looking-msg"
        onChange={(e) => {
          if (e.currentTarget.checked) {
            const next = { open_from: today, open_until: addDays(today, DEFAULT_DAYS) };
            setFrom(next.open_from);
            setUntil(next.open_until);
            save(next);
          } else {
            save(null);
          }
        }}
      >
        We&rsquo;re Looking for Shows
      </Choice>
      <p id="looking-hint" className="text-sm text-muted">
        Promoters and touring bands find you with the Directory&rsquo;s Looking for Shows filter, and your page shows
        your dates. It turns off on its own when the dates end.
      </p>
      {saved ? (
        <form
          className="flex flex-wrap items-end gap-3"
          onSubmit={(e) => {
            e.preventDefault();
            if (!rangeError) save({ open_from: from, open_until: until });
          }}
        >
          <div className="flex flex-col gap-2">
            <label htmlFor="looking-from" className="label">
              From
            </label>
            <input
              id="looking-from"
              type="date"
              className="field"
              value={from}
              onChange={(e) => setFrom(e.target.value)}
            />
          </div>
          <div className="flex flex-col gap-2">
            <label htmlFor="looking-until" className="label">
              Until
            </label>
            <input
              id="looking-until"
              type="date"
              className="field"
              value={until}
              min={today}
              onChange={(e) => setUntil(e.target.value)}
              aria-invalid={rangeError ? true : undefined}
              aria-describedby={rangeError ? "looking-error" : undefined}
            />
          </div>
          <button
            type="submit"
            className="button-secondary"
            disabled={pending || Boolean(rangeError) || (from === saved.open_from && until === saved.open_until)}
          >
            Save Dates
          </button>
          {rangeError ? (
            <p id="looking-error" className="w-full text-sm font-medium text-error">
              Error: {rangeError}
            </p>
          ) : null}
        </form>
      ) : null}
      <p id="looking-msg" role="status" className="text-sm empty:hidden">
        {pending ? "Saving…" : message}
      </p>
    </div>
  );
}
