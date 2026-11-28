CREATE OR REPLACE FUNCTION public.moderator_welcome_pending()
  RETURNS boolean
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select exists (select 1 from public.app_moderators where user_id = auth.uid() and welcomed_at is null)
$function$;

GRANT EXECUTE ON FUNCTION "public"."moderator_welcome_pending"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."moderator_welcome_pending"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."moderator_welcome_pending"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."moderator_welcome_pending"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."moderator_welcome_pending"() FROM PUBLIC, "anon";
