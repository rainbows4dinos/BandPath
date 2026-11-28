CREATE OR REPLACE FUNCTION public.name_sort_key (
  p_name text
)
  RETURNS text
  LANGUAGE sql
  IMMUTABLE
  SET search_path TO ''
  AS $function$
  select lower(regexp_replace(trim(p_name), '^the\s+', '', 'i'))
$function$;

GRANT EXECUTE ON FUNCTION "public"."name_sort_key"(text) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."name_sort_key"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."name_sort_key"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."name_sort_key"(text) TO "postgres";

REVOKE ALL ON FUNCTION "public"."name_sort_key"(text) FROM PUBLIC, "anon";
