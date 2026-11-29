CREATE OR REPLACE FUNCTION private.add_band_details()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  insert into public.connection_band_details (workspace_id, connection_id, status)
  values (new.workspace_id, new.id, null)
  on conflict do nothing;
  return null;
end;
$function$;

REVOKE ALL ON FUNCTION "private"."add_band_details"() FROM PUBLIC;
