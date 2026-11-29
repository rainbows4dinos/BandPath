import { createClient } from "@/lib/supabase/server";
import { PHOTO_BUCKET, isPhotoPath, isPhotoWidth } from "@/lib/photos/urls";
import { sizedPhoto } from "@/lib/photos/sized";
import { notFound } from "@/lib/http";

// A connection photo at a stable address (#37). Photos used to load through
// signed storage links that changed on every page load, so nothing could
// cache them and every visit downloaded every photo again at full size.
//
// Every save writes files under new names, so a path's bytes never change:
// the browser keeps each one for a year. Signed-in members only: storage
// policies check the workspace on the download. ?w= serves a smaller copy for cards
// and thumbnails, stored once (#376).

export async function GET(request: Request, { params }: { params: Promise<{ path: string[] }> }) {
  const path = (await params).path.join("/");
  const supabase = await createClient();
  const { data: claims } = await supabase.auth.getClaims();
  if (!claims?.claims?.sub) return notFound();
  // Storage policies only let members of the path's workspace download it,
  // so there's no separate membership lookup per photo.
  if (!isPhotoPath(path)) return notFound();

  const w = Number(new URL(request.url).searchParams.get("w"));
  let body: Uint8Array<ArrayBuffer>;
  let type = "image/webp";
  if (isPhotoWidth(w)) {
    // A smaller copy: stored once, made the first time it's asked for (#376).
    const sized = await sizedPhoto(supabase, path, w);
    if (!sized) return notFound();
    body = sized;
  } else {
    const { data: file, error } = await supabase.storage.from(PHOTO_BUCKET).download(path);
    if (error || !file) return notFound();
    body = new Uint8Array(await file.arrayBuffer());
    type = file.type || type;
  }
  return new Response(body, {
    headers: {
      "Content-Type": type,
      "Cache-Control": "private, max-age=31536000, immutable",
      "X-Content-Type-Options": "nosniff",
    },
  });
}
