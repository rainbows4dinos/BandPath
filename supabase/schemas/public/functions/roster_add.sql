CREATE OR REPLACE FUNCTION public.roster_add (
  p_workspace_id  uuid,
  p_connection_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if private.my_role(p_workspace_id) is null
    or not exists (select 1 from public.workspaces w where w.id = p_workspace_id and w.kind = 'label') then
    raise exception 'only a label''s members can change its roster' using errcode = 'SE301';
  end if;
  if not exists (
    select 1 from public.connections c
    where c.id = p_connection_id and c.kind = 'group' and c.group_type = 'band' and c.merged_into is null
      and private.can_see_connection(c.id)
  ) then
    raise exception 'only bands go on a roster' using errcode = 'SE302';
  end if;
  insert into public.roster_links (workspace_id, connection_id, added_by)
  values (p_workspace_id, p_connection_id, auth.uid())
  on conflict (workspace_id, connection_id) do update set is_current = true;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."roster_add"(uuid, uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."roster_add"(uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."roster_add"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."roster_add"(uuid, uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."roster_add"(uuid, uuid) FROM PUBLIC, "anon";
