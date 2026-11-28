CREATE OR REPLACE FUNCTION public.renew_band_invite (
  p_invite_id uuid
)
  RETURNS text
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_token text := private.invite_token();
begin
  if not public.is_app_admin() then
    raise exception 'only admins' using errcode = '42501';
  end if;
  update public.invites
  set token_hash = private.token_hash(v_token), expires_at = greatest(expires_at, now() + interval '30 days')
  where id = p_invite_id and role = 'owner' and accepted_at is null and revoked_at is null;
  if not found then
    raise exception 'invite closed' using errcode = 'check_violation';
  end if;
  return v_token;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."renew_band_invite"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."renew_band_invite"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."renew_band_invite"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."renew_band_invite"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."renew_band_invite"(uuid) FROM PUBLIC, "anon";
