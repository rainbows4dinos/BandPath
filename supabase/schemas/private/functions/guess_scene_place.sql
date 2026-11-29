CREATE OR REPLACE FUNCTION private.guess_scene_place (
  p_workspace_id uuid,
  p_name         text
)
  RETURNS integer
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  with hits as (
    select a.place_id from public.place_aliases a where private.has_word(p_name, a.alias)
    union
    select p.id from public.places p
    where p.id in (select place_id from public.place_aliases)
      and (private.has_word(p_name, p.name) or private.has_word(p_name, p.ascii_name))
    union
    select l.place_id from public.localities l
    where l.workspace_id = p_workspace_id and l.place_id is not null and char_length(l.name) >= 3
      and private.has_word(p_name, l.name)
  ),
  home as (
    select l.place_id from public.workspaces w
    join public.connections c on c.id = w.listing_id
    join public.localities l on l.id = c.locality_id
    where w.id = p_workspace_id
  )
  select case
    when (select count(*) from hits) = 1 then (select place_id from hits)
    else (select place_id from hits where place_id in (select place_id from home) limit 1)
  end
$function$;
