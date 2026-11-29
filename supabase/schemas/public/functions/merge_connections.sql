CREATE OR REPLACE FUNCTION public.merge_connections (
  p_keep  uuid,
  p_merge uuid[],
  p_photo jsonb  DEFAULT NULL::jsonb
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_ws uuid;
  k public.connections;
  l public.connections;
  -- This band's private layer (#181) on the kept one and on each merged one.
  kd public.connection_band_details;
  ld public.connection_band_details;
  v_ids uuid[];
  v_lose uuid;
  v_log jsonb := '[]';
  v_old jsonb := '{}';
  v_new jsonb;
  r record;
  e record;
  v_pos integer;
  v_merge uuid;
  v_notes text;
  v_summary jsonb;
begin
  v_ids := array(select distinct x from unnest(p_merge) x where x is not null);
  if cardinality(v_ids) = 0 then
    raise exception 'pick at least one connection to merge' using errcode = 'invalid_parameter_value';
  end if;
  if cardinality(v_ids) > 20 then
    raise exception 'merge up to 20 at a time' using errcode = 'invalid_parameter_value';
  end if;
  if p_keep = any(v_ids) then
    raise exception 'a connection can''t be merged into itself' using errcode = 'invalid_parameter_value';
  end if;

  select * into k from public.connections where id = p_keep for update;
  if not found or k.workspace_id not in (select private.my_workspace_ids()) or k.merged_into is not null then
    raise exception 'connection not found' using errcode = 'no_data_found';
  end if;
  v_ws := k.workspace_id;
  select * into kd from public.connection_band_details where workspace_id = v_ws and connection_id = p_keep for update;

  perform 1 from public.connections c where c.id = any(v_ids) for update;
  if (select count(*) from public.connections c
      where c.id = any(v_ids) and c.workspace_id = v_ws and c.merged_into is null) <> cardinality(v_ids) then
    raise exception 'connection not found' using errcode = 'no_data_found';
  end if;
  if not k.is_us and k.kind <> 'group'
     and exists (select 1 from public.connections c where c.id = any(v_ids) and c.is_us) then
    raise exception 'our band can only be merged into a group' using errcode = 'check_violation';
  end if;

  perform set_config('seeens.merging', 'on', true);

  -- Fill order: the most complete first, so it wins any blank.
  v_ids := array(select x from unnest(v_ids) x order by private.connection_weight(x) desc, x);
  select jsonb_agg(jsonb_build_object('id', c.id, 'name', c.name, 'kind', c.kind,
      'group_type', c.group_type, 'person_roles', c.person_roles, 'catalog_no', c.catalog_no)
    order by array_position(v_ids, c.id))
  into v_summary from public.connections c where c.id = any(v_ids);

  -- The kept row's values before anything fills in, for undo.
  v_old := jsonb_build_object(
    'locality_id', k.locality_id, 'email', kd.email, 'phone', kd.phone, 'notes', kd.notes,
    'can_help_with', to_jsonb(k.can_help_with), 'played_together', coalesce(kd.played_together, false),
    'person_roles', to_jsonb(k.person_roles), 'attributes', k.attributes, 'is_us', k.is_us);

  foreach v_lose in array v_ids loop
    select * into l from public.connections where id = v_lose;
    select * into ld from public.connection_band_details where workspace_id = v_ws and connection_id = v_lose;

    -- Blanks on the kept one: this band's private layer, then the record.
    v_notes := nullif(btrim(coalesce(ld.notes, '')), '');
    update public.connection_band_details d set
      email = coalesce(d.email, ld.email),
      phone = coalesce(d.phone, ld.phone),
      notes = case
        when v_notes is null then d.notes
        when coalesce(btrim(d.notes), '') = '' then ld.notes
        when position(v_notes in d.notes) > 0 then d.notes
        else d.notes || E'\n\n' || 'From ' || l.name || ':' || E'\n' || ld.notes end,
      played_together = d.played_together or coalesce(ld.played_together, false)
    where d.workspace_id = v_ws and d.connection_id = p_keep;
    update public.connections c set
      locality_id = coalesce(c.locality_id, l.locality_id),
      can_help_with = array(select distinct x from unnest(c.can_help_with || l.can_help_with) x),
      person_roles = case when c.kind = 'person' and l.kind = 'person'
        then array(select distinct x from unnest(c.person_roles || l.person_roles) x)
        else c.person_roles end,
      attributes = l.attributes || c.attributes
    where c.id = p_keep;

    -- The photo, copied by the app into the kept one's folder.
    if p_photo is not null and v_lose = v_ids[1] then
      update public.connections c set
        photo_path = p_photo ->> 'path',
        photo_original_path = p_photo ->> 'original_path',
        photo_settings = p_photo -> 'settings',
        photo_alt = nullif(left(p_photo ->> 'alt', 300), '')
      where c.id = p_keep and c.photo_path is null;
      if found then
        v_log := v_log || jsonb_build_object('op', 'photo', 'path', p_photo ->> 'path',
          'original_path', p_photo ->> 'original_path');
      end if;
    end if;

    -- Only one connection can be us. The kept one takes it.
    if l.is_us then
      update public.connections set is_us = false where id = v_lose;
      update public.connections set is_us = true where id = p_keep;
      v_log := v_log || jsonb_build_object('op', 'us', 'from', v_lose);
    end if;

    -- Links: append after the kept one's, skipping URLs it already has.
    select coalesce(max(position), -1) into v_pos from public.connection_links where connection_id = p_keep;
    for r in select * from public.connection_links where connection_id = v_lose order by position, created_at loop
      if exists (
        select 1 from public.connection_links x
        where x.connection_id = p_keep
          and lower(regexp_replace(regexp_replace(x.url, '^https?://(www\.)?', '', 'i'), '/+$', ''))
            = lower(regexp_replace(regexp_replace(r.url, '^https?://(www\.)?', '', 'i'), '/+$', ''))) then
        delete from public.connection_links where id = r.id;
        v_log := v_log || jsonb_build_object('op', 'restore', 't', 'connection_links', 'row', to_jsonb(r));
      else
        v_pos := v_pos + 1;
        update public.connection_links set connection_id = p_keep, position = v_pos where id = r.id;
        v_log := v_log || jsonb_build_object('op', 'link', 'id', r.id, 'from', v_lose, 'pos', r.position);
      end if;
    end loop;

    -- Scenes.
    for r in select * from public.connection_scenes where connection_id = v_lose loop
      if exists (select 1 from public.connection_scenes x where x.connection_id = p_keep and x.scene_id = r.scene_id) then
        delete from public.connection_scenes where connection_id = v_lose and scene_id = r.scene_id;
        v_log := v_log || jsonb_build_object('op', 'restore', 't', 'connection_scenes', 'row', to_jsonb(r));
      else
        update public.connection_scenes set connection_id = p_keep
        where connection_id = v_lose and scene_id = r.scene_id;
        v_log := v_log || jsonb_build_object('op', 'scene', 'scene', r.scene_id, 'from', v_lose);
      end if;
    end loop;

    -- Affiliations, both directions. A link to the kept one (or between two
    -- that are both being merged) would point at itself: dropped. One that
    -- the kept one already has is dropped too, after filling its blanks.
    for r in select * from public.affiliations a where a.from_connection_id = v_lose or a.to_connection_id = v_lose loop
      if r.from_connection_id = v_lose and r.to_connection_id = p_keep
         or r.to_connection_id = v_lose and r.from_connection_id = p_keep then
        delete from public.affiliations where id = r.id;
        v_log := v_log || jsonb_build_object('op', 'restore', 't', 'affiliations', 'row', to_jsonb(r));
        continue;
      end if;

      select * into e from public.affiliations a
      where a.id <> r.id and a.kind = r.kind
        and a.from_connection_id = case when r.from_connection_id = v_lose then p_keep else r.from_connection_id end
        and a.to_connection_id = case when r.to_connection_id = v_lose then p_keep else r.to_connection_id end;
      if found then
        if (e.role is null and r.role is not null) or (e.notes is null and r.notes is not null) then
          update public.affiliations set role = coalesce(role, r.role), notes = coalesce(notes, r.notes) where id = e.id;
          v_log := v_log || jsonb_build_object('op', 'aff_fill', 'id', e.id, 'role', e.role, 'notes', e.notes,
            'new_role', coalesce(e.role, r.role), 'new_notes', coalesce(e.notes, r.notes));
        end if;
        delete from public.affiliations where id = r.id;
        v_log := v_log || jsonb_build_object('op', 'restore', 't', 'affiliations', 'row', to_jsonb(r));
      elsif r.from_connection_id = v_lose then
        update public.affiliations set from_connection_id = p_keep where id = r.id;
        v_log := v_log || jsonb_build_object('op', 'move', 't', 'affiliations', 'col', 'from_connection_id', 'id', r.id, 'from', v_lose);
      else
        update public.affiliations set to_connection_id = p_keep where id = r.id;
        v_log := v_log || jsonb_build_object('op', 'move', 't', 'affiliations', 'col', 'to_connection_id', 'id', r.id, 'from', v_lose);
      end if;
    end loop;

    -- Outreach and status history move as they are.
    for r in select id from public.outreach_entries where connection_id = v_lose loop
      update public.outreach_entries set connection_id = p_keep where id = r.id;
      v_log := v_log || jsonb_build_object('op', 'move', 't', 'outreach_entries', 'col', 'connection_id', 'id', r.id, 'from', v_lose);
    end loop;
    for r in select id from public.connection_status_changes where connection_id = v_lose loop
      update public.connection_status_changes set connection_id = p_keep where id = r.id;
      v_log := v_log || jsonb_build_object('op', 'move_n', 't', 'connection_status_changes', 'id', r.id, 'from', v_lose);
    end loop;

    -- Plans: only one can be open. If the kept one has one, this one's
    -- open plan is closed as dropped before it moves over.
    for r in select id, status from public.next_actions where connection_id = v_lose loop
      if r.status = 'open' and exists (
        select 1 from public.next_actions n where n.connection_id = p_keep and n.status = 'open') then
        update public.next_actions set status = 'dropped', closed_at = now(), closed_by = auth.uid() where id = r.id;
        v_log := v_log || jsonb_build_object('op', 'reopen', 'id', r.id);
      end if;
      update public.next_actions set connection_id = p_keep where id = r.id;
      v_log := v_log || jsonb_build_object('op', 'move', 't', 'next_actions', 'col', 'connection_id', 'id', r.id, 'from', v_lose);
    end loop;

    update public.connections set merged_into = p_keep, merged_at = now() where id = v_lose;
  end loop;

  select jsonb_build_object(
    'locality_id', c.locality_id, 'email', d.email, 'phone', d.phone, 'notes', d.notes,
    'can_help_with', to_jsonb(c.can_help_with), 'played_together', coalesce(d.played_together, false),
    'person_roles', to_jsonb(c.person_roles), 'attributes', c.attributes, 'is_us', c.is_us)
  into v_new from public.connections c
  left join public.connection_band_details d on d.workspace_id = c.workspace_id and d.connection_id = c.id
  where c.id = p_keep;
  v_log := jsonb_build_array(jsonb_build_object('op', 'keep', 'old', v_old, 'new', v_new)) || v_log;

  insert into public.connection_merges (workspace_id, keep_id, merged_ids, merged_summary, log)
  values (v_ws, p_keep, v_ids, v_summary, v_log)
  returning id into v_merge;

  perform set_config('seeens.merging', 'off', true);
  return v_merge;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."merge_connections"(uuid, uuid[], jsonb) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."merge_connections"(uuid, uuid[], jsonb) TO "service_role";

REVOKE ALL ON FUNCTION "public"."merge_connections"(uuid, uuid[], jsonb) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."merge_connections"(uuid, uuid[], jsonb) TO "postgres";

REVOKE ALL ON FUNCTION "public"."merge_connections"(uuid, uuid[], jsonb) FROM PUBLIC, "anon";
