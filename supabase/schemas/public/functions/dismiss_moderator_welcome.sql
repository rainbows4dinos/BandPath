CREATE OR REPLACE FUNCTION public.dismiss_moderator_welcome()
  RETURNS void
  LANGUAGE sql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  update public.app_moderators set welcomed_at = now() where user_id = auth.uid() and welcomed_at is null
$function$;

GRANT EXECUTE ON FUNCTION "public"."dismiss_moderator_welcome"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."dismiss_moderator_welcome"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."dismiss_moderator_welcome"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."dismiss_moderator_welcome"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."dismiss_moderator_welcome"() FROM PUBLIC, "anon";
