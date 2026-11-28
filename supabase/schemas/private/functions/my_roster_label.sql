CREATE OR REPLACE FUNCTION private.my_roster_label (
  p_connection_id uuid
)
  RETURNS text
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select w.name from public.workspaces w
  join public.connections c on c.id = p_connection_id
  where w.id in (select private.my_workspace_ids()) and w.kind = 'label'
    and c.workspace_id <> w.id
    and not exists (select 1 from public.workspaces x where x.listing_id = p_connection_id)
    and exists (select 1 from public.label_roster(w.id) r where r.connection_id = p_connection_id and r.is_current)
  limit 1
$function$;

GRANT EXECUTE ON FUNCTION "private"."my_roster_label"(uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."my_roster_label"(uuid) FROM PUBLIC;
