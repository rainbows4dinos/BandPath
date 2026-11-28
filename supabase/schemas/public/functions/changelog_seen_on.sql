CREATE OR REPLACE FUNCTION public.changelog_seen_on()
  RETURNS date
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select coalesce(
    (select s.seen_on from public.changelog_seen s where s.user_id = auth.uid()),
    (select u.created_at::date from auth.users u where u.id = auth.uid())
  )
$function$;

GRANT EXECUTE ON FUNCTION "public"."changelog_seen_on"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."changelog_seen_on"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."changelog_seen_on"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."changelog_seen_on"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."changelog_seen_on"() FROM PUBLIC, "anon";
