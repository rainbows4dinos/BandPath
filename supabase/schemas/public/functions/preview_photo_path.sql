CREATE OR REPLACE FUNCTION public.preview_photo_path (
  p_id uuid
)
  RETURNS text
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select c.photo_path
  from public.connections c
  where c.id = p_id
    and c.kind = 'group'
    and c.group_type in ('band', 'venue')
    and not c.keep_private
    and c.merged_into is null
    and c.photo_path is not null;
$function$;

GRANT EXECUTE ON FUNCTION "public"."preview_photo_path"(uuid) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."preview_photo_path"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."preview_photo_path"(uuid) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."preview_photo_path"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."preview_photo_path"(uuid) TO "postgres";
