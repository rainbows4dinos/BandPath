CREATE OR REPLACE FUNCTION private.connection_weight (
  p_id uuid
)
  RETURNS integer
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select
    (c.locality_id is not null)::int + (d.email is not null)::int + (d.phone is not null)::int
    + (coalesce(d.notes, '') <> '')::int + (c.photo_path is not null)::int
    + cardinality(c.can_help_with) + (select count(*) from jsonb_object_keys(c.attributes))::int
    + (select count(*) from public.connection_links l where l.connection_id = c.id)::int
    + (select count(*) from public.connection_scenes s where s.connection_id = c.id)::int
    + (select count(*) from public.affiliations a where a.from_connection_id = c.id or a.to_connection_id = c.id)::int
    + (select count(*) from public.outreach_entries o where o.connection_id = c.id)::int
    + (select count(*) from public.next_actions n where n.connection_id = c.id)::int
  from public.connections c
  left join public.connection_band_details d on d.workspace_id = c.workspace_id and d.connection_id = c.id
  where c.id = p_id
$function$;

REVOKE ALL ON FUNCTION "private"."connection_weight"(uuid) FROM PUBLIC;
