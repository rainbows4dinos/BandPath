CREATE OR REPLACE FUNCTION public.listing_roster (
  p_connection_id uuid
)
  RETURNS TABLE (
    connection_id uuid,
    name          text,
    photo_path    text,
    is_current    boolean,
    added_here    boolean
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  with linked as (
    select a.from_connection_id as id, a.is_current, false as here
    from public.affiliations a
    where a.to_connection_id = p_connection_id and a.kind = 'on_label'
    union all
    select rl.connection_id, rl.is_current, rl.workspace_id in (select private.my_workspace_ids())
    from public.workspaces w
    join public.roster_links rl on rl.workspace_id = w.id
    where w.kind = 'label' and coalesce(w.listing_id,
      (select c.id from public.connections c where c.workspace_id = w.id and c.is_us limit 1)) = p_connection_id
  )
  select b.id, b.name, b.photo_path, bool_or(l.is_current), bool_or(l.here)
  from public.connections lc
  cross join linked l
  join public.connections x on x.id = l.id
  join public.connections b on b.id = coalesce(x.merged_into, x.id)
  where lc.id = p_connection_id and lc.kind = 'group' and lc.group_type = 'label'
    and private.can_see_connection(lc.id)
    and b.kind = 'group' and b.group_type = 'band' and b.merged_into is null
    and private.can_see_connection(b.id)
  group by b.id, b.name, b.photo_path
  order by bool_or(l.is_current) desc, public.name_sort_key(b.name)
$function$;

GRANT EXECUTE ON FUNCTION "public"."listing_roster"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."listing_roster"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."listing_roster"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."listing_roster"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."listing_roster"(uuid) FROM PUBLIC, "anon";
