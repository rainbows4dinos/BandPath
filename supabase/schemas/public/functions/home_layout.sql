CREATE OR REPLACE FUNCTION public.home_layout (
  p_workspace_id uuid
)
  RETURNS TABLE (
    shown  text[],
    hidden text[]
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select h.shown, h.hidden from public.home_layouts h
  where h.workspace_id = p_workspace_id and h.user_id = auth.uid()
$function$;

GRANT EXECUTE ON FUNCTION "public"."home_layout"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."home_layout"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."home_layout"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."home_layout"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."home_layout"(uuid) FROM PUBLIC, "anon";
