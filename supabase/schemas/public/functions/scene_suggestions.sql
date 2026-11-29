CREATE OR REPLACE FUNCTION public.scene_suggestions (
  p_workspace_id uuid
)
  RETURNS TABLE (
    scene_id    uuid,
    scene_name  text,
    place_id    integer,
    town        text,
    parent_id   uuid,
    parent_name text
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  with mine as (
    select s.*, coalesce(l.place_id, private.guess_scene_place(s.workspace_id, s.name)) as place
    from public.scenes s
    left join public.localities l on l.id = s.locality_id
    where s.workspace_id = p_workspace_id
      and private.my_role(p_workspace_id) is not null
      and s.town_suggestion_dismissed_at is null
  ),
  guessed as (
    select m.*,
      case when m.parent_id is null and m.place is not null
             and not private.is_town_name(m.name, m.place)
             and not exists (select 1 from public.scenes k where k.parent_id = m.id)
        then private.town_scene(m.workspace_id, m.place, m.id) end as parent
    from mine m
  )
  select g.id, g.name, case when g.locality_id is null then g.place end,
    case when g.locality_id is null then
      (select p.name || coalesce(', ' || coalesce(p.region_code, case when p.country_code <> 'US' then p.country_name end), '')
       from public.places p where p.id = g.place) end,
    g.parent, (select s.name from public.scenes s where s.id = g.parent)
  from guessed g
  where (g.locality_id is null and g.place is not null) or g.parent is not null
  order by lower(g.name)
$function$;

GRANT EXECUTE ON FUNCTION "public"."scene_suggestions"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."scene_suggestions"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."scene_suggestions"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."scene_suggestions"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."scene_suggestions"(uuid) FROM PUBLIC, "anon";
