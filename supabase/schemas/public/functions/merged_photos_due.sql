CREATE OR REPLACE FUNCTION public.merged_photos_due()
  RETURNS text[]
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select coalesce(array_agg(p), '{}')
  from public.connections c,
    lateral unnest(array[c.photo_path, c.photo_original_path]) p
  where c.merged_into is not null
    and c.merged_at < now() - interval '30 days'
    and c.workspace_id in (select private.my_workspace_ids())
    and p is not null
$function$;

GRANT EXECUTE ON FUNCTION "public"."merged_photos_due"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."merged_photos_due"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."merged_photos_due"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."merged_photos_due"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."merged_photos_due"() FROM PUBLIC, "anon";
