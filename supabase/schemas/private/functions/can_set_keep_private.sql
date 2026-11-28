CREATE OR REPLACE FUNCTION private.can_set_keep_private (
  p_connection_id uuid
)
  RETURNS boolean
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select public.is_moderator() or exists (
    select 1 from public.connections c
    where c.id = p_connection_id and c.merged_into is null
      and not exists (select 1 from public.workspaces w where w.listing_id = c.id and w.id <> c.workspace_id)
      and not exists (select 1 from public.workspace_members l where l.connection_id = c.id and l.workspace_id <> c.workspace_id)
      and case
        -- Groups: an owner of the band that added it.
        when c.kind = 'group' then exists (
          select 1 from public.workspace_members m
          where m.workspace_id = c.workspace_id and m.user_id = auth.uid() and m.role = 'owner')
        -- A person who's linked their account decides for themselves.
        when exists (select 1 from public.workspace_members l where l.connection_id = c.id) then exists (
          select 1 from public.workspace_members l where l.connection_id = c.id and l.user_id = auth.uid())
        -- Anyone else: the band that added them.
        else c.workspace_id in (select private.my_workspace_ids())
      end)
$function$;

GRANT EXECUTE ON FUNCTION "private"."can_set_keep_private"(uuid) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."can_set_keep_private"(uuid) FROM PUBLIC;
