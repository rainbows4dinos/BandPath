CREATE OR REPLACE FUNCTION public.undo_merge (
  p_merge uuid
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  m public.connection_merges;
  s jsonb;
  v_old jsonb;
  v_new jsonb;
  v_col text;
  v_cur jsonb;
  v_set text[] := '{}';
begin
  select * into m from public.connection_merges where id = p_merge for update;
  if not found or m.workspace_id not in (select private.my_workspace_ids()) then
    raise exception 'merge not found' using errcode = 'no_data_found';
  end if;
  if m.undone_at is not null then
    raise exception 'that merge was already undone' using errcode = 'check_violation';
  end if;
  if m.purged_at is not null or m.merged_at < now() - interval '30 days' then
    raise exception 'that merge is more than 30 days old' using errcode = 'check_violation';
  end if;
  if exists (select 1 from public.connections c where c.id = m.keep_id and c.merged_into is not null) then
    raise exception 'undo the later merge first' using errcode = 'check_violation';
  end if;

  perform 1 from public.connections c where c.id = m.keep_id or c.id = any(m.merged_ids) for update;
  perform set_config('seeens.merging', 'on', true);

  -- Bring the merged-away ones back first, so rows can point at them again.
  update public.connections set merged_into = null, merged_at = null
  where id = any(m.merged_ids) and merged_into = m.keep_id;

  for s in select value from jsonb_array_elements(m.log) with ordinality as t(value, n) order by n desc loop
    case s ->> 'op'
      when 'move' then
        if s ->> 't' not in ('affiliations', 'outreach_entries', 'next_actions') then
          raise exception 'unknown table in merge log';
        end if;
        execute format('update public.%I set %I = $1 where id = $2 and %I = $3',
          s ->> 't', coalesce(s ->> 'col', 'connection_id'), coalesce(s ->> 'col', 'connection_id'))
          using (s ->> 'from')::uuid, (s ->> 'id')::uuid, m.keep_id;
      when 'move_n' then
        update public.connection_status_changes set connection_id = (s ->> 'from')::uuid
        where id = (s ->> 'id')::bigint and connection_id = m.keep_id;
      when 'link' then
        update public.connection_links set connection_id = (s ->> 'from')::uuid, position = (s ->> 'pos')::smallint
        where id = (s ->> 'id')::uuid and connection_id = m.keep_id;
      when 'scene' then
        update public.connection_scenes set connection_id = (s ->> 'from')::uuid
        where connection_id = m.keep_id and scene_id = (s ->> 'scene')::uuid;
      when 'restore' then
        if s ->> 't' not in ('affiliations', 'connection_links', 'connection_scenes') then
          raise exception 'unknown table in merge log';
        end if;
        execute format('insert into public.%I select * from jsonb_populate_record(null::public.%I, $1) on conflict do nothing',
          s ->> 't', s ->> 't')
          using s -> 'row';
      when 'aff_fill' then
        update public.affiliations a set
          role = case when a.role is not distinct from s ->> 'new_role' then s ->> 'role' else a.role end,
          notes = case when a.notes is not distinct from s ->> 'new_notes' then s ->> 'notes' else a.notes end
        where a.id = (s ->> 'id')::uuid;
      when 'reopen' then
        update public.next_actions set status = 'open', closed_at = null, closed_by = null
        where id = (s ->> 'id')::uuid and status = 'dropped'
          and not exists (select 1 from public.next_actions n
            where n.connection_id = public.next_actions.connection_id and n.status = 'open');
      when 'photo' then
        -- The copied photo comes off unless it's been replaced since. The app
        -- deletes the copied files after.
        update public.connections set photo_path = null, photo_original_path = null, photo_settings = null, photo_alt = null
        where id = m.keep_id and photo_path = s ->> 'path';
      when 'us' then
        update public.connections set is_us = false where id = m.keep_id;
        update public.connections set is_us = true where id = (s ->> 'from')::uuid;
      when 'keep' then
        -- Revert each filled-in value that's still what the merge left.
        v_old := s -> 'old';
        v_new := s -> 'new';
        -- The record and this band's private layer (#181), as the log saw them.
        select to_jsonb(c) || jsonb_build_object('email', d.email, 'phone', d.phone, 'notes', d.notes,
            'played_together', coalesce(d.played_together, false))
        into v_cur from public.connections c
        left join public.connection_band_details d on d.workspace_id = c.workspace_id and d.connection_id = c.id
        where c.id = m.keep_id;
        for v_col in select jsonb_object_keys(v_old) loop
          if v_col <> 'is_us' and v_cur -> v_col is not distinct from v_new -> v_col
             and v_old -> v_col is distinct from v_new -> v_col then
            v_set := v_set || v_col;
          end if;
        end loop;
        update public.connections c set
          locality_id = case when 'locality_id' = any(v_set) then (v_old ->> 'locality_id')::uuid else c.locality_id end,
          can_help_with = case when 'can_help_with' = any(v_set)
            then array(select jsonb_array_elements_text(v_old -> 'can_help_with')) else c.can_help_with end,
          person_roles = case when 'person_roles' = any(v_set)
            then array(select jsonb_array_elements_text(v_old -> 'person_roles'))::public.person_role[] else c.person_roles end,
          attributes = case when 'attributes' = any(v_set) then v_old -> 'attributes' else c.attributes end
        where c.id = m.keep_id;
        update public.connection_band_details d set
          email = case when 'email' = any(v_set) then v_old ->> 'email' else d.email end,
          phone = case when 'phone' = any(v_set) then v_old ->> 'phone' else d.phone end,
          notes = case when 'notes' = any(v_set) then v_old ->> 'notes' else d.notes end,
          played_together = case when 'played_together' = any(v_set)
            then (v_old ->> 'played_together')::boolean else d.played_together end
        where d.workspace_id = m.workspace_id and d.connection_id = m.keep_id;
      else
        raise exception 'unknown step in merge log';
    end case;
  end loop;

  update public.connection_merges set undone_at = now(), undone_by = auth.uid() where id = p_merge;
  perform set_config('seeens.merging', 'off', true);
  return m.keep_id;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."undo_merge"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."undo_merge"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."undo_merge"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."undo_merge"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."undo_merge"(uuid) FROM PUBLIC, "anon";
