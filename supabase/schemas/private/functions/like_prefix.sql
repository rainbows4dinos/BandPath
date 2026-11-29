CREATE OR REPLACE FUNCTION private.like_prefix (
  t text
)
  RETURNS text
  LANGUAGE sql
  IMMUTABLE
  SET search_path TO ''
  AS $function$
  select replace(replace(replace(t, '\', '\\'), '%', '\%'), '_', '\_') || '%'
$function$;

GRANT EXECUTE ON FUNCTION "private"."like_prefix"(text) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."like_prefix"(text) FROM PUBLIC;
