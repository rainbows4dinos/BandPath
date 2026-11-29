CREATE OR REPLACE FUNCTION public.apply_scene_suggestion (
  p_scene_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  s record;
begin
  select * into s from public.scene_suggestions(
    (select workspace_id from public.scenes where id = p_scene_id)) x where x.scene_id = p_scene_id;
  if not found then
    raise exception 'nothing to suggest' using errcode = 'no_data_found';
  end if;
  update public.scenes set
    locality_id = coalesce(locality_id, case when s.place_id is not null
      then private.locality_for(workspace_id, s.place_id) end),
    parent_id = coalesce(parent_id, s.parent_id)
  where id = p_scene_id;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."apply_scene_suggestion"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."apply_scene_suggestion"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."apply_scene_suggestion"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."apply_scene_suggestion"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."apply_scene_suggestion"(uuid) FROM PUBLIC, "anon";
