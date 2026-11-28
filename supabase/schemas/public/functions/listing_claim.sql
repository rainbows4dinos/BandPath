CREATE OR REPLACE FUNCTION public.listing_claim (
  p_connection_id uuid
)
  RETURNS TABLE (
    band   text,
    mine   boolean,
    joined boolean
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select w.name, w.id in (select private.my_workspace_ids()),
    exists (select 1 from public.workspace_members m where m.workspace_id = w.id)
  from public.workspaces w
  where w.listing_id = p_connection_id
    and private.can_see_connection(p_connection_id)
$function$;

GRANT EXECUTE ON FUNCTION "public"."listing_claim"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."listing_claim"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."listing_claim"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."listing_claim"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."listing_claim"(uuid) FROM PUBLIC, "anon";
