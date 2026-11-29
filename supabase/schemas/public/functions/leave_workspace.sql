CREATE OR REPLACE FUNCTION public.leave_workspace (
  p_workspace_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_role public.member_role;
begin
  select role into v_role from public.workspace_members
  where workspace_id = p_workspace_id and user_id = auth.uid()
  for update;
  if not found then
    raise exception 'not a member' using errcode = 'no_data_found';
  end if;

  if v_role = 'owner' and not exists (
    select 1 from public.workspace_members
    where workspace_id = p_workspace_id and role = 'owner' and user_id <> auth.uid()
  ) then
    raise exception 'the last owner can''t leave' using errcode = 'check_violation';
  end if;

  delete from public.workspace_members where workspace_id = p_workspace_id and user_id = auth.uid();
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."leave_workspace"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."leave_workspace"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."leave_workspace"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."leave_workspace"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."leave_workspace"(uuid) FROM PUBLIC, "anon";
