import { expect, test } from "@playwright/test";
import sharp from "sharp";
import { addBand, uniqueName } from "./helpers";

// The Photo Copier, end to end (#378): pick a photo, tune it, save it, see it
// on the page, then take it off again. Runs with or without WebGL; without
// it the copier falls back to a plain black-and-white copy.

test("add a photo through the Photo Copier, then remove it", async ({ page }, info) => {
  const name = uniqueName("Copier", info);
  await addBand(page, name);

  await page.getByRole("button", { name: `Add a photo of ${name}` }).click();
  const copier = page.getByRole("dialog", { name: `The Photo Copier · ${name}` });
  await expect(copier).toBeVisible();
  await expect(copier.getByRole("button", { name: "Save Photo" })).toBeDisabled();

  const photo = await sharp({ create: { width: 900, height: 600, channels: 3, background: "#3a7bd5" } })
    .jpeg()
    .toBuffer();
  await copier.locator('input[type="file"]').setInputFiles({ name: "band.jpg", mimeType: "image/jpeg", buffer: photo });
  await expect(copier.getByText("Photo loaded. Tune the copy, then save.")).toBeVisible();
  await expect(copier.getByRole("img", { name: `Copy of the photo of ${name}` })).toBeVisible();

  // The controls work: a slider moves its readout, and Show Original swaps the canvas.
  await copier.getByLabel("Plate offset").fill("4");
  await expect(copier.locator("output", { hasText: "4 px" })).toBeVisible();
  await copier.getByLabel("Show original").check();
  await expect(copier.getByRole("img", { name: `Original photo of ${name}` })).toBeVisible();
  await copier.getByLabel("Show original").uncheck();

  await copier.getByLabel("Description").fill(`${name} live`);
  await copier.getByRole("button", { name: "Save Photo" }).click();
  await expect(copier).toBeHidden({ timeout: 30_000 });

  // On the page, from storage.
  const change = page.getByRole("button", { name: `Change the photo of ${name}` });
  await expect(change).toBeVisible();
  await expect(change.getByRole("img", { name: `${name} live` })).toBeVisible();

  // And off again.
  await change.click();
  await copier.getByRole("button", { name: "Remove Photo" }).click();
  await copier.getByRole("button", { name: "Remove", exact: true }).click();
  await expect(copier).toBeHidden();
  await expect(page.getByRole("button", { name: `Add a photo of ${name}` })).toBeVisible();
});
