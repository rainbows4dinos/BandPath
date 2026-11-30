import { createClient } from "@/lib/supabase/server";
import { formatDay } from "@/lib/connections/labels";

// Up for Local Bills (#305) on a band's page, with how fresh it is.
export async function LocalBillsTag({ id }: { id: string }) {
  const supabase = await createClient();
  const { data } = await supabase.from("local_bills").select("since").eq("connection_id", id).maybeSingle();
  if (!data) return null;
  return (
    <span className="tag font-semibold" title={`Since ${formatDay(data.since)}`}>
      Up for Local Bills
    </span>
  );
}
