CREATE OR REPLACE FUNCTION private.purge_merged (
  p_workspace_id uuid DEFAULT NULL::uuid
)
  RETURNS integer
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_count integer;
begin
  update public.connection_merges m
  set purged_at = now(), log = '[]'
  where m.purged_at is null and m.undone_at is null
    and m.merged_at < now() - interval '30 days'
    and (p_workspace_id is null or m.workspace_id = p_workspace_id);

  delete from public.connections c
  where c.merged_into is not null
    and c.merged_at < now() - interval '30 days'
    and (p_workspace_id is null or c.workspace_id = p_workspace_id);
  get diagnostics v_count = row_count;
  return v_count;
end;
$function$;

REVOKE ALL ON FUNCTION "private"."purge_merged"(uuid) FROM PUBLIC;
