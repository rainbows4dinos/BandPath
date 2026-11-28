CREATE OR REPLACE FUNCTION private.can_view_photo_path (
  object_name text
)
  RETURNS boolean
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select exists (
    select 1
    from public.connections c
    where c.workspace_id::text = (storage.foldername(object_name))[1]
      and c.id::text = (storage.foldername(object_name))[2]
  ) and private.can_see_connection(((storage.foldername(object_name))[2])::uuid)
$function$;

GRANT EXECUTE ON FUNCTION "private"."can_view_photo_path"(text) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."can_view_photo_path"(text) FROM PUBLIC;
