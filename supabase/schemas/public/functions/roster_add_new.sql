CREATE OR REPLACE FUNCTION public.roster_add_new (
  p_workspace_id uuid,
  p_name         text
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_id uuid;
begin
  if private.my_role(p_workspace_id) is null
    or not exists (select 1 from public.workspaces w where w.id = p_workspace_id and w.kind = 'label') then
    raise exception 'only a label''s members can change its roster' using errcode = '42501';
  end if;
  if p_name is null or char_length(trim(p_name)) not between 1 and 120 then
    raise exception 'a name is required' using errcode = '23514';
  end if;
  insert into public.connections (workspace_id, name, kind, group_type, person_roles, created_by)
  values (p_workspace_id, trim(p_name), 'group', 'band', '{}', auth.uid())
  returning id into v_id;
  perform public.roster_add(p_workspace_id, v_id);
  return v_id;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."roster_add_new"(uuid, text) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."roster_add_new"(uuid, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."roster_add_new"(uuid, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."roster_add_new"(uuid, text) TO "postgres";

REVOKE ALL ON FUNCTION "public"."roster_add_new"(uuid, text) FROM PUBLIC, "anon";
