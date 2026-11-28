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
    raise exception 'only the sender or an owner' using errcode = 'insufficient_privilege';
  end if;
  update public.invites set revoked_at = now(), revoked_by = auth.uid()
  where id = p_invite_id and accepted_at is null and revoked_at is null;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."revoke_invite"(uuid) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."revoke_invite"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."revoke_invite"(uuid) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."revoke_invite"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."revoke_invite"(uuid) TO "postgres";
