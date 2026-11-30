import { test } from "node:test";
import assert from "node:assert/strict";
import { addDays, isLooking, lookingRange } from "./looking.ts";

test("a range counts until its last day", () => {
  assert.equal(isLooking({ open_from: "2026-11-01", open_until: "2026-11-29" }, "2026-11-29"), true);
  assert.equal(isLooking({ open_from: "2026-11-01", open_until: "2026-11-28" }, "2026-11-29"), false);
  assert.equal(isLooking(null, "2026-11-29"), false);
});

test("worded as a range, or until once it's started", () => {
  assert.equal(
    lookingRange({ open_from: "2027-01-10", open_until: "2027-02-28" }, "2026-11-29"),
    "Jan 10, 2027 to Feb 28, 2027",
  );
  assert.equal(lookingRange({ open_from: "2026-12-01", open_until: "2026-12-20" }, "2026-11-29"), "Dec 1 to Dec 20");
  assert.equal(lookingRange({ open_from: "2026-11-01", open_until: "2026-12-20" }, "2026-11-29"), "until Dec 20");
});

test("adds days across months", () => {
  assert.equal(addDays("2026-11-29", 60), "2027-01-28");
});
