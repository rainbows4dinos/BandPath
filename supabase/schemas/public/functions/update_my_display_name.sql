CREATE OR REPLACE FUNCTION public.update_my_display_name (
  p_name text
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_name text := btrim(coalesce(p_name, ''));
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = 'insufficient_privilege';
  end if;
  if char_length(v_name) not between 1 and 80 then
    raise exception 'display name must be 1 to 80 characters' using errcode = 'check_violation';
  end if;
  update public.workspace_members set display_name = v_name where user_id = auth.uid();
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."update_my_display_name"(text) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."update_my_display_name"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_my_display_name"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_my_display_name"(text) TO "postgres";

REVOKE ALL ON FUNCTION "public"."update_my_display_name"(text) FROM PUBLIC, "anon";
