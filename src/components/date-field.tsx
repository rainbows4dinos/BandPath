"use client";

import { Calendar, ChevronLeft, ChevronRight } from "@carbon/icons-react";
import { useEffect, useId, useRef, useState } from "react";
import { DayPicker, type ChevronProps } from "react-day-picker";

// Date Field: a field that opens our own calendar, instead of the browser's
// (which can't be styled). Dates in and out are "2026-11-29" strings, with
// no time zone to shift them. For forms, pass `name` and it posts like a
// date input; or control it with `value` and `onChange`.
export function DateField({
  id,
  name,
  value,
  defaultValue = "",
  onChange,
  min,
  max,
  today,
  optional = false,
  autoFocus,
  placeholder = "Pick a date",
  ...aria
}: {
  id: string;
  name?: string;
  value?: string;
  defaultValue?: string;
  onChange?: (iso: string) => void;
  min?: string;
  max?: string;
  /** The band's today, so "today" matches the rest of the page. */
  today?: string;
  /** Can be left empty: the calendar offers Clear. */
  optional?: boolean;
  autoFocus?: boolean;
  placeholder?: string;
  "aria-invalid"?: boolean;
  "aria-describedby"?: string;
}) {
  const [own, setOwn] = useState(defaultValue);
  const iso = value ?? own;
  const [open, setOpen] = useState(false);
  const root = useRef<HTMLDivElement>(null);
  const trigger = useRef<HTMLButtonElement>(null);
  const popId = useId();

  const set = (next: string) => {
    if (value === undefined) setOwn(next);
    onChange?.(next);
  };
  const close = (refocus: boolean) => {
    setOpen(false);
    if (refocus) trigger.current?.focus();
  };

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        e.preventDefault();
        close(true);
      }
    };
    const onClick = (e: MouseEvent) => {
      if (!root.current?.contains(e.target as Node)) close(false);
    };
    document.addEventListener("keydown", onKey);
    document.addEventListener("mousedown", onClick);
    return () => {
      document.removeEventListener("keydown", onKey);
      document.removeEventListener("mousedown", onClick);
    };
  }, [open]);

  const selected = iso ? fromISO(iso) : undefined;
  const todayDate = today ? fromISO(today) : undefined;
  const disabled = [...(min ? [{ before: fromISO(min) }] : []), ...(max ? [{ after: fromISO(max) }] : [])];
  const todayOk = (!min || (today ?? toISO(new Date())) >= min) && (!max || (today ?? toISO(new Date())) <= max);

  return (
    <div ref={root} className="date-field">
      <button
        ref={trigger}
        id={id}
        type="button"
        className="field date-trigger"
        aria-haspopup="dialog"
        aria-expanded={open}
        aria-controls={open ? popId : undefined}
        autoFocus={autoFocus}
        onClick={() => setOpen((o) => !o)}
        {...aria}
      >
        <span className={iso ? undefined : "text-muted"}>{iso ? formatLong(iso) : placeholder}</span>
        <Calendar size={16} aria-hidden="true" />
      </button>
      {name ? <input type="hidden" name={name} value={iso} /> : null}
      {open ? (
        <div id={popId} role="dialog" aria-label="Choose a date" className="date-pop window">
          <DayPicker
            mode="single"
            required={!optional}
            selected={selected}
            defaultMonth={selected ?? todayDate}
            today={todayDate}
            disabled={disabled}
            startMonth={min ? fromISO(min) : undefined}
            endMonth={max ? fromISO(max) : undefined}
            showOutsideDays
            fixedWeeks
            autoFocus
            components={{ Chevron: DateChevron }}
            onSelect={(d: Date | undefined) => {
              set(d ? toISO(d) : "");
              close(true);
            }}
          />
          <div className="date-pop-actions">
            {todayOk ? (
              <button
                type="button"
                className="link text-sm"
                onClick={() => {
                  set(today ?? toISO(new Date()));
                  close(true);
                }}
              >
                Today
              </button>
            ) : (
              <span />
            )}
            {optional && iso ? (
              <button
                type="button"
                className="link text-sm"
                onClick={() => {
                  set("");
                  close(true);
                }}
              >
                Clear
              </button>
            ) : null}
          </div>
        </div>
      ) : null}
    </div>
  );
}

function DateChevron({ orientation }: ChevronProps) {
  return orientation === "left" ? (
    <ChevronLeft size={16} aria-hidden="true" />
  ) : (
    <ChevronRight size={16} aria-hidden="true" />
  );
}

/** "2026-11-29" to a local Date at noon, so no time zone moves the day. */
function fromISO(iso: string) {
  const [y, m, d] = iso.split("-").map(Number);
  return new Date(y, m - 1, d, 12);
}

function toISO(d: Date) {
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
}

/** "Sun, Nov 29, 2026": the weekday matters when booking. */
function formatLong(iso: string) {
  return fromISO(iso).toLocaleDateString("en-US", {
    weekday: "short",
    month: "short",
    day: "numeric",
    year: "numeric",
  });
}
