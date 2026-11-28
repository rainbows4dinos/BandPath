CREATE OR REPLACE FUNCTION public.submit_feedback (
  p_workspace_id    uuid,
  p_kind            public.feedback_kind,
  p_body            text,
  p_path            text                 DEFAULT NULL::text,
  p_app_version     text                 DEFAULT NULL::text,
  p_user_agent      text                 DEFAULT NULL::text,
  p_screen          text                 DEFAULT NULL::text,
  p_error_digest    text                 DEFAULT NULL::text,
  p_screenshot_path text                 DEFAULT NULL::text
)
  RETURNS uuid
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_name text;
  v_band text;
  v_id uuid;
begin
  select m.display_name, w.name into v_name, v_band
  from public.workspace_members m
  join public.workspaces w on w.id = m.workspace_id
  where m.workspace_id = p_workspace_id and m.user_id = auth.uid();
  if not found then
    raise exception 'not a member' using errcode = 'insufficient_privilege';
  end if;

  if p_screenshot_path is not null
    and p_screenshot_path !~ ('^' || auth.uid()::text || '/[0-9a-f-]{36}\.(webp|jpg)$') then
    raise exception 'bad screenshot' using errcode = 'check_violation';
  end if;

  -- A burst limit, so a stuck button can't flood the inbox.
  if (select count(*) from public.feedback
      where user_id = auth.uid() and created_at > now() - interval '1 hour') >= 20 then
    raise exception 'too many' using errcode = 'check_violation';
  end if;

  insert into public.feedback
    (user_id, workspace_id, sender_name, band_name, kind, body, path, app_version, user_agent, screen,
     error_digest, screenshot_path)
  values
    (auth.uid(), p_workspace_id, v_name, v_band, p_kind, btrim(p_body),
     nullif(split_part(btrim(coalesce(p_path, '')), '?', 1), ''),
     nullif(left(btrim(coalesce(p_app_version, '')), 64), ''),
     nullif(left(btrim(coalesce(p_user_agent, '')), 500), ''),
     nullif(left(btrim(coalesce(p_screen, '')), 40), ''),
     nullif(left(btrim(coalesce(p_error_digest, '')), 100), ''),
     p_screenshot_path)
  returning id into v_id;
  return v_id;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."submit_feedback"(uuid, public.feedback_kind, text, text, text, text, text, text, text) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."submit_feedback"(uuid, public.feedback_kind, text, text, text, text, text, text, text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."submit_feedback"(uuid, public.feedback_kind, text, text, text, text, text, text, text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."submit_feedback"(uuid, public.feedback_kind, text, text, text, text, text, text, text) TO "postgres";

REVOKE ALL ON FUNCTION "public"."submit_feedback"(uuid, public.feedback_kind, text, text, text, text, text, text, text) FROM PUBLIC, "anon";
