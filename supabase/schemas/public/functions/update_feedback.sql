CREATE OR REPLACE FUNCTION public.update_feedback (
  p_id         uuid,
  p_status     public.feedback_status,
  p_github_url text                   DEFAULT NULL::text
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
  update public.feedback
  set status = p_status,
      github_url = nullif(btrim(coalesce(p_github_url, '')), ''),
      updated_at = now()
  where id = p_id;
  if not found then
    raise exception 'no such feedback' using errcode = 'no_data_found';
  end if;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."update_feedback"(uuid, public.feedback_status, text) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."update_feedback"(uuid, public.feedback_status, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."update_feedback"(uuid, public.feedback_status, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."update_feedback"(uuid, public.feedback_status, text) TO "postgres";

REVOKE ALL ON FUNCTION "public"."update_feedback"(uuid, public.feedback_status, text) FROM PUBLIC, "anon";
