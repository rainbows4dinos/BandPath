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
    raise exception 'invite closed' using errcode = 'check_violation';
  end if;
  if exists (select 1 from public.workspace_members m where m.workspace_id = v_workspace) then
    raise exception 'band has members' using errcode = 'check_violation';
  end if;
  delete from public.workspaces where id = v_workspace returning name into v_band;
  return v_band;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."cancel_band_invite"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."cancel_band_invite"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."cancel_band_invite"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."cancel_band_invite"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."cancel_band_invite"(uuid) FROM PUBLIC, "anon";
