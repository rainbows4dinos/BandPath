import { expect, test } from "@playwright/test";
import { createClient } from "@supabase/supabase-js";
import sharp from "sharp";
import { EMAIL, PASSWORD, addBand, uniqueName } from "./helpers";

// Smaller photo copies are made once and kept (#376): the first request for a
// size stores it next to the photo, and later requests are served from it.

const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;

test("a photo's smaller copy is stored the first time it's asked for", async ({ page }, info) => {
  test.skip(!url || !key, "needs the local Supabase URL and publishable key");

  const id = await addBand(page, uniqueName("Photo", info));

  // Upload a photo the way the copier does: straight to storage, as Alex.
  const supabase = createClient(url!, key!, { auth: { persistSession: false } });
  await supabase.auth.signInWithPassword({ email: EMAIL, password: PASSWORD });
  const { data: row } = await supabase.from("connections").select("workspace_id").eq("id", id).single();
  const folder = `${row!.workspace_id}/${id}`;
  const file = crypto.randomUUID();
  const photo = await sharp({ create: { width: 1200, height: 800, channels: 3, background: "#e0218a" } })
    .webp()
    .toBuffer();
  const up = await supabase.storage.from("connection-photos").upload(`${folder}/${file}.webp`, photo, {
    contentType: "image/webp",
  });
  expect(up.error).toBeNull();

  // First ask: made on the spot, and smaller.
  const first = await page.request.get(`/api/photos/${folder}/${file}.webp?w=320`);
  expect(first.status()).toBe(200);
  expect(first.headers()["content-type"]).toBe("image/webp");
  expect((await sharp(await first.body()).metadata()).width).toBe(320);

  // Then kept, next to the photo.
  await expect(async () => {
    const { data } = await supabase.storage.from("connection-photos").list(folder);
    expect(data?.map((f) => f.name)).toContain(`${file}-w320.webp`);
  }).toPass({ timeout: 15_000 });

  // And served from there.
  const again = await page.request.get(`/api/photos/${folder}/${file}.webp?w=320`);
  expect(again.status()).toBe(200);
  expect((await sharp(await again.body()).metadata()).width).toBe(320);
});
