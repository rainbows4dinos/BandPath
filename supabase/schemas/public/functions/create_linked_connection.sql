CREATE OR REPLACE FUNCTION public.create_linked_connection (
  p_workspace_id     uuid,
  p_other_id         uuid,
  p_new_is_from      boolean,
  p_name             text,
  p_kind             public.connection_kind,
  p_person_roles     public.person_role[],
  p_affiliation_kind public.affiliation_kind,
  p_is_current       boolean,
  p_group_type       public.group_type       DEFAULT NULL::public.group_type,
  p_role             text                    DEFAULT NULL::text,
  p_locality_id      uuid                    DEFAULT NULL::uuid,
  p_scene_ids        uuid[]                  DEFAULT NULL::uuid[],
  p_played_together  boolean                 DEFAULT false
)
  RETURNS uuid
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
declare
  v_new_id uuid;
begin
  if not exists (
    select 1 from public.connections where id = p_other_id and workspace_id = p_workspace_id
  ) then
    raise exception 'connection not found' using errcode = 'no_data_found';
  end if;

  insert into public.connections (workspace_id, name, kind, person_roles, group_type, locality_id)
  values (p_workspace_id, p_name, p_kind, coalesce(p_person_roles, '{}'), p_group_type, p_locality_id)
  returning id into v_new_id;
  -- Played together is the band's own (#181).
  update public.connection_band_details set played_together = coalesce(p_played_together, false)
  where workspace_id = p_workspace_id and connection_id = v_new_id and played_together is distinct from coalesce(p_played_together, false);

  insert into public.connection_scenes (workspace_id, connection_id, scene_id)
  select p_workspace_id, v_new_id, s from unnest(coalesce(p_scene_ids, '{}')) s
  on conflict do nothing;

  insert into public.affiliations
    (workspace_id, from_connection_id, to_connection_id, kind, role, is_current)
  values
    (p_workspace_id,
     case when p_new_is_from then v_new_id else p_other_id end,
     case when p_new_is_from then p_other_id else v_new_id end,
     p_affiliation_kind, p_role, p_is_current);

  return v_new_id;
end;
$function$;

GRANT EXECUTE
  ON FUNCTION
    "public"."create_linked_connection"(uuid, uuid, boolean, text, public.connection_kind, public.person_role[], public.affiliation_kind, boolean, public.group_type, text, uuid,
    uuid[], boolean)
  TO "authenticated";

GRANT EXECUTE
  ON FUNCTION
    "public"."create_linked_connection"(uuid, uuid, boolean, text, public.connection_kind, public.person_role[], public.affiliation_kind, boolean, public.group_type, text, uuid,
    uuid[], boolean)
  TO "service_role";

REVOKE ALL
  ON FUNCTION
    "public"."create_linked_connection"(uuid, uuid, boolean, text, public.connection_kind, public.person_role[], public.affiliation_kind, boolean, public.group_type, text, uuid,
    uuid[], boolean)
  FROM "postgres";

GRANT EXECUTE
  ON FUNCTION
    "public"."create_linked_connection"(uuid, uuid, boolean, text, public.connection_kind, public.person_role[], public.affiliation_kind, boolean, public.group_type, text, uuid,
    uuid[], boolean)
  TO "postgres";

REVOKE ALL
  ON FUNCTION
    "public"."create_linked_connection"(uuid, uuid, boolean, text, public.connection_kind, public.person_role[], public.affiliation_kind, boolean, public.group_type, text, uuid,
    uuid[], boolean)
  FROM PUBLIC, "anon";
