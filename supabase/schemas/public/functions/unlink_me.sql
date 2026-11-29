CREATE OR REPLACE FUNCTION public.unlink_me (
  p_workspace_id uuid
)
  RETURNS void
  LANGUAGE sql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  update public.workspace_members set connection_id = null
  where workspace_id = p_workspace_id and user_id = auth.uid();
$function$;

GRANT EXECUTE ON FUNCTION "public"."unlink_me"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."unlink_me"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."unlink_me"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."unlink_me"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."unlink_me"(uuid) FROM PUBLIC, "anon";
