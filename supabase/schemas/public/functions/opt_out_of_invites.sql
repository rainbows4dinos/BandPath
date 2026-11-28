CREATE OR REPLACE FUNCTION public.opt_out_of_invites (
  p_token text
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  i public.invites;
begin
  select * into i from public.invites where token_hash = private.token_hash(p_token) for update;
  if not found or i.email is null then
    return;
  end if;
  insert into public.invite_optouts (email) values (i.email) on conflict do nothing;
  update public.invites set revoked_at = coalesce(revoked_at, now())
  where email = i.email and accepted_at is null;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."opt_out_of_invites"(text) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."opt_out_of_invites"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."opt_out_of_invites"(text) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."opt_out_of_invites"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."opt_out_of_invites"(text) TO "postgres";
