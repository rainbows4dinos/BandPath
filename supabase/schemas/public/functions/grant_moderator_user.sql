CREATE OR REPLACE FUNCTION public.grant_moderator_user (
  p_user_id uuid
)
  RETURNS TABLE (
    email        text,
    display_name text,
    added        boolean
  )
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_added int;
begin
  if not public.is_app_admin() then
    raise exception 'only admins can make moderators' using errcode = '42501';
  end if;
  if not exists (select 1 from auth.users u where u.id = p_user_id) then
    raise exception 'no such account' using errcode = 'no_data_found';
  end if;
  insert into public.app_moderators (user_id, granted_by) values (p_user_id, auth.uid())
  on conflict (user_id) do nothing;
  get diagnostics v_added = row_count;
  return query
    select u.email::text,
      (select m.display_name from public.workspace_members m where m.user_id = u.id order by m.created_at limit 1),
      v_added > 0
    from auth.users u where u.id = p_user_id;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."grant_moderator_user"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."grant_moderator_user"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."grant_moderator_user"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."grant_moderator_user"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."grant_moderator_user"(uuid) FROM PUBLIC, "anon";
