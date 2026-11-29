import { test } from "node:test";
import assert from "node:assert/strict";
import { backFromReview, initialWizard, wizard, type WizardState } from "./wizard.ts";

const sheet = { fileName: "bands.csv", headers: ["Name", "Town"], data: [["The Tin Hollows", "Portland, OR"]] };
const run = (...actions: Parameters<typeof wizard>[1][]) => actions.reduce(wizard, initialWizard);

test("starts on File, and Columns needs a sheet", () => {
  assert.equal(initialWizard.step, "file");
  assert.equal(run({ type: "toColumns" }).step, "file");
});

test("Columns guesses the mapping from the headers", () => {
  const s = run({ type: "read", sheet }, { type: "toColumns" });
  assert.equal(s.step, "columns");
  assert.deepEqual(s.mapping, ["name", "town"]);
  assert.deepEqual(wizard(s, { type: "column", index: 1, target: "skip" }).mapping, ["name", "skip"]);
});

test("towns keep a place picked before, new ones take their first match", () => {
  // As before #378: a town left blank takes its first match again after Back and Next.
  const s = run(
    { type: "townsFound", towns: [{ text: "PDX", options: [{ id: 1, label: "Portland, OR" }] }] },
    { type: "place", text: "PDX", id: null },
  );
  assert.equal(s.placeFor.PDX, null);
  const again = wizard(s, {
    type: "townsFound",
    towns: [
      { text: "PDX", options: [{ id: 1, label: "Portland, OR" }] },
      { text: "Oly", options: [{ id: 2, label: "Olympia, WA" }] },
      { text: "Nowhere", options: [] },
    ],
  });
  assert.deepEqual(again.placeFor, { PDX: 1, Oly: 2, Nowhere: null });
  const picked = wizard(wizard(s, { type: "place", text: "PDX", id: 9 }), { type: "townsFound", towns: again.towns });
  assert.equal(picked.placeFor.PDX, 9);
  assert.equal(again.step, "towns");
});

test("no towns go straight to Review, and Back from there goes to Columns", () => {
  const s = run({ type: "noTowns" });
  assert.equal(s.step, "review");
  assert.equal(backFromReview(s), "columns");
  assert.equal(backFromReview({ ...s, towns: [{ text: "PDX", options: [] }] }), "towns");
});

test("unticking and ticking a row", () => {
  const off = run({ type: "toggle", line: 3, on: false });
  assert.deepEqual([...off.excluded], [3]);
  assert.deepEqual([...wizard(off, { type: "toggle", line: 3, on: true }).excluded], []);
  assert.equal(initialWizard.excluded.size, 0, "the starting state isn't changed");
});

test("errors clear when reading or saving starts", () => {
  const failed = run({ type: "failed", error: "Nope" });
  assert.equal(wizard(failed, { type: "reading" }).error, "");
  assert.equal(wizard(failed, { type: "saving" }).error, "");
});

test("Import Another starts a new file and keeps the setup", () => {
  const result = {
    ok: true as const,
    added: 1,
    filled: 0,
    bookersAdded: 0,
    membersLinked: 0,
    ids: ["x"],
    importId: "i",
  };
  const done: WizardState = run(
    { type: "read", sheet },
    { type: "kind", kind: "venues" },
    { type: "toColumns" },
    { type: "defaultTown", town: "Portland" },
    { type: "toggle", line: 2, on: false },
    { type: "saved", result, photos: [{ id: "x", url: "https://x.co/p.jpg" }] },
  );
  assert.equal(done.step, "done");
  const again = wizard(done, { type: "again" });
  assert.equal(again.step, "file");
  assert.equal(again.sheet, null);
  assert.equal(again.result, null);
  assert.deepEqual(again.photos, []);
  assert.equal(again.excluded.size, 0);
  assert.equal(again.kind, "venues");
  assert.equal(again.defaultTown, "Portland");
  assert.deepEqual(again.mapping, done.mapping);
});
