CREATE OR REPLACE FUNCTION public.roster_remove (
  p_workspace_id  uuid,
  p_connection_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if private.my_role(p_workspace_id) is null
    or not exists (select 1 from public.workspaces w where w.id = p_workspace_id and w.kind = 'label') then
    raise exception 'only a label''s members can change its roster' using errcode = '42501';
  end if;
  delete from public.roster_links where workspace_id = p_workspace_id and connection_id = p_connection_id;
  delete from public.affiliations
  where workspace_id = p_workspace_id and from_connection_id = p_connection_id and kind = 'on_label';
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."roster_remove"(uuid, uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."roster_remove"(uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."roster_remove"(uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."roster_remove"(uuid, uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."roster_remove"(uuid, uuid) FROM PUBLIC, "anon";
