-- Getting Started (#356): bring it back after Put This Away. Written by hand
-- from functions/restore_getting_started.sql.

-- Getting Started (#356): bring it back after Put This Away, for you in
-- this band.
CREATE OR REPLACE FUNCTION public.restore_getting_started (
  p_workspace_id uuid
)
  RETURNS void
  LANGUAGE sql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  update public.workspace_members set getting_started_dismissed_at = null
  where workspace_id = p_workspace_id and user_id = auth.uid()
$function$;

GRANT EXECUTE ON FUNCTION "public"."restore_getting_started"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."restore_getting_started"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."restore_getting_started"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."restore_getting_started"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."restore_getting_started"(uuid) FROM PUBLIC, "anon";
