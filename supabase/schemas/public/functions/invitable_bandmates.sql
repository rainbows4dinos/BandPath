CREATE OR REPLACE FUNCTION public.invitable_bandmates (
  p_workspace_id uuid
)
  RETURNS TABLE (
    connection_id uuid,
    name          text,
    email         text,
    in_band       boolean
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select c.id, c.name, nullif(btrim(d.email), ''), b.in_band
  from public.connections c
  left join public.connection_band_details d on d.connection_id = c.id and d.workspace_id = p_workspace_id
  cross join lateral (select private.member_of_my_band(c.id, p_workspace_id) as in_band) b
  where exists (select 1 from public.workspace_members me where me.workspace_id = p_workspace_id and me.user_id = auth.uid())
    and c.kind = 'person' and c.merged_into is null
    and (c.workspace_id = p_workspace_id or not c.keep_private or b.in_band)
    and not exists (select 1 from public.workspace_members m where m.connection_id = c.id)
  order by b.in_band desc, (c.workspace_id = p_workspace_id) desc, lower(c.name)
$function$;

GRANT EXECUTE ON FUNCTION "public"."invitable_bandmates"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."invitable_bandmates"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."invitable_bandmates"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."invitable_bandmates"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."invitable_bandmates"(uuid) FROM PUBLIC, "anon";
