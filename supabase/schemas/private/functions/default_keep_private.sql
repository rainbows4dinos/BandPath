CREATE OR REPLACE FUNCTION private.default_keep_private()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
begin
  if new.kind = 'person' then
    new.keep_private := true;
  end if;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "private"."default_keep_private"() FROM PUBLIC;
