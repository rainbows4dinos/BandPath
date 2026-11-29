SET local check_function_bodies = off;

CREATE OR REPLACE FUNCTION public.accept_invite (
  p_token        text,
  p_display_name text
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  i public.invites;
  v_email text;
  v_name text;
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = 'insufficient_privilege';
  end if;
  select * into i from public.invites where token_hash = private.token_hash(p_token) for update;
  if not found then
    raise exception 'invite not found' using errcode = 'no_data_found';
  end if;
  if i.accepted_at is not null or i.revoked_at is not null or i.expires_at <= now() then
    raise exception 'invite closed' using errcode = 'SE106';
  end if;
  select lower(u.email) into v_email from auth.users u where u.id = auth.uid();
  if i.email is not null and i.email is distinct from v_email then
    raise exception 'wrong email' using errcode = 'SE105';
  end if;

  v_name := coalesce(
    nullif(left(btrim(coalesce(p_display_name, '')), 80), ''),
    (select m.display_name from public.workspace_members m where m.user_id = auth.uid() order by m.created_at limit 1),
    i.name,
    initcap(split_part(v_email, '@', 1)));

  insert into public.workspace_members (workspace_id, user_id, role, display_name)
  values (i.workspace_id, auth.uid(), i.role, v_name)
  on conflict (workspace_id, user_id) do nothing;

  if i.connection_id is not null
    and exists (select 1 from public.connections c where c.id = i.connection_id and c.kind = 'person' and c.merged_into is null)
    and not exists (select 1 from public.workspace_members m where m.connection_id = i.connection_id and m.user_id <> auth.uid())
  then
    perform private.link_me(i.connection_id, i.workspace_id);
  end if;

  update public.invites set accepted_at = now(), accepted_by = auth.uid() where id = i.id;
  return i.workspace_id;
end;
$function$;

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
    raise exception 'too many rows' using errcode = 'SE701';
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

CREATE OR REPLACE FUNCTION public.add_place_alias (
  p_alias    text,
  p_place_id integer
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_alias text := btrim(coalesce(p_alias, ''));
begin
  if not public.is_moderator() then
    raise exception 'only moderators' using errcode = 'SE404';
  end if;
  if char_length(v_alias) not between 2 and 40 or v_alias !~ '^[[:alnum:]][[:alnum:] .''-]*$' then
    raise exception 'not a nickname' using errcode = 'SE602';
  end if;
  if not exists (select 1 from public.places where id = p_place_id) then
    raise exception 'place not found' using errcode = 'no_data_found';
  end if;
  if exists (select 1 from public.place_aliases where lower(alias) = lower(v_alias)) then
    raise exception 'already a nickname' using errcode = 'SE601';
  end if;
  insert into public.place_aliases (alias, place_id) values (v_alias, p_place_id);
end;
$function$;

CREATE OR REPLACE FUNCTION public.cancel_band_invite (
  p_invite_id uuid
)
  RETURNS text
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_workspace uuid;
  v_band text;
begin
  if not public.is_app_admin() then
    raise exception 'only admins' using errcode = '42501';
  end if;
  select i.workspace_id into v_workspace from public.invites i
  where i.id = p_invite_id and i.role = 'owner' and i.accepted_at is null and i.revoked_at is null;
  if not found then
    raise exception 'invite closed' using errcode = 'SE106';
  end if;
  if exists (select 1 from public.workspace_members m where m.workspace_id = v_workspace) then
    raise exception 'band has members' using errcode = 'SE107';
  end if;
  delete from public.workspaces where id = v_workspace returning name into v_band;
  return v_band;
end;
$function$;

CREATE OR REPLACE FUNCTION public.create_invite (
  p_workspace_id uuid,
  p_email        text,
  p_name         text,
  p_role         public.member_role,
  p_person_id    uuid               DEFAULT NULL::uuid
)
  RETURNS TABLE (
    invite_id     uuid,
    token         text,
    existing      boolean,
    first_sent_by text
  )
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_me public.member_role := private.my_role(p_workspace_id);
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
  v_name text := nullif(left(btrim(coalesce(p_name, '')), 80), '');
  v_token text := private.invite_token();
  v_inviter text;
  v_open record;
  v_person public.connections;
begin
  if v_me is null then
    raise exception 'not a member' using errcode = 'insufficient_privilege';
  end if;
  if p_role = 'owner' and v_me <> 'owner' then
    raise exception 'only owners can invite owners' using errcode = 'insufficient_privilege';
  end if;
  if v_email is not null and v_email !~ '^[^\s@]+@[^\s@]+\.[^\s@]+$' then
    raise exception 'not an email address' using errcode = 'invalid_parameter_value';
  end if;
  if v_email is not null and exists (
    select 1 from public.workspace_members m join auth.users u on u.id = m.user_id
    where m.workspace_id = p_workspace_id and lower(u.email) = v_email
  ) then
    raise exception 'already a member' using errcode = 'unique_violation';
  end if;
  if v_email is not null and exists (select 1 from public.invite_optouts o where o.email = v_email) then
    raise exception 'opted out' using errcode = 'check_violation';
  end if;

  -- Who they are in the directory, if the inviter picked someone: the
  -- band's own people, shared ones, and the band's members (#225).
  if p_person_id is not null then
    select * into v_person from public.connections c where c.id = p_person_id;
    if not found or v_person.kind <> 'person' or v_person.merged_into is not null
      or not (v_person.workspace_id = p_workspace_id or not v_person.keep_private
        or private.member_of_my_band(p_person_id, p_workspace_id)) then
      raise exception 'not a person here' using errcode = 'SE202';
    end if;
    if exists (select 1 from public.workspace_members m where m.connection_id = p_person_id) then
      raise exception 'someone else' using errcode = 'SE201';
    end if;
    v_name := coalesce(v_name, left(v_person.name, 80));
  end if;

  -- Caps, until there's real verification: open invites per member, and
  -- invites per member per day.
  if (select count(*) from public.invites i
      where i.invited_by = auth.uid() and i.accepted_at is null and i.revoked_at is null and i.expires_at > now()) >= 20
     or (select count(*) from public.invites i
      where i.invited_by = auth.uid() and i.created_at > now() - interval '1 day') >= 30 then
    raise exception 'too many invites' using errcode = 'SE701';
  end if;

  select display_name into v_inviter from public.workspace_members
  where workspace_id = p_workspace_id and user_id = auth.uid();

  if v_email is not null then
    select * into v_open from public.invites i
    where i.workspace_id = p_workspace_id and i.email = v_email and i.accepted_at is null and i.revoked_at is null
    for update;
    if found and v_open.expires_at > now() then
      update public.invites
      set token_hash = private.token_hash(v_token), connection_id = coalesce(p_person_id, connection_id)
      where id = v_open.id;
      return query select v_open.id, v_token, true, v_open.invited_by_name;
      return;
    elsif found then
      update public.invites set revoked_at = now(), revoked_by = auth.uid() where id = v_open.id;
    end if;
  end if;

  return query
  insert into public.invites (workspace_id, email, name, role, token_hash, invited_by, invited_by_name, connection_id)
  values (p_workspace_id, v_email, v_name, p_role, private.token_hash(v_token), auth.uid(), v_inviter, p_person_id)
  returning id, v_token, false, null::text;
end;
$function$;

CREATE OR REPLACE FUNCTION public.create_my_person (
  p_workspace_id uuid
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_name text;
  v_us uuid;
  v_id uuid;
begin
  select display_name into v_name from public.workspace_members
  where workspace_id = p_workspace_id and user_id = auth.uid() and connection_id is null;
  if not found then
    if exists (select 1 from public.workspace_members where workspace_id = p_workspace_id and user_id = auth.uid()) then
      raise exception 'already linked' using errcode = 'SE203';
    end if;
    raise exception 'not a member' using errcode = 'insufficient_privilege';
  end if;

  insert into public.connections (workspace_id, name, kind, person_roles, created_by)
  values (p_workspace_id, v_name, 'person', '{musician}', auth.uid())
  returning id into v_id;

  select id into v_us from public.connections
  where workspace_id = p_workspace_id and is_us and kind = 'group' and merged_into is null
    and not exists (select 1 from public.connection_band_details d
      where d.workspace_id = p_workspace_id and d.connection_id = connections.id and d.archived_at is not null)
  order by created_at limit 1;
  if v_us is not null then
    insert into public.affiliations (workspace_id, from_connection_id, to_connection_id, kind, is_current)
    values (p_workspace_id, v_id, v_us, 'member', true);
  end if;

  update public.workspace_members set connection_id = v_id
  where workspace_id = p_workspace_id and user_id = auth.uid();
  return v_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.invite_band (
  p_listing_id uuid,
  p_band       text,
  p_email      text,
  p_name       text,
  p_person_id  uuid DEFAULT NULL::uuid,
  p_kind       text DEFAULT 'band'::text
)
  RETURNS TABLE (
    workspace_id uuid,
    invite_id    uuid,
    token        text,
    band         text,
    kind         text
  )
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_band text := btrim(coalesce(p_band, ''));
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
  v_name text := nullif(left(btrim(coalesce(p_name, '')), 80), '');
  v_kind text := coalesce(p_kind, 'band');
  v_token text := private.invite_token();
  v_listing public.connections;
  v_person public.connections;
  v_sender text;
  v_workspace uuid;
  v_invite uuid;
  v_claims text;
begin
  if not public.is_app_admin() then
    raise exception 'only admins can invite bands' using errcode = '42501';
  end if;
  if v_kind not in ('band', 'label', 'promoter') then
    raise exception 'not a band or label' using errcode = 'check_violation';
  end if;
  if v_email is not null and v_email !~ '^[^\s@]+@[^\s@]+\.[^\s@]+$' then
    raise exception 'not an email address' using errcode = 'invalid_parameter_value';
  end if;
  if v_email is not null and exists (select 1 from public.invite_optouts o where o.email = v_email) then
    raise exception 'opted out' using errcode = 'check_violation';
  end if;

  if p_person_id is not null then
    select * into v_person from public.connections c where c.id = p_person_id;
    if not found or v_person.kind <> 'person' or v_person.merged_into is not null then
      raise exception 'not a person' using errcode = 'SE202';
    end if;
    if exists (select 1 from public.workspace_members m where m.connection_id = p_person_id) then
      raise exception 'someone else' using errcode = 'SE201';
    end if;
    v_name := coalesce(v_name, left(v_person.name, 80));
  end if;

  if p_listing_id is not null then
    select * into v_listing from public.connections c where c.id = p_listing_id for update;
    if not found or v_listing.merged_into is not null or v_listing.kind <> 'group'
      or v_listing.group_type is null or v_listing.group_type::text not in ('band', 'label', 'promoter_collective')
      or v_listing.keep_private or v_listing.is_us then
      raise exception 'not a band listing' using errcode = 'check_violation';
    end if;
    if exists (select 1 from public.workspaces w where w.listing_id = p_listing_id) then
      raise exception 'already claimed' using errcode = 'unique_violation';
    end if;
    v_band := v_listing.name;
    v_kind := private.workspace_kind_for(v_listing.group_type);
  else
    if char_length(v_band) not between 1 and 80 then
      raise exception 'band name must be 1 to 80 characters' using errcode = 'check_violation';
    end if;
    -- Listed already: claim that one instead of making a second.
    if exists (
      select 1 from public.connections c
      where c.kind = 'group' and c.group_type = private.group_type_for(v_kind) and c.merged_into is null and not c.keep_private
        and lower(c.name) = lower(v_band)
    ) then
      raise exception 'already listed' using errcode = 'unique_violation';
    end if;
  end if;

  v_sender := coalesce(
    (select m.display_name from public.workspace_members m where m.user_id = auth.uid() order by m.created_at limit 1),
    'Seeens');

  insert into public.workspaces (name, listing_id, kind) values (v_band, p_listing_id, v_kind)
  returning id into v_workspace;
  if p_listing_id is null then
    -- Added by nobody in it yet: the author stamp would put the admin,
    -- who isn't a member, so it's left blank for this one row.
    v_claims := current_setting('request.jwt.claims', true);
    perform set_config('request.jwt.claims', '', true);
    insert into public.connections (workspace_id, name, kind, group_type, is_us, created_by)
    values (v_workspace, v_band, 'group', private.group_type_for(v_kind), true, null)
    returning id into p_listing_id;
    perform set_config('request.jwt.claims', coalesce(v_claims, ''), true);
    update public.workspaces set listing_id = p_listing_id where id = v_workspace;
  end if;

  insert into public.invites (workspace_id, email, name, role, token_hash, invited_by, invited_by_name, connection_id)
  values (v_workspace, v_email, v_name, 'owner', private.token_hash(v_token), auth.uid(), v_sender, p_person_id)
  returning id into v_invite;
  return query select v_workspace, v_invite, v_token, v_band, v_kind;
end;
$function$;

CREATE OR REPLACE FUNCTION public.invite_roster_band (
  p_workspace_id uuid,
  p_listing_id   uuid,
  p_email        text,
  p_name         text
)
  RETURNS TABLE (
    workspace_id uuid,
    invite_id    uuid,
    token        text,
    band         text
  )
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
  v_name text := nullif(left(btrim(coalesce(p_name, '')), 80), '');
  v_token text := private.invite_token();
  v_listing public.connections;
  v_label public.workspaces;
  v_band public.workspaces;
  v_sender text;
  v_invite uuid;
begin
  if private.my_role(p_workspace_id) is distinct from 'owner' then
    raise exception 'only label owners' using errcode = '42501';
  end if;
  select * into v_label from public.workspaces w where w.id = p_workspace_id;
  if v_label.kind <> 'label' then
    raise exception 'only label owners' using errcode = '42501';
  end if;
  if not exists (select 1 from public.label_roster(p_workspace_id) r where r.connection_id = p_listing_id) then
    raise exception 'not on the roster' using errcode = 'check_violation';
  end if;
  if v_email is not null and v_email !~ '^[^\s@]+@[^\s@]+\.[^\s@]+$' then
    raise exception 'not an email address' using errcode = 'invalid_parameter_value';
  end if;
  if v_email is not null and exists (select 1 from public.invite_optouts o where o.email = v_email) then
    raise exception 'opted out' using errcode = 'check_violation';
  end if;
  if (select count(*) from public.invites i join public.workspaces w on w.id = i.workspace_id
      where w.invited_by_workspace = p_workspace_id and i.created_at > now() - interval '1 day') >= 20 then
    raise exception 'too many today' using errcode = 'SE701';
  end if;

  select * into v_listing from public.connections c where c.id = p_listing_id for update;
  if v_listing.keep_private or v_listing.is_us then
    raise exception 'not a band listing' using errcode = 'check_violation';
  end if;

  select * into v_band from public.workspaces w where w.listing_id = p_listing_id;
  if found then
    if v_band.invited_by_workspace is distinct from p_workspace_id
      or exists (select 1 from public.workspace_members m where m.workspace_id = v_band.id) then
      raise exception 'already claimed' using errcode = 'unique_violation';
    end if;
    update public.invites set revoked_at = now(), revoked_by = auth.uid()
    where invites.workspace_id = v_band.id and accepted_at is null and revoked_at is null;
  else
    insert into public.workspaces (name, listing_id, kind, invited_by_workspace)
    values (v_listing.name, p_listing_id, 'band', p_workspace_id)
    returning * into v_band;
  end if;

  v_sender := coalesce(
    (select m.display_name from public.workspace_members m
      where m.workspace_id = p_workspace_id and m.user_id = auth.uid()),
    v_label.name);
  insert into public.invites (workspace_id, email, name, role, token_hash, invited_by, invited_by_name)
  values (v_band.id, v_email, v_name, 'owner', private.token_hash(v_token), auth.uid(), v_sender || ' at ' || v_label.name)
  returning id into v_invite;
  return query select v_band.id, v_invite, v_token, v_listing.name;
end;
$function$;

CREATE OR REPLACE FUNCTION public.leave_workspace (
  p_workspace_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_role public.member_role;
begin
  select role into v_role from public.workspace_members
  where workspace_id = p_workspace_id and user_id = auth.uid()
  for update;
  if not found then
    raise exception 'not a member' using errcode = 'no_data_found';
  end if;

  if v_role = 'owner' and not exists (
    select 1 from public.workspace_members
    where workspace_id = p_workspace_id and role = 'owner' and user_id <> auth.uid()
  ) then
    raise exception 'the last owner can''t leave' using errcode = 'SE103';
  end if;

  delete from public.workspace_members where workspace_id = p_workspace_id and user_id = auth.uid();
end;
$function$;

CREATE OR REPLACE FUNCTION public.link_me_to_person (
  p_workspace_id  uuid,
  p_connection_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if not exists (
    select 1 from public.workspace_members where workspace_id = p_workspace_id and user_id = auth.uid()
  ) then
    raise exception 'not a member' using errcode = 'insufficient_privilege';
  end if;
  if not exists (
    select 1 from public.connections
    where id = p_connection_id and kind = 'person' and merged_into is null
  ) or not (private.can_see_connection(p_connection_id) or private.member_of_my_band(p_connection_id, p_workspace_id)) then
    raise exception 'not a person here' using errcode = 'SE202';
  end if;
  if exists (
    select 1 from public.workspace_members where connection_id = p_connection_id and user_id <> auth.uid()
  ) then
    raise exception 'someone else' using errcode = 'SE201';
  end if;
  perform private.link_me(p_connection_id, p_workspace_id);
end;
$function$;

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
    raise exception 'our band can only be merged into a group' using errcode = 'SE501';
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
    raise exception 'only moderators can edit other bands'' records' using errcode = 'SE404';
  end if;
  -- A moderator's fix is a moderator's, even on their own band's listing.
  if v_moderator then
    v_by_band := null;
  elsif v_band_claim is not null and (p_kind is distinct from 'group' or p_group_type is distinct from 'band') then
    raise exception 'a claimed band stays a band' using errcode = 'SE402';
  elsif v_band_claim is null and p_kind is distinct from 'person' then
    raise exception 'you stay a person' using errcode = 'SE403';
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
    raise exception 'a name is required' using errcode = 'SE401';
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

CREATE OR REPLACE FUNCTION public.remove_member (
  p_workspace_id uuid,
  p_user_id      uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if private.my_role(p_workspace_id) is distinct from 'owner' then
    raise exception 'owners only' using errcode = 'SE101';
  end if;
  if p_user_id = auth.uid() then
    raise exception 'leave instead' using errcode = 'check_violation';
  end if;
  delete from public.workspace_members where workspace_id = p_workspace_id and user_id = p_user_id;
  if not found then
    raise exception 'not a member' using errcode = 'no_data_found';
  end if;
end;
$function$;

CREATE OR REPLACE FUNCTION public.remove_place_alias (
  p_alias text
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if not public.is_moderator() then
    raise exception 'only moderators' using errcode = 'SE404';
  end if;
  delete from public.place_aliases where lower(alias) = lower(btrim(p_alias));
end;
$function$;

CREATE OR REPLACE FUNCTION public.rename_band (
  p_workspace_id uuid,
  p_name         text
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_name text := btrim(coalesce(p_name, ''));
begin
  if private.my_role(p_workspace_id) is distinct from 'owner' then
    raise exception 'owners only' using errcode = 'SE101';
  end if;
  if char_length(v_name) not between 1 and 80 then
    raise exception 'band name must be 1 to 80 characters' using errcode = 'check_violation';
  end if;
  update public.workspaces set name = v_name where id = p_workspace_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.renew_band_invite (
  p_invite_id uuid
)
  RETURNS text
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_token text := private.invite_token();
begin
  if not public.is_app_admin() then
    raise exception 'only admins' using errcode = '42501';
  end if;
  update public.invites
  set token_hash = private.token_hash(v_token), expires_at = greatest(expires_at, now() + interval '30 days')
  where id = p_invite_id and role = 'owner' and accepted_at is null and revoked_at is null;
  if not found then
    raise exception 'invite closed' using errcode = 'SE106';
  end if;
  return v_token;
end;
$function$;

CREATE OR REPLACE FUNCTION public.renew_invite_link (
  p_invite_id uuid
)
  RETURNS text
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  i public.invites;
  v_token text := private.invite_token();
begin
  select * into i from public.invites where id = p_invite_id for update;
  if not found or private.my_role(i.workspace_id) is null then
    raise exception 'invite not found' using errcode = 'no_data_found';
  end if;
  if i.invited_by is distinct from auth.uid() and private.my_role(i.workspace_id) <> 'owner' then
    raise exception 'only the sender or an owner' using errcode = 'SE104';
  end if;
  if i.accepted_at is not null or i.revoked_at is not null then
    raise exception 'invite closed' using errcode = 'SE106';
  end if;
  update public.invites
  set token_hash = private.token_hash(v_token), expires_at = greatest(expires_at, now() + interval '30 days')
  where id = p_invite_id;
  return v_token;
end;
$function$;

CREATE OR REPLACE FUNCTION public.revoke_invite (
  p_invite_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  i public.invites;
begin
  select * into i from public.invites where id = p_invite_id for update;
  if not found or private.my_role(i.workspace_id) is null then
    raise exception 'invite not found' using errcode = 'no_data_found';
  end if;
  if i.invited_by is distinct from auth.uid() and private.my_role(i.workspace_id) <> 'owner' then
    raise exception 'only the sender or an owner' using errcode = 'SE104';
  end if;
  update public.invites set revoked_at = now(), revoked_by = auth.uid()
  where id = p_invite_id and accepted_at is null and revoked_at is null;
end;
$function$;

CREATE OR REPLACE FUNCTION public.roster_add (
  p_workspace_id  uuid,
  p_connection_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if private.my_role(p_workspace_id) is null
    or not exists (select 1 from public.workspaces w where w.id = p_workspace_id and w.kind = 'label') then
    raise exception 'only a label''s members can change its roster' using errcode = 'SE301';
  end if;
  if not exists (
    select 1 from public.connections c
    where c.id = p_connection_id and c.kind = 'group' and c.group_type = 'band' and c.merged_into is null
      and private.can_see_connection(c.id)
  ) then
    raise exception 'only bands go on a roster' using errcode = 'SE302';
  end if;
  insert into public.roster_links (workspace_id, connection_id, added_by)
  values (p_workspace_id, p_connection_id, auth.uid())
  on conflict (workspace_id, connection_id) do update set is_current = true;
end;
$function$;

CREATE OR REPLACE FUNCTION public.roster_add_new (
  p_workspace_id uuid,
  p_name         text
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_id uuid;
begin
  if private.my_role(p_workspace_id) is null
    or not exists (select 1 from public.workspaces w where w.id = p_workspace_id and w.kind = 'label') then
    raise exception 'only a label''s members can change its roster' using errcode = 'SE301';
  end if;
  if p_name is null or char_length(trim(p_name)) not between 1 and 120 then
    raise exception 'a name is required' using errcode = 'SE401';
  end if;
  insert into public.connections (workspace_id, name, kind, group_type, person_roles, created_by)
  values (p_workspace_id, trim(p_name), 'group', 'band', '{}', auth.uid())
  returning id into v_id;
  perform public.roster_add(p_workspace_id, v_id);
  return v_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.roster_remove (
  p_workspace_id  uuid,
  p_connection_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if private.my_role(p_workspace_id) is null
    or not exists (select 1 from public.workspaces w where w.id = p_workspace_id and w.kind = 'label') then
    raise exception 'only a label''s members can change its roster' using errcode = 'SE301';
  end if;
  delete from public.roster_links where workspace_id = p_workspace_id and connection_id = p_connection_id;
  delete from public.affiliations
  where workspace_id = p_workspace_id and from_connection_id = p_connection_id and kind = 'on_label';
end;
$function$;

CREATE OR REPLACE FUNCTION public.set_member_role (
  p_workspace_id uuid,
  p_user_id      uuid,
  p_role         public.member_role
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if private.my_role(p_workspace_id) is distinct from 'owner' then
    raise exception 'owners only' using errcode = 'SE101';
  end if;
  perform 1 from public.workspace_members where workspace_id = p_workspace_id for update;
  if p_role = 'member' and not exists (
    select 1 from public.workspace_members
    where workspace_id = p_workspace_id and role = 'owner' and user_id <> p_user_id
  ) then
    raise exception 'a band needs an owner' using errcode = 'SE102';
  end if;
  update public.workspace_members set role = p_role where workspace_id = p_workspace_id and user_id = p_user_id;
  if not found then
    raise exception 'not a member' using errcode = 'no_data_found';
  end if;
end;
$function$;

CREATE OR REPLACE FUNCTION public.submit_feedback (
  p_workspace_id    uuid,
  p_kind            public.feedback_kind,
  p_body            text,
  p_path            text                 DEFAULT NULL::text,
  p_app_version     text                 DEFAULT NULL::text,
  p_user_agent      text                 DEFAULT NULL::text,
  p_screen          text                 DEFAULT NULL::text,
  p_error_digest    text                 DEFAULT NULL::text,
  p_screenshot_path text                 DEFAULT NULL::text
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_name text;
  v_band text;
  v_id uuid;
begin
  select m.display_name, w.name into v_name, v_band
  from public.workspace_members m
  join public.workspaces w on w.id = m.workspace_id
  where m.workspace_id = p_workspace_id and m.user_id = auth.uid();
  if not found then
    raise exception 'not a member' using errcode = 'insufficient_privilege';
  end if;

  if p_screenshot_path is not null
    and p_screenshot_path !~ ('^' || auth.uid()::text || '/[0-9a-f-]{36}\.(webp|jpg)$') then
    raise exception 'bad screenshot' using errcode = 'check_violation';
  end if;

  -- A burst limit, so a stuck button can't flood the inbox.
  if (select count(*) from public.feedback
      where user_id = auth.uid() and created_at > now() - interval '1 hour') >= 20 then
    raise exception 'too many' using errcode = 'SE701';
  end if;

  insert into public.feedback
    (user_id, workspace_id, sender_name, band_name, kind, body, path, app_version, user_agent, screen,
     error_digest, screenshot_path)
  values
    (auth.uid(), p_workspace_id, v_name, v_band, p_kind, btrim(p_body),
     nullif(split_part(btrim(coalesce(p_path, '')), '?', 1), ''),
     nullif(left(btrim(coalesce(p_app_version, '')), 64), ''),
     nullif(left(btrim(coalesce(p_user_agent, '')), 500), ''),
     nullif(left(btrim(coalesce(p_screen, '')), 40), ''),
     nullif(left(btrim(coalesce(p_error_digest, '')), 100), ''),
     p_screenshot_path)
  returning id into v_id;
  return v_id;
end;
$function$;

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
    raise exception 'that merge was already undone' using errcode = 'SE504';
  end if;
  if m.purged_at is not null or m.merged_at < now() - interval '30 days' then
    raise exception 'that merge is more than 30 days old' using errcode = 'SE503';
  end if;
  if exists (select 1 from public.connections c where c.id = m.keep_id and c.merged_into is not null) then
    raise exception 'undo the later merge first' using errcode = 'SE502';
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
