CREATE OR REPLACE FUNCTION private.keep_catalog_no()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
begin
  new.catalog_no := old.catalog_no;
  return new;
end;
$function$;
