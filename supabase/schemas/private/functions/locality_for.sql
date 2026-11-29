CREATE OR REPLACE FUNCTION private.locality_for (
  p_workspace_id uuid,
  p_place_id     integer
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_id uuid;
begin
  select id into v_id from public.localities where workspace_id = p_workspace_id and place_id = p_place_id;
  if v_id is null then
    insert into public.localities
      (workspace_id, place_id, name, region, region_code, country, country_code, latitude, longitude)
    select p_workspace_id, p.id, p.name, p.region_name, p.region_code, p.country_name, p.country_code, p.latitude, p.longitude
    from public.places p where p.id = p_place_id
    on conflict (workspace_id, place_id) do nothing
    returning id into v_id;
    if v_id is null then
      select id into v_id from public.localities where workspace_id = p_workspace_id and place_id = p_place_id;
    end if;
  end if;
  return v_id;
end;
$function$;
