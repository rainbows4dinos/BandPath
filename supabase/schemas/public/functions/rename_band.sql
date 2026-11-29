CREATE OR REPLACE FUNCTION public.rename_band (
  p_workspace_id uuid,
  p_name         text
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_name text := btrim(coalesce(p_name, ''));
begin
  if private.my_role(p_workspace_id) is distinct from 'owner' then
    raise exception 'owners only' using errcode = 'insufficient_privilege';
  end if;
  if char_length(v_name) not between 1 and 80 then
    raise exception 'band name must be 1 to 80 characters' using errcode = 'check_violation';
  end if;
  update public.workspaces set name = v_name where id = p_workspace_id;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."rename_band"(uuid, text) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."rename_band"(uuid, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."rename_band"(uuid, text) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."rename_band"(uuid, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."rename_band"(uuid, text) TO "postgres";
