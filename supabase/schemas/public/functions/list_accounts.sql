CREATE OR REPLACE FUNCTION public.list_accounts()
  RETURNS TABLE (
    user_id      uuid,
    email        text,
    display_name text,
    bands        text,
    moderator    boolean,
    admin        boolean
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select u.id, u.email::text,
    (select m.display_name from public.workspace_members m where m.user_id = u.id order by m.created_at limit 1),
    (select string_agg(w.name, ', ' order by w.name) from public.workspace_members m
      join public.workspaces w on w.id = m.workspace_id where m.user_id = u.id),
    exists (select 1 from public.app_moderators mo where mo.user_id = u.id),
    exists (select 1 from public.app_admins ad where ad.user_id = u.id)
  from auth.users u
  where public.is_app_admin()
  order by lower(coalesce((select m.display_name from public.workspace_members m where m.user_id = u.id
    order by m.created_at limit 1), u.email))
$function$;

GRANT EXECUTE ON FUNCTION "public"."list_accounts"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."list_accounts"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."list_accounts"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."list_accounts"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."list_accounts"() FROM PUBLIC, "anon";
