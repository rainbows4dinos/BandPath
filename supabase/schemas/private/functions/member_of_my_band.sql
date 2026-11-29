CREATE OR REPLACE FUNCTION private.member_of_my_band (
  p_connection_id uuid,
  p_workspace_id  uuid
)
  RETURNS boolean
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select exists (
    select 1 from public.affiliations a
    join public.workspaces mine on mine.id = p_workspace_id
    where a.from_connection_id = p_connection_id and a.kind = 'member' and a.is_current
      and (a.to_connection_id = mine.listing_id
        or a.to_connection_id in (select u.id from public.connections u where u.workspace_id = p_workspace_id and u.is_us)))
$function$;

REVOKE ALL ON FUNCTION "private"."member_of_my_band"(uuid, uuid) FROM PUBLIC;
