CREATE OR REPLACE FUNCTION public.renew_invite_link (
  p_invite_id uuid
)
  RETURNS text
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  i public.invites;
  v_token text := private.invite_token();
begin
  select * into i from public.invites where id = p_invite_id for update;
  if not found or private.my_role(i.workspace_id) is null then
    raise exception 'invite not found' using errcode = 'no_data_found';
  end if;
  if i.invited_by is distinct from auth.uid() and private.my_role(i.workspace_id) <> 'owner' then
    raise exception 'only the sender or an owner' using errcode = 'insufficient_privilege';
  end if;
  if i.accepted_at is not null or i.revoked_at is not null then
    raise exception 'invite closed' using errcode = 'check_violation';
  end if;
  update public.invites
  set token_hash = private.token_hash(v_token), expires_at = greatest(expires_at, now() + interval '30 days')
  where id = p_invite_id;
  return v_token;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."renew_invite_link"(uuid) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."renew_invite_link"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."renew_invite_link"(uuid) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."renew_invite_link"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."renew_invite_link"(uuid) TO "postgres";
