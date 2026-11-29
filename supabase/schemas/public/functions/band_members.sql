CREATE OR REPLACE FUNCTION public.band_members (
  p_workspace_id uuid
)
  RETURNS TABLE (
    user_id      uuid,
    display_name text,
    role         public.member_role,
    email        text,
    joined_at    timestamp with time zone
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select m.user_id, m.display_name, m.role, u.email::text, m.created_at
  from public.workspace_members m join auth.users u on u.id = m.user_id
  where m.workspace_id = p_workspace_id and private.my_role(p_workspace_id) is not null
  order by m.created_at
$function$;

GRANT EXECUTE ON FUNCTION "public"."band_members"(uuid) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."band_members"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."band_members"(uuid) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."band_members"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."band_members"(uuid) TO "postgres";
