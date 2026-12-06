import { expect, test, type Page } from "@playwright/test";
import { directoryEntry, uniqueName } from "./helpers";

// #414: Venues filtered to Portland only showed Down to Play Here venues.
// Two Portland venues, one Down to Play Here and one with no status: the
// Town filter should show both.

async function addVenue(page: Page, name: string, status: string | null) {
  await page.goto("/add?type=venue");
  await page.getByLabel("Name", { exact: true }).fill(name);
  if (status) await page.getByLabel("Status", { exact: true }).selectOption({ label: status });
  const town = page.getByRole("combobox", { name: "Where they’re based" });
  await town.fill("Portland");
  await page
    .getByRole("listbox", { name: "Matching towns" })
    .getByRole("option", { name: /^Portland, OR/ })
    .first()
    .click();
  await page.getByRole("button", { name: "Add Venue" }).click();
  await page.waitForURL(/\/connections\/[0-9a-f-]{36}/, { timeout: 30_000 });
}

test("the Town filter shows a town's venues, whatever their status", async ({ page }, info) => {
  const down = uniqueName("Venue Down", info);
  const none = uniqueName("Venue None", info);
  await addVenue(page, down, "Down to Play Here");
  await addVenue(page, none, null);

  await page.goto("/directory?type=venues&layout=list");
  const town = page.getByRole("combobox", { name: "Town" });
  await town.click();
  await town.fill("Portl");
  const options = page.getByRole("listbox", { name: "Town" }).getByRole("option");
  console.log(`TOWN OPTIONS: ${(await options.allTextContents()).join(" | ")}`);
  await options
    .filter({ hasText: /^Portland/ })
    .first()
    .click();
  await page.waitForURL(/town=/);
  console.log(`URL AFTER TOWN: ${page.url()}`);

  await expect(directoryEntry(page, down)).toBeVisible();
  await expect(directoryEntry(page, none)).toBeVisible();
});
