import { expect, test, type Page } from "@playwright/test";
import sharp from "sharp";
import { uniqueName } from "./helpers";

// #415: pasting a photo into the Photo Copier on Add crashed the page
// ("That didn't load.") and lost what was typed.

function logPageErrors(page: Page) {
  page.on("pageerror", (e) => console.log(`PAGEERROR ${e.name}: ${e.message}\n${e.stack ?? ""}`));
  page.on("console", (m) => {
    if (m.type() === "error" || m.text().includes("Seeens page error")) console.log(`CONSOLE ${m.type()}: ${m.text()}`);
  });
}

async function openCopier(page: Page, name: string) {
  await page.goto("/add?type=band");
  await page.getByLabel("Name", { exact: true }).fill(name);
  await page.getByRole("button", { name: "Add a photo" }).click();
  const copier = page.getByRole("dialog", { name: /The Photo Copier/ });
  await expect(copier).toBeVisible();
  return copier;
}

// What the browser does on Cmd+V: a paste event carrying the clipboard.
async function paste(page: Page, item: { png: string } | { text: string }) {
  await page.evaluate((item) => {
    const data = new DataTransfer();
    if ("png" in item) {
      const bytes = Uint8Array.from(atob(item.png), (c) => c.charCodeAt(0));
      data.items.add(new File([bytes], "image.png", { type: "image/png" }));
    } else data.setData("text/plain", item.text);
    const target = document.activeElement ?? document.body;
    target.dispatchEvent(new ClipboardEvent("paste", { clipboardData: data, bubbles: true, cancelable: true }));
  }, item);
}

const png = async () =>
  (
    await sharp({ create: { width: 1400, height: 900, channels: 3, background: "#d94f2b" } })
      .png()
      .toBuffer()
  ).toString("base64");

for (const kind of ["an image", "an image address"] as const) {
  test(`paste ${kind} into the copier on Add, then add the listing`, async ({ page }, info) => {
    logPageErrors(page);
    const name = uniqueName(kind === "an image" ? "Paste" : "Paste Link", info);
    const copier = await openCopier(page, name);

    const bytes = await png();
    await paste(page, kind === "an image" ? { png: bytes } : { text: `data:image/png;base64,${bytes}` });
    await expect(page.getByRole("heading", { name: "That didn’t load." })).toHaveCount(0);
    await expect(copier.getByText("Photo loaded. Tune the copy, then save.")).toBeVisible();

    await copier.getByRole("button", { name: "Save Photo" }).click();
    await expect(copier).toBeHidden({ timeout: 30_000 });
    await expect(page.getByRole("heading", { name: "That didn’t load." })).toHaveCount(0);
    await expect(page.getByRole("button", { name: "Change the photo" })).toBeVisible();
    // What was typed is still there.
    await expect(page.getByLabel("Name", { exact: true })).toHaveValue(name);

    await page.getByRole("button", { name: "Add Band" }).click();
    await page.waitForURL(/\/connections\/[0-9a-f-]{36}/, { timeout: 30_000 });
    await expect(page.getByRole("button", { name: `Change the photo of ${name}` })).toBeVisible();
  });
}
