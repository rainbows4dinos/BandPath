CREATE OR REPLACE FUNCTION public.label_roster (
  p_workspace_id uuid
)
  RETURNS TABLE (
    connection_id uuid,
    is_current    boolean,
    joined        boolean,
    invited       boolean,
    by_us         boolean
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  with lbl as (
    select coalesce(w.listing_id,
      (select c.id from public.connections c where c.workspace_id = w.id and c.is_us limit 1)) as id
    from public.workspaces w
    where w.id = p_workspace_id and w.kind = 'label'
      and private.my_role(p_workspace_id) is not null
  ), linked as (
    select a.from_connection_id as id, a.is_current
    from lbl join public.affiliations a on a.to_connection_id = lbl.id and a.kind = 'on_label'
    union all
    select rl.connection_id, rl.is_current
    from lbl cross join public.roster_links rl where rl.workspace_id = p_workspace_id
  ), roster as (
    select b.id, bool_or(l.is_current) as is_current, b.is_us
    from linked l
    join public.connections x on x.id = l.id
    join public.connections b on b.id = coalesce(x.merged_into, x.id)
    where b.kind = 'group' and b.group_type = 'band' and b.merged_into is null
      and (not b.keep_private or b.workspace_id = p_workspace_id)
    group by b.id
  )
  select r.id, r.is_current,
    r.is_us or coalesce(o.members > 0, false),
    coalesce(o.members = 0, false),
    coalesce(o.invited_by_workspace = p_workspace_id, false)
  from roster r
  left join lateral (
    select w.invited_by_workspace,
      (select count(*) from public.workspace_members m where m.workspace_id = w.id) as members
    from public.workspaces w where w.listing_id = r.id
  ) o on true
$function$;

GRANT EXECUTE ON FUNCTION "public"."label_roster"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."label_roster"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."label_roster"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."label_roster"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."label_roster"(uuid) FROM PUBLIC, "anon";
