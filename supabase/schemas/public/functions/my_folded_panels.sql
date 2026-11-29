CREATE OR REPLACE FUNCTION public.my_folded_panels()
  RETURNS text[]
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select f.panels from public.folded_panels f where f.user_id = auth.uid()
$function$;

GRANT EXECUTE ON FUNCTION "public"."my_folded_panels"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."my_folded_panels"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."my_folded_panels"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."my_folded_panels"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."my_folded_panels"() FROM PUBLIC, "anon";
