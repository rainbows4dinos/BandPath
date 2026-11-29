CREATE OR REPLACE FUNCTION private.record_import (
  p_workspace_id uuid,
  p_ids          uuid[]
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_id uuid;
begin
  if private.my_role(p_workspace_id) is null then
    raise exception 'not a member' using errcode = '42501';
  end if;
  insert into public.imports (workspace_id, connection_ids)
  values (p_workspace_id, coalesce(p_ids, '{}'))
  returning id into v_id;
  return v_id;
end;
$function$;

GRANT EXECUTE ON FUNCTION "private"."record_import"(uuid, uuid[]) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."record_import"(uuid, uuid[]) FROM PUBLIC;
