CREATE OR REPLACE FUNCTION public.prepare_account_deletion()
  RETURNS text[]
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_blocking text[];
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = 'insufficient_privilege';
  end if;

  select coalesce(array_agg(w.name order by w.name), '{}')
  into v_blocking
  from public.workspace_members m
  join public.workspaces w on w.id = m.workspace_id
  where m.user_id = auth.uid()
    and m.role = 'owner'
    and not exists (
      select 1 from public.workspace_members o
      where o.workspace_id = m.workspace_id and o.role = 'owner' and o.user_id <> auth.uid()
    );

  if cardinality(v_blocking) = 0 then
    update public.invites set email = null where accepted_by = auth.uid();
  end if;

  return v_blocking;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."prepare_account_deletion"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."prepare_account_deletion"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."prepare_account_deletion"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."prepare_account_deletion"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."prepare_account_deletion"() FROM PUBLIC, "anon";
