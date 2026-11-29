import { test } from "node:test";
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { DB_ERROR } from "./errors.ts";

// Keeps errors.ts honest (#375): every code the app checks is raised by the
// schema and asserted in a pgTAP test.

function readAll(dir: string): string {
  return readdirSync(dir, { recursive: true, withFileTypes: true })
    .filter((e) => e.isFile() && e.name.endsWith(".sql"))
    .map((e) => readFileSync(join(e.parentPath, e.name), "utf8"))
    .join("\n");
}

const schema = readAll("supabase/schemas");
const tests = readAll("supabase/tests/database");
const codes = Object.entries(DB_ERROR);

test("codes are SE plus three digits, and each is used once", () => {
  for (const [name, code] of codes) assert.match(code, /^SE\d{3}$/, name);
  assert.equal(new Set(codes.map(([, c]) => c)).size, codes.length);
});

test("the schema raises every code", () => {
  for (const [name, code] of codes) assert.ok(schema.includes(`errcode = '${code}'`), `${name} (${code})`);
});

test("a pgTAP test asserts every code", () => {
  for (const [name, code] of codes) assert.ok(tests.includes(`'${code}'`), `${name} (${code})`);
});
