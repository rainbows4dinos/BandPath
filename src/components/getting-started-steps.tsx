"use client";

import Link from "next/link";
import { useEffect, useState, type ReactNode } from "react";
import { Checkmark } from "@carbon/icons-react";

export type Step = {
  done: boolean;
  title: string;
  body: string;
  /** What shows instead of the body once it's done, and why (#355). */
  doneNote?: string;
  /** How far along this step is, like "1 of 3". */
  progress?: string | null;
  /** Something to do right here, above the links. */
  extra?: ReactNode;
  links: { href: string; label: string; plain?: boolean }[];
};

// Getting Started shows one step at a time: the first one not done. Skip
// moves on to the next one not done (for this visit), and comes back around.
// The numbered blocks show where you are, check off what's done, and jump
// to any step, done or not. A done step says what did it, since some are
// done before you got here (#355).
//
// When the step you're on gets done (#356), here or on the page its link
// took you to, it stays put and says so with a Done tag, and Next Step to
// move on. This browser remembers the step you were on to tell.
export function GettingStartedSteps({
  welcome,
  note,
  steps,
  storageKey,
  putAway,
}: {
  welcome: string;
  /** Shown above the welcome, like the admin preview's note. */
  note?: string | null;
  steps: Step[];
  /** Where this browser remembers the step you were on. */
  storageKey?: string;
  putAway: ReactNode;
}) {
  const todo = steps.map((s, i) => (s.done ? -1 : i)).filter((i) => i >= 0);
  // The step you're on stays put when it gets done, so you see it happen.
  const [at, setAt] = useState(() => todo[0] ?? 0);
  const s = steps[at] ?? steps[0];
  // The next step not done after this one, coming back around.
  const next = todo.find((i) => i > at) ?? todo[0];
  const [justDone, setJustDone] = useState(false);
  // Done while you watch (a status picked right here): stay, and say so.
  // Worked out while rendering, from the steps last time.
  const [before, setBefore] = useState(steps);
  if (before !== steps) {
    if (!before[at]?.done && steps[at]?.done) setJustDone(true);
    setBefore(steps);
  }

  // Back from a step's page: if the step you left on is done now, show it done.
  useEffect(() => {
    if (!storageKey) return;
    let left = NaN;
    try {
      const kept = sessionStorage.getItem(storageKey);
      if (kept !== null) left = Number(kept);
    } catch {
      // Storage blocked: it just starts at the first step left.
    }
    /* eslint-disable react-hooks/set-state-in-effect -- reading the browser once after mount */
    if (Number.isInteger(left) && left >= 0 && left < steps.length && steps[left].done) {
      setAt(left);
      setJustDone(true);
    }
    /* eslint-enable react-hooks/set-state-in-effect */
    // Once, on arrival.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Remember the step you're on while it's still to do.
  useEffect(() => {
    if (!storageKey) return;
    try {
      if (s.done) sessionStorage.removeItem(storageKey);
      else sessionStorage.setItem(storageKey, String(at));
    } catch {
      // Storage blocked.
    }
  }, [storageKey, at, s.done]);

  const go = (i: number) => {
    setJustDone(false);
    setAt(i);
  };

  return (
    <div className="flex flex-col gap-5">
      {note ? <p className="border border-dashed border-strong p-3 text-sm font-medium">{note}</p> : null}
      <p className="text-muted">{welcome}</p>
      <section className="getting-started-step flex flex-col gap-3" aria-labelledby="getting-started-step">
        {/* The blocks and the count together: they say the same thing. */}
        <div className="flex flex-wrap items-center gap-3">
          <ol className="getting-started-blocks" aria-label="Steps">
            {steps.map((x, i) => (
              <li key={x.title}>
                <button
                  type="button"
                  className="step-block"
                  data-done={x.done ? "" : undefined}
                  aria-current={i === at ? "step" : undefined}
                  aria-label={`Step ${i + 1}${x.done ? ", done" : ""}: ${x.title}`}
                  title={x.title}
                  onClick={() => go(i)}
                >
                  {x.done ? <Checkmark size={16} aria-hidden="true" /> : i + 1}
                </button>
              </li>
            ))}
          </ol>
          <p className="text-sm text-muted" aria-hidden="true">
            Step {at + 1} of {steps.length}
            {s.done ? " · Done" : s.progress ? ` · ${s.progress}` : ""}
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-3">
          <h3 id="getting-started-step" className="text-lg font-medium">
            {s.title}
          </h3>
          {justDone && s.done ? (
            <span className="tag font-semibold" aria-hidden="true">
              Done
            </span>
          ) : null}
        </div>
        {/* Said out loud once, when it happens. */}
        <p role="status" className="sr-only">
          {justDone && s.done ? `Step ${at + 1} done: ${s.title}.` : ""}
        </p>
        {s.done ? (
          <p className="flex items-start gap-2">
            <Checkmark size={16} aria-hidden="true" className="mt-1 shrink-0" />
            <span>
              <span className="sr-only">Done. </span>
              {s.doneNote ?? s.body}
            </span>
          </p>
        ) : (
          <>
            <p className="text-muted">{s.body}</p>
            {s.extra}
          </>
        )}
        <div className="flex flex-wrap gap-3 pt-1">
          {s.links.map((l, j) => {
            const cls = j === 0 && !s.extra && !s.done ? "button-primary" : "button-secondary";
            return l.plain ? (
              <a key={l.href} href={l.href} className={cls}>
                {l.label}
              </a>
            ) : (
              <Link key={l.href} href={l.href} className={cls}>
                {l.label}
              </Link>
            );
          })}
        </div>
      </section>
      <div className="flex flex-wrap items-center justify-between gap-3">
        {s.done && next !== undefined ? (
          <button
            type="button"
            className={justDone ? "button-primary" : "action-link link text-sm"}
            onClick={() => go(next)}
          >
            Next Step
          </button>
        ) : todo.length > 1 ? (
          <button type="button" className="action-link link text-sm" onClick={() => go(next)}>
            Skip for Now
          </button>
        ) : (
          <span />
        )}
        {putAway}
      </div>
    </div>
  );
}
