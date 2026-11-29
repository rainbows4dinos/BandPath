CREATE OR REPLACE FUNCTION private.guard_shared_merge()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if exists (select 1 from public.connection_band_details d
      where d.connection_id = old.id and d.workspace_id <> old.workspace_id)
    or exists (select 1 from public.next_actions a
      where a.connection_id = old.id and a.workspace_id <> old.workspace_id)
    or exists (select 1 from public.outreach_entries o
      where o.connection_id = old.id and o.workspace_id <> old.workspace_id) then
    raise exception 'another band keeps its own notes on %', old.name
      using errcode = 'check_violation', hint = 'shared';
  end if;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "private"."guard_shared_merge"() FROM PUBLIC;
