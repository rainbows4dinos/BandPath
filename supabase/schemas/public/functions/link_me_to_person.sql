CREATE OR REPLACE FUNCTION public.link_me_to_person (
  p_workspace_id  uuid,
  p_connection_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if not exists (
    select 1 from public.workspace_members where workspace_id = p_workspace_id and user_id = auth.uid()
  ) then
    raise exception 'not a member' using errcode = 'insufficient_privilege';
  end if;
  if not exists (
    select 1 from public.connections
    where id = p_connection_id and kind = 'person' and merged_into is null
  ) or not (private.can_see_connection(p_connection_id) or private.member_of_my_band(p_connection_id, p_workspace_id)) then
    raise exception 'not a person here' using errcode = 'check_violation';
  end if;
  if exists (
    select 1 from public.workspace_members where connection_id = p_connection_id and user_id <> auth.uid()
  ) then
    raise exception 'someone else' using errcode = 'unique_violation';
  end if;
  perform private.link_me(p_connection_id, p_workspace_id);
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."link_me_to_person"(uuid, uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."link_me_to_person"(uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."link_me_to_person"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."link_me_to_person"(uuid, uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."link_me_to_person"(uuid, uuid) FROM PUBLIC, "anon";
