CREATE OR REPLACE FUNCTION public.list_bands()
  RETURNS TABLE (
    workspace_id      uuid,
    name              text,
    created_at        timestamp with time zone,
    members           integer,
    listing_from      text,
    invite_id         uuid,
    invite_email      text,
    invite_expires_at timestamp with time zone,
    kind              text
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select w.id, w.name, w.created_at,
    (select count(*)::integer from public.workspace_members m where m.workspace_id = w.id),
    (select o.name from public.connections c join public.workspaces o on o.id = c.workspace_id
      where c.id = w.listing_id and c.workspace_id <> w.id),
    i.id, i.email, i.expires_at, w.kind
  from public.workspaces w
  left join lateral (
    select i.id, i.email, i.expires_at from public.invites i
    where i.workspace_id = w.id and i.role = 'owner' and i.accepted_at is null and i.revoked_at is null
    order by i.created_at desc limit 1
  ) i on true
  where public.is_app_admin()
  order by w.created_at desc
$function$;

GRANT EXECUTE ON FUNCTION "public"."list_bands"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."list_bands"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."list_bands"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."list_bands"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."list_bands"() FROM PUBLIC, "anon";
