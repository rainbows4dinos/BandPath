CREATE OR REPLACE FUNCTION private.guard_connection_band()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
begin
  if new.workspace_id is distinct from old.workspace_id then
    raise exception 'a record stays with the band that added it' using errcode = '42501';
  end if;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "private"."guard_connection_band"() FROM PUBLIC;
