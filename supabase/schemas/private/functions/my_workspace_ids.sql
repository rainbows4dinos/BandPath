CREATE OR REPLACE FUNCTION private.my_workspace_ids()
  RETURNS SETOF uuid
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select workspace_id
  from public.workspace_members
  where user_id = (select auth.uid())
$function$;

GRANT EXECUTE ON FUNCTION "private"."my_workspace_ids"() TO "authenticated";

REVOKE ALL ON FUNCTION "private"."my_workspace_ids"() FROM PUBLIC;
