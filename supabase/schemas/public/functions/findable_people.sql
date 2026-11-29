CREATE OR REPLACE FUNCTION public.findable_people (
  p_workspace_id uuid
)
  RETURNS TABLE (
    connection_id uuid,
    name          text,
    added_by      text,
    in_band       boolean
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select c.id, c.name, w.name, b.in_band
  from public.connections c
  join public.workspaces w on w.id = c.workspace_id
  cross join lateral (select private.member_of_my_band(c.id, p_workspace_id) as in_band) b
  where exists (select 1 from public.workspace_members me where me.workspace_id = p_workspace_id and me.user_id = auth.uid())
    and c.kind = 'person' and c.merged_into is null
    -- Shared, kept private by any band you're in (your own bands' people are
    -- yours to see), or a member of your band, wherever they're kept.
    and (c.workspace_id in (select private.my_workspace_ids()) or not c.keep_private or b.in_band)
    and not exists (select 1 from public.workspace_members o where o.connection_id = c.id and o.user_id <> auth.uid())
  order by lower(c.name)
$function$;

GRANT EXECUTE ON FUNCTION "public"."findable_people"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."findable_people"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."findable_people"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."findable_people"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."findable_people"(uuid) FROM PUBLIC, "anon";
