CREATE OR REPLACE FUNCTION private.invite_token()
  RETURNS text
  LANGUAGE sql
  SET search_path TO ''
  AS $function$
  select replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '')
$function$;

REVOKE ALL ON FUNCTION "private"."invite_token"() FROM PUBLIC;
