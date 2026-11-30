"use server";

import { revalidatePath } from "next/cache";
import { requireMembership } from "@/lib/auth/dal";
import { createClient } from "@/lib/supabase/server";
import { isISODate } from "@/lib/outreach/labels";

// Looking for Shows (#409): the band sets its dates on its own page, or
// stops looking (until null).
export async function setLookingForShows(from: string, until: string | null): Promise<{ ok: boolean }> {
  if (until !== null && (!isISODate(from) || !isISODate(until))) return { ok: false };
  const { workspaceId } = await requireMembership();
  const supabase = await createClient();
  const { error } = await supabase.rpc("set_looking_for_shows", {
    p_workspace_id: workspaceId,
    p_from: from,
    // The database clears it when until is null.
    p_until: until as string,
  });
  if (error) return { ok: false };
  revalidatePath("/band");
  revalidatePath("/directory");
  return { ok: true };
}
