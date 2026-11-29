CREATE OR REPLACE FUNCTION public.revoke_moderator (
  p_user_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if not public.is_app_admin() then
    raise exception 'only admins can remove moderators' using errcode = '42501';
  end if;
  delete from public.app_moderators where user_id = p_user_id;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."revoke_moderator"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."revoke_moderator"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."revoke_moderator"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."revoke_moderator"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."revoke_moderator"(uuid) FROM PUBLIC, "anon";
