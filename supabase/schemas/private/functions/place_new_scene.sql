CREATE OR REPLACE FUNCTION private.place_new_scene()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_place integer;
begin
  if new.locality_id is null then
    v_place := private.guess_scene_place(new.workspace_id, new.name);
    if v_place is not null then
      new.locality_id := private.locality_for(new.workspace_id, v_place);
    end if;
  else
    select place_id into v_place from public.localities where id = new.locality_id;
  end if;
  if new.parent_id is null and v_place is not null and not private.is_town_name(new.name, v_place) then
    new.parent_id := private.town_scene(new.workspace_id, v_place, new.id);
  end if;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "private"."place_new_scene"() FROM PUBLIC;
