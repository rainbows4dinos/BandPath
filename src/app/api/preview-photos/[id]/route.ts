import { createClient } from "@/lib/supabase/server";
import { createAdminClient } from "@/lib/supabase/admin";
import { isPhotoWidth } from "@/lib/photos/urls";
import { sizedPhoto } from "@/lib/photos/sized";
import { isUuid } from "@/lib/ids";
import { notFound } from "@/lib/http";

// A preview card's photo on the sign-in page (#255), for visitors. Only a
// listing still on the preview (a shared band or venue, not kept private)
// gets one, and only its copy, never the original upload. Photos are
// private in storage, so the server fetches it once it's checked.

export async function GET(request: Request, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  if (!isUuid(id)) return notFound();
  const supabase = await createClient();
  const { data: path } = await supabase.rpc("preview_photo_path", { p_id: id });
  const admin = createAdminClient();
  if (!path || !admin) return notFound();

  const asked = Number(new URL(request.url).searchParams.get("w"));
  const body = await sizedPhoto(admin, path, isPhotoWidth(asked) ? asked : 320);
  if (!body) return notFound();
  return new Response(body, {
    headers: {
      "Content-Type": "image/webp",
      // An hour, so Keep Private takes it off soon after.
      "Cache-Control": "public, max-age=3600",
      "X-Content-Type-Options": "nosniff",
    },
  });
}
