"use client";

import { useState, useTransition } from "react";
import { setLocalBills } from "@/lib/band/local-bills-actions";
import { formatDay } from "@/lib/connections/labels";

// Up for Local Bills (#305): one checkbox on the band's own settings. Saves
// as soon as it changes; a failed save puts it back and says so.
export function LocalBillsToggle({ initialSince }: { initialSince: string | null }) {
  const [since, setSince] = useState(initialSince);
  const [message, setMessage] = useState("");
  const [pending, start] = useTransition();

  return (
    <div className="flex flex-col gap-2">
      <label className="flex items-start gap-2">
        <input
          type="checkbox"
          className="mt-1"
          checked={since !== null}
          disabled={pending}
          aria-describedby="local-bills-hint local-bills-msg"
          onChange={(e) => {
            const up = e.currentTarget.checked;
            const before = since;
            setSince(up ? (before ?? today()) : null);
            setMessage("");
            start(async () => {
              const result = await setLocalBills(up).catch(() => ({ ok: false as const }));
              if (result.ok) {
                setSince(result.since);
                setMessage(
                  up ? "Saved. You're up for local bills." : "Saved. You're not listed as up for local bills.",
                );
              } else {
                setSince(before);
                setMessage("Couldn't save. Try again.");
              }
            });
          }}
        />
        <span className="font-medium">We&rsquo;re Up for Local Bills</span>
      </label>
      <p id="local-bills-hint" className="text-sm text-muted">
        Opening slots, or anchoring a bill for a touring band. Promoters and touring bands find you with the
        Directory&rsquo;s Up for Local Bills filter, and your page says so.
        {since ? ` On since ${formatDay(since)}.` : ""}
      </p>
      <p id="local-bills-msg" role="status" className="text-sm empty:hidden">
        {pending ? "Saving…" : message}
      </p>
    </div>
  );
}

function today() {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
}
