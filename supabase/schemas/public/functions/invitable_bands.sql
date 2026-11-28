CREATE OR REPLACE FUNCTION public.invitable_bands()
  RETURNS TABLE (
    connection_id uuid,
    name          text,
    town          text,
    added_by      text,
    group_type    text
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select c.id, c.name, l.name, w.name, c.group_type::text
  from public.connections c
  join public.workspaces w on w.id = c.workspace_id
  left join public.localities l on l.id = c.locality_id
  where public.is_app_admin()
    and c.kind = 'group' and c.group_type in ('band', 'label', 'promoter_collective')
    and c.merged_into is null and not c.keep_private and not c.is_us
    and not exists (select 1 from public.workspaces o where o.listing_id = c.id)
  order by lower(c.name)
$function$;

GRANT EXECUTE ON FUNCTION "public"."invitable_bands"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."invitable_bands"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."invitable_bands"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."invitable_bands"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."invitable_bands"() FROM PUBLIC, "anon";
