CREATE OR REPLACE FUNCTION public.invitable_people()
  RETURNS TABLE (
    connection_id uuid,
    name          text,
    added_by      text,
    keep_private  boolean
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select c.id, c.name, w.name, c.keep_private
  from public.connections c
  join public.workspaces w on w.id = c.workspace_id
  where public.is_app_admin()
    and c.kind = 'person' and c.merged_into is null
    and not exists (select 1 from public.workspace_members m where m.connection_id = c.id)
  order by lower(c.name)
$function$;

GRANT EXECUTE ON FUNCTION "public"."invitable_people"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."invitable_people"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."invitable_people"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."invitable_people"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."invitable_people"() FROM PUBLIC, "anon";
