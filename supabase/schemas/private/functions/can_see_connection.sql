CREATE OR REPLACE FUNCTION private.can_see_connection (
  p_connection_id uuid
)
  RETURNS boolean
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select exists (
    select 1 from public.connections c
    where c.id = p_connection_id
      and c.merged_into is null
      and (c.workspace_id in (select private.my_workspace_ids())
        or (not c.keep_private and exists (select 1 from private.my_workspace_ids())))
  )
$function$;

GRANT EXECUTE ON FUNCTION "private"."can_see_connection"(uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."can_see_connection"(uuid) FROM PUBLIC;
