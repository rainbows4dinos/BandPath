import { createClient } from "@/lib/supabase/server";
import { isLooking, lookingRange } from "@/lib/band/looking";
import { todayISO } from "@/lib/outreach/labels";

// Looking for Shows (#409) on a band's page, with its dates. Nothing once
// the range has ended.
export async function LookingTag({ id, timeZone }: { id: string; timeZone?: string }) {
  const supabase = await createClient();
  const { data } = await supabase
    .from("looking_for_shows")
    .select("open_from, open_until")
    .eq("connection_id", id)
    .maybeSingle();
  const today = todayISO(new Date(), timeZone);
  if (!isLooking(data, today)) return null;
  return <span className="tag font-semibold">Looking for Shows {lookingRange(data, today)}</span>;
}
