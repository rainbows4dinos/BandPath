CREATE OR REPLACE FUNCTION public.is_app_admin()
  RETURNS boolean
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select exists (select 1 from public.app_admins where user_id = auth.uid())
$function$;

GRANT EXECUTE ON FUNCTION "public"."is_app_admin"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."is_app_admin"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."is_app_admin"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."is_app_admin"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."is_app_admin"() FROM PUBLIC, "anon";
