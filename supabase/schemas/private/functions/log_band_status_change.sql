CREATE OR REPLACE FUNCTION private.log_band_status_change()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if tg_op = 'INSERT' then
    if new.status is not null then
      insert into public.connection_status_changes (workspace_id, connection_id, from_status, to_status, changed_by)
      values (new.workspace_id, new.connection_id, null, new.status, auth.uid());
    end if;
  elsif new.status is distinct from old.status then
    -- Set while the record was being created: that's its starting status.
    update public.connection_status_changes s set to_status = new.status
    where s.id = (
      select x.id from public.connection_status_changes x
      where x.workspace_id = new.workspace_id and x.connection_id = new.connection_id
      order by x.id desc limit 1)
      and s.from_status is null and s.changed_at = now() and new.status is not null;
    if not found then
      insert into public.connection_status_changes (workspace_id, connection_id, from_status, to_status, changed_by)
      values (new.workspace_id, new.connection_id, old.status, new.status, auth.uid());
    end if;
  end if;
  return null;
end;
$function$;

REVOKE ALL ON FUNCTION "private"."log_band_status_change"() FROM PUBLIC;
