CREATE OR REPLACE FUNCTION private.token_hash (
  p_token text
)
  RETURNS text
  LANGUAGE sql
  IMMUTABLE
  SET search_path TO ''
  AS $function$
  select encode(sha256(convert_to(coalesce(p_token, ''), 'UTF8')), 'hex')
$function$;

REVOKE ALL ON FUNCTION "private"."token_hash"(text) FROM PUBLIC;
