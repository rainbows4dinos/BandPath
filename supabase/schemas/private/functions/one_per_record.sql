CREATE OR REPLACE FUNCTION private.one_per_record (
  p_label text
)
  RETURNS text
  LANGUAGE sql
  IMMUTABLE
  SET search_path TO ''
  AS $function$
  select case when lower(trim(p_label)) in ('instagram', 'bandcamp', 'subvert', 'spotify', 'soundcloud', 'youtube')
    then lower(trim(p_label)) end
$function$;

GRANT EXECUTE ON FUNCTION "private"."one_per_record"(text) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."one_per_record"(text) FROM PUBLIC;
