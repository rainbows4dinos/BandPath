CREATE OR REPLACE FUNCTION private.assign_catalog_no()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  new.catalog_no := nextval('public.catalog_no_seq');
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "private"."assign_catalog_no"() FROM PUBLIC;
