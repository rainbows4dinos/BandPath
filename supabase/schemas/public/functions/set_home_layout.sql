CREATE OR REPLACE FUNCTION public.set_home_layout (
  p_workspace_id uuid,
  p_shown        text[],
  p_hidden       text[]
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if private.my_role(p_workspace_id) is null then
    raise exception 'not a member' using errcode = '42501';
  end if;
  if p_shown is null then
    delete from public.home_layouts where workspace_id = p_workspace_id and user_id = auth.uid();
    return;
  end if;
  insert into public.home_layouts (workspace_id, user_id, shown, hidden)
  values (p_workspace_id, auth.uid(), p_shown, coalesce(p_hidden, '{}'))
  on conflict (workspace_id, user_id)
  do update set shown = excluded.shown, hidden = excluded.hidden, updated_at = now();
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."set_home_layout"(uuid, text[], text[]) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."set_home_layout"(uuid, text[], text[]) TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_home_layout"(uuid, text[], text[]) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_home_layout"(uuid, text[], text[]) TO "postgres";

REVOKE ALL ON FUNCTION "public"."set_home_layout"(uuid, text[], text[]) FROM PUBLIC, "anon";
