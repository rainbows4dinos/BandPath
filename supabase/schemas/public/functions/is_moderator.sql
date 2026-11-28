CREATE OR REPLACE FUNCTION public.is_moderator()
  RETURNS boolean
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select exists (select 1 from public.app_moderators where user_id = auth.uid())
    or exists (select 1 from public.app_admins where user_id = auth.uid())
$function$;

GRANT EXECUTE ON FUNCTION "public"."is_moderator"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."is_moderator"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."is_moderator"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."is_moderator"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."is_moderator"() FROM PUBLIC, "anon";
