CREATE OR REPLACE FUNCTION private.link_me (
  p_connection_id uuid,
  p_workspace_id  uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  update public.workspace_members set connection_id = p_connection_id
  where user_id = auth.uid() and (workspace_id = p_workspace_id or connection_id is null);
  -- Past the guard that sends everyone else to set_keep_private.
  perform set_config('seeens.keep_private_ok', 'on', true);
  update public.connections set keep_private = false
  where id = p_connection_id and keep_private
    and workspace_id not in (select private.my_workspace_ids());
  perform set_config('seeens.keep_private_ok', 'off', true);
end;
$function$;

REVOKE ALL ON FUNCTION "private"."link_me"(uuid, uuid) FROM PUBLIC;
