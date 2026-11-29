import "server-only";
import sharp from "sharp";
import { after } from "next/server";
import { createAdminClient } from "@/lib/supabase/admin";
import { PHOTO_BUCKET, sizedPath, type PhotoWidth } from "./urls";

// Smaller copies of photos, made once (#376). The photo routes used to
// download the full photo and resize it on every request a browser hadn't
// cached yet; every member paid that once per photo per width. Now the first
// request for a size makes it and stores it next to the photo, and everyone
// after gets the stored copy. That also fills in photos saved before this,
// as people look at them.

type Storage = { storage: { from: (bucket: string) => Bucket } };
type Bucket = {
  download: (path: string) => Promise<{ data: Blob | null; error: unknown }>;
  upload: (
    path: string,
    body: Uint8Array,
    options: { contentType: string; upsert: boolean },
  ) => Promise<{ error: unknown }>;
};

/**
 * A photo at this width, as webp, or null if the reader can't see it.
 * `reader` decides access: the signed-in client for members, the admin client
 * for the sign-in preview (which checks access itself).
 */
export async function sizedPhoto(
  reader: Storage,
  path: string,
  width: PhotoWidth,
): Promise<Uint8Array<ArrayBuffer> | null> {
  const bucket = reader.storage.from(PHOTO_BUCKET);
  const target = sizedPath(path, width);

  const stored = await bucket.download(target);
  if (!stored.error && stored.data) return new Uint8Array(await stored.data.arrayBuffer());

  const original = await bucket.download(path);
  if (original.error || !original.data) return null;
  const bytes = new Uint8Array(
    await sharp(Buffer.from(await original.data.arrayBuffer()))
      .resize({ width, withoutEnlargement: true })
      .webp({ quality: 80 })
      .toBuffer(),
  );

  // Store it once the response is on its way. The admin client, because
  // whoever looked may be another band, who can see the photo but not write
  // to its folder. Without the secret key (local dev), the reader tries;
  // if that's refused, it's made again next time.
  after(async () => {
    const writer = (createAdminClient() as Storage | null) ?? reader;
    await writer.storage
      .from(PHOTO_BUCKET)
      .upload(target, bytes, { contentType: "image/webp", upsert: true })
      .catch(() => undefined);
  });
  return bytes;
}
