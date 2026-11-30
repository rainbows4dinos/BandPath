"use server";

import { revalidatePath } from "next/cache";
import { requireMembership } from "@/lib/auth/dal";
import { createClient } from "@/lib/supabase/server";

// Up for Local Bills (#305): the band turns it on or off for its own page.
// Returns the date it's been on since ("2026-11-29"), or null when off.
export async function setLocalBills(up: boolean): Promise<{ ok: true; since: string | null } | { ok: false }> {
  const { workspaceId } = await requireMembership();
  const supabase = await createClient();
  const { data, error } = await supabase.rpc("set_local_bills", { p_workspace_id: workspaceId, p_up: up });
  if (error) return { ok: false };
  revalidatePath("/band");
  revalidatePath("/directory");
  return { ok: true, since: (data as string | null) ?? null };
}
