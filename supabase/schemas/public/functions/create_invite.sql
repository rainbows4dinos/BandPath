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
      raise exception 'not a person here' using errcode = 'check_violation';
    end if;
    if exists (select 1 from public.workspace_members m where m.connection_id = p_person_id) then
      raise exception 'someone else' using errcode = 'unique_violation';
    end if;
    v_name := coalesce(v_name, left(v_person.name, 80));
  end if;

  -- Caps, until there's real verification: open invites per member, and
  -- invites per member per day.
  if (select count(*) from public.invites i
      where i.invited_by = auth.uid() and i.accepted_at is null and i.revoked_at is null and i.expires_at > now()) >= 20
     or (select count(*) from public.invites i
      where i.invited_by = auth.uid() and i.created_at > now() - interval '1 day') >= 30 then
    raise exception 'too many invites' using errcode = 'program_limit_exceeded';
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

GRANT EXECUTE ON FUNCTION "public"."create_invite"(uuid, text, text, public.member_role, uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."create_invite"(uuid, text, text, public.member_role, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."create_invite"(uuid, text, text, public.member_role, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."create_invite"(uuid, text, text, public.member_role, uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."create_invite"(uuid, text, text, public.member_role, uuid) FROM PUBLIC, "anon";
