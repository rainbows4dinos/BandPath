CREATE OR REPLACE FUNCTION private.is_town_name (
  p_name     text,
  p_place_id integer
)
  RETURNS boolean
  LANGUAGE sql
  STABLE
  SET search_path TO ''
  AS $function$
  select exists (select 1 from public.places p where p.id = p_place_id
                   and lower(btrim(p_name)) in (lower(p.name), lower(p.ascii_name)))
      or exists (select 1 from public.place_aliases a where a.place_id = p_place_id
                   and lower(btrim(p_name)) = lower(a.alias))
$function$;
