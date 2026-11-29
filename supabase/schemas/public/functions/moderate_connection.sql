CREATE OR REPLACE FUNCTION public.moderate_connection (
  p_id                  uuid,
  p_name                text,
  p_kind                public.connection_kind,
  p_person_roles        public.person_role[],
  p_group_type          public.group_type,
  p_can_help_with       text[],
  p_links               jsonb,
  p_place_id            integer                  DEFAULT NULL::integer,
  p_keep_locality_id    uuid                     DEFAULT NULL::uuid,
  p_attributes          jsonb                    DEFAULT NULL::jsonb,
  p_expected_updated_at timestamp with time zone DEFAULT NULL::timestamp WITH time zone
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_old public.connections;
  v_new public.connections;
  v_locality_id uuid;
  v_old_links jsonb;
  v_new_links jsonb;
  v_changes jsonb := '{}';
  v_attributes jsonb := case when p_attributes is null or p_attributes - 'checked_on' = '{}'::jsonb
    then p_attributes - 'checked_on'
    else (p_attributes - 'checked_on') || jsonb_build_object('checked_on', current_date) end;
  v_moderator boolean := public.is_moderator();
  v_band_claim text := coalesce(private.my_claim_band(p_id), private.my_roster_label(p_id));
  v_person_claim text := private.my_person_name(p_id);
  v_by_band text := coalesce(v_band_claim, v_person_claim);
begin
  if not v_moderator and v_by_band is null then
    raise exception 'only moderators can edit other bands'' records' using errcode = '42501';
  end if;
  -- A moderator's fix is a moderator's, even on their own band's listing.
  if v_moderator then
    v_by_band := null;
  elsif v_band_claim is not null and (p_kind is distinct from 'group' or p_group_type is distinct from 'band') then
    raise exception 'a claimed band stays a band' using errcode = '23514';
  elsif v_band_claim is null and p_kind is distinct from 'person' then
    raise exception 'you stay a person' using errcode = '23514';
  end if;

  -- Kept private is fine for your own person (your bands can see it).
  select * into v_old from public.connections
  where id = p_id and merged_into is null and (not keep_private or v_person_claim is not null)
  for update;
  if not found then
    raise exception 'connection not found' using errcode = 'no_data_found';
  end if;
  if p_expected_updated_at is not null and v_old.updated_at <> p_expected_updated_at then
    raise exception 'connection changed since it was opened' using errcode = 'PT409';
  end if;
  if p_name is null or trim(p_name) = '' then
    raise exception 'a name is required' using errcode = '23514';
  end if;

  -- Town: the record's band's locality for the place, added if it's new.
  if p_place_id is not null then
    select id into v_locality_id from public.localities
    where workspace_id = v_old.workspace_id and place_id = p_place_id;
    if v_locality_id is null then
      insert into public.localities
        (workspace_id, place_id, name, region, region_code, country, country_code, latitude, longitude)
      select v_old.workspace_id, p.id, p.name, p.region_name, p.region_code,
             p.country_name, p.country_code, p.latitude, p.longitude
      from public.places p where p.id = p_place_id
      on conflict (workspace_id, place_id) do nothing
      returning id into v_locality_id;
      if v_locality_id is null then
        select id into v_locality_id from public.localities
        where workspace_id = v_old.workspace_id and place_id = p_place_id;
      end if;
      if v_locality_id is null then
        raise exception 'place not found' using errcode = 'no_data_found';
      end if;
    end if;
  elsif p_keep_locality_id is not null then
    -- Only the town it already has (the foreign key keeps it in the band).
    v_locality_id := p_keep_locality_id;
  end if;

  update public.connections set
    name = trim(p_name),
    kind = p_kind,
    person_roles = coalesce(p_person_roles, '{}'),
    group_type = p_group_type,
    can_help_with = coalesce(p_can_help_with, '{}'),
    locality_id = v_locality_id,
    attributes = case
      when v_attributes is null then attributes
      when v_attributes - 'checked_on' = attributes - 'checked_on' then attributes
      else v_attributes end
  where id = p_id
  returning * into v_new;

  select coalesce(jsonb_agg(jsonb_build_object('label', label, 'url', url) order by position), '[]')
    into v_old_links from public.connection_links where connection_id = p_id;
  v_new_links := coalesce((
    select jsonb_agg(jsonb_build_object('label', nullif(trim(l.value ->> 'label'), ''), 'url', l.value ->> 'url') order by l.ord)
    from jsonb_array_elements(coalesce(p_links, '[]'::jsonb)) with ordinality as l (value, ord)), '[]');
  if v_new_links is distinct from v_old_links then
    delete from public.connection_links where connection_id = p_id;
    insert into public.connection_links (workspace_id, connection_id, label, url, position)
    select v_old.workspace_id, p_id, nullif(trim(l.value ->> 'label'), ''), l.value ->> 'url', (l.ord - 1)::smallint
    from jsonb_array_elements(coalesce(p_links, '[]'::jsonb)) with ordinality as l (value, ord);
    v_changes := v_changes || jsonb_build_object('links', jsonb_build_array(v_old_links, v_new_links));
  end if;

  -- The log: each field that changed, before and after.
  select v_changes || coalesce(jsonb_object_agg(k, jsonb_build_array(to_jsonb(v_old) -> k, to_jsonb(v_new) -> k)), '{}')
    into v_changes
  from unnest(array['name', 'kind', 'person_roles', 'group_type', 'can_help_with', 'locality_id', 'attributes']) k
  where to_jsonb(v_old) -> k is distinct from to_jsonb(v_new) -> k;

  if v_changes <> '{}' then
    insert into public.connection_edits (connection_id, edited_by, changes, by_band)
    values (p_id, auth.uid(), v_changes, v_by_band);
  end if;
end;
$function$;

GRANT EXECUTE
  ON FUNCTION "public"."moderate_connection"(uuid, text, public.connection_kind, public.person_role[], public.group_type, text[], jsonb, integer, uuid, jsonb, timestamp
    WITH time zone)
  TO "authenticated";

GRANT EXECUTE
  ON FUNCTION "public"."moderate_connection"(uuid, text, public.connection_kind, public.person_role[], public.group_type, text[], jsonb, integer, uuid, jsonb, timestamp
    WITH time zone)
  TO "service_role";

REVOKE ALL
  ON FUNCTION "public"."moderate_connection"(uuid, text, public.connection_kind, public.person_role[], public.group_type, text[], jsonb, integer, uuid, jsonb, timestamp
    WITH time zone)
  FROM "postgres";

GRANT EXECUTE
  ON FUNCTION "public"."moderate_connection"(uuid, text, public.connection_kind, public.person_role[], public.group_type, text[], jsonb, integer, uuid, jsonb, timestamp
    WITH time zone)
  TO "postgres";

REVOKE ALL
  ON FUNCTION "public"."moderate_connection"(uuid, text, public.connection_kind, public.person_role[], public.group_type, text[], jsonb, integer, uuid, jsonb, timestamp
    WITH time zone)
  FROM PUBLIC, "anon";
