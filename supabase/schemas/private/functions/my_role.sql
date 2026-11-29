CREATE OR REPLACE FUNCTION private.my_role (
  p_workspace_id uuid
)
  RETURNS public.member_role
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select role from public.workspace_members where workspace_id = p_workspace_id and user_id = auth.uid()
$function$;

REVOKE ALL ON FUNCTION "private"."my_role"(uuid) FROM PUBLIC;
