CREATE OR REPLACE FUNCTION private.my_person_name (
  p_connection_id uuid
)
  RETURNS text
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select m.display_name from public.workspace_members m
  join public.connections c on c.id = m.connection_id
  where m.connection_id = p_connection_id and m.user_id = auth.uid() and c.workspace_id <> m.workspace_id
  order by m.created_at
  limit 1
$function$;

GRANT EXECUTE ON FUNCTION "private"."my_person_name"(uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."my_person_name"(uuid) FROM PUBLIC;
