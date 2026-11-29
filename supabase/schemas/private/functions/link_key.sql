CREATE OR REPLACE FUNCTION private.link_key (
  p_url text
)
  RETURNS text
  LANGUAGE sql
  IMMUTABLE
  SET search_path TO ''
  AS $function$
  select rtrim(
    regexp_replace(regexp_replace(lower(trim(p_url)), '^[a-z][a-z0-9+.-]*://(www\.|m\.)?', ''), '[?#].*$', ''),
    '/')
$function$;

GRANT EXECUTE ON FUNCTION "private"."link_key"(text) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."link_key"(text) FROM PUBLIC;
