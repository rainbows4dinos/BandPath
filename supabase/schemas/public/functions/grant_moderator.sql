CREATE OR REPLACE FUNCTION public.grant_moderator (
  p_email text
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_user uuid;
begin
  if not public.is_app_admin() then
    raise exception 'only admins can make moderators' using errcode = '42501';
  end if;
  select id into v_user from auth.users where lower(email) = lower(trim(p_email));
  if v_user is null then
    raise exception 'no account with that email' using errcode = 'no_data_found';
  end if;
  insert into public.app_moderators (user_id, granted_by) values (v_user, auth.uid())
  on conflict (user_id) do nothing;
  return v_user;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."grant_moderator"(text) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."grant_moderator"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."grant_moderator"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."grant_moderator"(text) TO "postgres";

REVOKE ALL ON FUNCTION "public"."grant_moderator"(text) FROM PUBLIC, "anon";
