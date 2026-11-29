CREATE OR REPLACE FUNCTION public.dismiss_scene_suggestion (
  p_scene_id uuid
)
  RETURNS void
  LANGUAGE sql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  update public.scenes set town_suggestion_dismissed_at = now()
  where id = p_scene_id and private.my_role(workspace_id) is not null
$function$;

GRANT EXECUTE ON FUNCTION "public"."dismiss_scene_suggestion"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."dismiss_scene_suggestion"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."dismiss_scene_suggestion"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."dismiss_scene_suggestion"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."dismiss_scene_suggestion"(uuid) FROM PUBLIC, "anon";
