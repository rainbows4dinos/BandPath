CREATE OR REPLACE FUNCTION public.add_band_members (
  p_workspace_id    uuid,
  p_band_id         uuid,
  p_rows            jsonb,
  p_locality_id     uuid    DEFAULT NULL::uuid,
  p_scene_ids       uuid[]  DEFAULT NULL::uuid[],
  p_played_together boolean DEFAULT false
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
declare
  v_row jsonb;
  v_person_id uuid;
  v_name text;
  v_roles text;
  v_added boolean;
  v_results jsonb := '[]'::jsonb;
begin
  if jsonb_typeof(p_rows) is distinct from 'array' then
    raise exception 'rows must be a list' using errcode = 'invalid_parameter_value';
  end if;
  if jsonb_array_length(p_rows) > 40 then
    raise exception 'too many rows' using errcode = 'invalid_parameter_value';
  end if;

  if not exists (
    select 1 from public.connections
    where id = p_band_id and workspace_id = p_workspace_id and kind = 'group' and group_type = 'band'
  ) then
    raise exception 'band not found' using errcode = 'no_data_found';
  end if;

  for v_row in select value from jsonb_array_elements(p_rows) loop
    v_person_id := nullif(v_row ->> 'person_id', '')::uuid;
    v_roles := nullif(trim(coalesce(v_row ->> 'roles', '')), '');

    if v_person_id is not null then
      if not exists (
        select 1 from public.connections
        where id = v_person_id and workspace_id = p_workspace_id and kind = 'person'
      ) then
        raise exception 'person not found' using errcode = 'no_data_found';
      end if;
    else
      v_name := trim(coalesce(v_row ->> 'name', ''));
      insert into public.connections (workspace_id, name, kind, person_roles, locality_id)
      values (p_workspace_id, v_name, 'person', array['musician']::public.person_role[], p_locality_id)
      returning id into v_person_id;
      update public.connection_band_details set played_together = coalesce(p_played_together, false)
      where workspace_id = p_workspace_id and connection_id = v_person_id
        and played_together is distinct from coalesce(p_played_together, false);

      insert into public.connection_scenes (workspace_id, connection_id, scene_id)
      select p_workspace_id, v_person_id, s from unnest(coalesce(p_scene_ids, '{}')) s
      on conflict do nothing;
    end if;

    insert into public.affiliations
      (workspace_id, from_connection_id, to_connection_id, kind, role, is_current)
    values
      (p_workspace_id, v_person_id, p_band_id, 'member', v_roles,
       not coalesce((v_row ->> 'former')::boolean, false))
    on conflict (from_connection_id, to_connection_id, kind) do nothing;
    v_added := found;

    v_results := v_results || jsonb_build_object('person_id', v_person_id, 'added', v_added);
  end loop;

  return v_results;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."add_band_members"(uuid, uuid, jsonb, uuid, uuid[], boolean) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."add_band_members"(uuid, uuid, jsonb, uuid, uuid[], boolean) TO "service_role";

REVOKE ALL ON FUNCTION "public"."add_band_members"(uuid, uuid, jsonb, uuid, uuid[], boolean) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."add_band_members"(uuid, uuid, jsonb, uuid, uuid[], boolean) TO "postgres";

REVOKE ALL ON FUNCTION "public"."add_band_members"(uuid, uuid, jsonb, uuid, uuid[], boolean) FROM PUBLIC, "anon";
