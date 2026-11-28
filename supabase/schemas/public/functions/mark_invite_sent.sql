CREATE OR REPLACE FUNCTION public.mark_invite_sent (
  p_invite_id uuid
)
  RETURNS void
  LANGUAGE sql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  update public.invites set sent_at = now()
  where id = p_invite_id
    and (private.my_role(workspace_id) is not null or public.is_app_admin() or invited_by = auth.uid())
$function$;

GRANT EXECUTE ON FUNCTION "public"."mark_invite_sent"(uuid) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."mark_invite_sent"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."mark_invite_sent"(uuid) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."mark_invite_sent"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."mark_invite_sent"(uuid) TO "postgres";
