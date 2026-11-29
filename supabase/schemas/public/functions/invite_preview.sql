CREATE OR REPLACE FUNCTION public.invite_preview (
  p_token text
)
  RETURNS TABLE (
    band       text,
    invited_by text,
    email      text,
    name       text,
    role       public.member_role,
    status     text,
    kind       text
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select w.name, i.invited_by_name, i.email, i.name, i.role,
    case
      when i.accepted_at is not null then 'used'
      when i.revoked_at is not null then 'revoked'
      when i.expires_at <= now() then 'expired'
      else 'open'
    end,
    w.kind
  from public.invites i join public.workspaces w on w.id = i.workspace_id
  where i.token_hash = private.token_hash(p_token)
$function$;

GRANT EXECUTE ON FUNCTION "public"."invite_preview"(text) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."invite_preview"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."invite_preview"(text) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."invite_preview"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."invite_preview"(text) TO "postgres";
