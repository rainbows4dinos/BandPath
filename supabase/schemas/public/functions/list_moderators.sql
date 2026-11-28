CREATE OR REPLACE FUNCTION public.list_moderators()
  RETURNS TABLE (
    user_id      uuid,
    email        text,
    display_name text,
    granted_at   timestamp with time zone,
    admin        boolean
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select u.id, u.email::text,
    (select m.display_name from public.workspace_members m where m.user_id = u.id order by m.created_at limit 1),
    coalesce(mo.granted_at, ad.created_at), ad.user_id is not null
  from auth.users u
  left join public.app_moderators mo on mo.user_id = u.id
  left join public.app_admins ad on ad.user_id = u.id
  where public.is_app_admin() and (mo.user_id is not null or ad.user_id is not null)
  order by ad.user_id is null, lower(u.email)
$function$;

GRANT EXECUTE ON FUNCTION "public"."list_moderators"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."list_moderators"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."list_moderators"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."list_moderators"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."list_moderators"() FROM PUBLIC, "anon";
