CREATE OR REPLACE FUNCTION public.remove_member (
  p_workspace_id uuid,
  p_user_id      uuid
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
  if p_user_id = auth.uid() then
    raise exception 'leave instead' using errcode = 'check_violation';
  end if;
  delete from public.workspace_members where workspace_id = p_workspace_id and user_id = p_user_id;
  if not found then
    raise exception 'not a member' using errcode = 'no_data_found';
  end if;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."remove_member"(uuid, uuid) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."remove_member"(uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."remove_member"(uuid, uuid) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."remove_member"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."remove_member"(uuid, uuid) TO "postgres";
