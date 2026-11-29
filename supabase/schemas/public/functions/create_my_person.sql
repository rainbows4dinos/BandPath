CREATE OR REPLACE FUNCTION public.create_my_person (
  p_workspace_id uuid
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_name text;
  v_us uuid;
  v_id uuid;
begin
  select display_name into v_name from public.workspace_members
  where workspace_id = p_workspace_id and user_id = auth.uid() and connection_id is null;
  if not found then
    if exists (select 1 from public.workspace_members where workspace_id = p_workspace_id and user_id = auth.uid()) then
      raise exception 'already linked' using errcode = 'unique_violation';
    end if;
    raise exception 'not a member' using errcode = 'insufficient_privilege';
  end if;

  insert into public.connections (workspace_id, name, kind, person_roles, created_by)
  values (p_workspace_id, v_name, 'person', '{musician}', auth.uid())
  returning id into v_id;

  select id into v_us from public.connections
  where workspace_id = p_workspace_id and is_us and kind = 'group' and merged_into is null
    and not exists (select 1 from public.connection_band_details d
      where d.workspace_id = p_workspace_id and d.connection_id = connections.id and d.archived_at is not null)
  order by created_at limit 1;
  if v_us is not null then
    insert into public.affiliations (workspace_id, from_connection_id, to_connection_id, kind, is_current)
    values (p_workspace_id, v_id, v_us, 'member', true);
  end if;

  update public.workspace_members set connection_id = v_id
  where workspace_id = p_workspace_id and user_id = auth.uid();
  return v_id;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."create_my_person"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."create_my_person"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."create_my_person"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."create_my_person"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."create_my_person"(uuid) FROM PUBLIC, "anon";
