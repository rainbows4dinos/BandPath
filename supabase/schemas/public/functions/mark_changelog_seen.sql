CREATE OR REPLACE FUNCTION public.mark_changelog_seen (
  p_on date
)
  RETURNS void
  LANGUAGE sql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  insert into public.changelog_seen (user_id, seen_on)
  select auth.uid(), least(p_on, current_date + 1)
  where auth.uid() is not null
  on conflict (user_id) do update set seen_on = greatest(public.changelog_seen.seen_on, excluded.seen_on)
$function$;

GRANT EXECUTE ON FUNCTION "public"."mark_changelog_seen"(date) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."mark_changelog_seen"(date) TO "service_role";

REVOKE ALL ON FUNCTION "public"."mark_changelog_seen"(date) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."mark_changelog_seen"(date) TO "postgres";

REVOKE ALL ON FUNCTION "public"."mark_changelog_seen"(date) FROM PUBLIC, "anon";
