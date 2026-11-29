CREATE OR REPLACE FUNCTION private.import_ids (
  p_import       uuid,
  p_workspace_id uuid
)
  RETURNS uuid[]
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select coalesce((
    select i.connection_ids from public.imports i
    where i.id = p_import and i.workspace_id = p_workspace_id
      and private.my_role(p_workspace_id) is not null
  ), '{}')
$function$;

GRANT EXECUTE ON FUNCTION "private"."import_ids"(uuid, uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."import_ids"(uuid, uuid) FROM PUBLIC;
