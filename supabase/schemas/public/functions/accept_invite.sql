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
    raise exception 'invite closed' using errcode = 'check_violation';
  end if;
  select lower(u.email) into v_email from auth.users u where u.id = auth.uid();
  if i.email is not null and i.email is distinct from v_email then
    raise exception 'wrong email' using errcode = 'insufficient_privilege';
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

GRANT EXECUTE ON FUNCTION "public"."accept_invite"(text, text) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."accept_invite"(text, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."accept_invite"(text, text) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."accept_invite"(text, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."accept_invite"(text, text) TO "postgres";
