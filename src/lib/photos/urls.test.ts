import { test } from "node:test";
import assert from "node:assert/strict";
import { isPhotoPath, sizedPath, withSizes } from "./urls.ts";

const ws = "3f2b8c1e-9a4d-4e7b-8c2a-1d5e6f7a8b9c";
const conn = "0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d";
const file = "5e6f7a8b-9c0d-4e1f-8a2b-3c4d5e6f7a8b";
const photo = `${ws}/${conn}/${file}.webp`;
const original = `${ws}/${conn}/${file}-original.jpg`;

test("a smaller copy sits next to the photo, as webp", () => {
  assert.equal(sizedPath(photo, 320), `${ws}/${conn}/${file}-w320.webp`);
  assert.equal(sizedPath(original, 160), `${ws}/${conn}/${file}-original-w160.webp`);
});

test("smaller copies aren't photo paths themselves", () => {
  assert.equal(isPhotoPath(sizedPath(photo, 640)), false);
});

test("withSizes deletes a photo with every smaller copy", () => {
  assert.deepEqual(withSizes([photo]), [
    photo,
    `${ws}/${conn}/${file}-w160.webp`,
    `${ws}/${conn}/${file}-w320.webp`,
    `${ws}/${conn}/${file}-w640.webp`,
  ]);
  assert.equal(withSizes([photo, original]).length, 8);
  // Anything else passes through untouched.
  assert.deepEqual(withSizes(["not/a/photo.png"]), ["not/a/photo.png"]);
});
