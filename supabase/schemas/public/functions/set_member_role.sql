CREATE OR REPLACE FUNCTION public.set_member_role (
  p_workspace_id uuid,
  p_user_id      uuid,
  p_role         public.member_role
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if private.my_role(p_workspace_id) is distinct from 'owner' then
    raise exception 'owners only' using errcode = 'insufficient_privilege';
  end if;
  perform 1 from public.workspace_members where workspace_id = p_workspace_id for update;
  if p_role = 'member' and not exists (
    select 1 from public.workspace_members
    where workspace_id = p_workspace_id and role = 'owner' and user_id <> p_user_id
  ) then
    raise exception 'a band needs an owner' using errcode = 'check_violation';
  end if;
  update public.workspace_members set role = p_role where workspace_id = p_workspace_id and user_id = p_user_id;
  if not found then
    raise exception 'not a member' using errcode = 'no_data_found';
  end if;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."set_member_role"(uuid, uuid, public.member_role) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."set_member_role"(uuid, uuid, public.member_role) TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_member_role"(uuid, uuid, public.member_role) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."set_member_role"(uuid, uuid, public.member_role) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_member_role"(uuid, uuid, public.member_role) TO "postgres";
