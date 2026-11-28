CREATE OR REPLACE FUNCTION private.my_claim_band (
  p_connection_id uuid
)
  RETURNS text
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select w.name from public.workspaces w
  join public.connections c on c.id = w.listing_id
  where w.listing_id = p_connection_id and c.workspace_id <> w.id
    and w.id in (select private.my_workspace_ids())
  limit 1
$function$;

GRANT EXECUTE ON FUNCTION "private"."my_claim_band"(uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."my_claim_band"(uuid) FROM PUBLIC;
