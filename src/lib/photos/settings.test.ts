import { test } from "node:test";
import assert from "node:assert/strict";
import { PLATES, defaultSettings } from "./settings.ts";

test("the plate follows the status", () => {
  assert.equal(defaultSettings("homies", false).plate, "magenta");
  assert.equal(defaultSettings("lets_play", false).plate, "yellow");
  assert.equal(defaultSettings("prospect", false).plate, "cyan");
  assert.equal(defaultSettings("avoid", false).plate, "none");
});

test("no status, however it's written, is the clear plate (#415)", () => {
  // The Add form's "no status" is "", which used to give no plate at all
  // and crash the copier.
  for (const status of ["", null, "neutral"] as const) assert.equal(defaultSettings(status, false).plate, "none");
  assert.equal(defaultSettings("bogus" as never, false).plate, "none");
});

test("our own band never gets a plate", () => {
  assert.equal(defaultSettings("homies", true).plate, "none");
});

test("every default is a real plate", () => {
  for (const status of ["homies", "lets_play", "prospect", "neutral", "avoid", "", null] as const)
    for (const isUs of [true, false]) assert.ok(PLATES.includes(defaultSettings(status, isUs).plate));
});
