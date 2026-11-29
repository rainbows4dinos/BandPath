CREATE OR REPLACE FUNCTION private.town_scene (
  p_workspace_id uuid,
  p_place_id     integer,
  p_not          uuid
)
  RETURNS uuid
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select s.id from public.scenes s
  left join public.localities l on l.id = s.locality_id
  where s.workspace_id = p_workspace_id and s.parent_id is null and s.id is distinct from p_not
    and (private.is_town_name(s.name, p_place_id)
      or (l.place_id = p_place_id and exists (select 1 from public.scenes k where k.parent_id = s.id)))
  order by private.is_town_name(s.name, p_place_id) desc, s.created_at
  limit 1
$function$;
