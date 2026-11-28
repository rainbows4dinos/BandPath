CREATE OR REPLACE FUNCTION public.mark_feedback_notified (
  p_id uuid
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if not public.is_app_admin() then
    raise exception 'app admins only' using errcode = 'insufficient_privilege';
  end if;
  update public.feedback set notified_at = now(), updated_at = now() where id = p_id;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."mark_feedback_notified"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."mark_feedback_notified"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."mark_feedback_notified"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."mark_feedback_notified"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."mark_feedback_notified"(uuid) FROM PUBLIC, "anon";
