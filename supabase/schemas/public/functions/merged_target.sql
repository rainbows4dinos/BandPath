CREATE OR REPLACE FUNCTION public.merged_target (
  p_id uuid
)
  RETURNS uuid
  LANGUAGE plpgsql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_id uuid := p_id;
  v_next uuid;
begin
  for i in 1..20 loop
    select c.merged_into into v_next from public.connections c
    where c.id = v_id and c.workspace_id in (select private.my_workspace_ids());
    if not found then
      -- Purged: the merge record still says where it went.
      select m.keep_id into v_next from public.connection_merges m
      where v_id = any(m.merged_ids) and m.undone_at is null
        and m.workspace_id in (select private.my_workspace_ids())
      order by m.merged_at desc limit 1;
      if not found then
        return null;
      end if;
    end if;
    if v_next is null then
      return case when v_id = p_id then null else v_id end;
    end if;
    v_id := v_next;
  end loop;
  return null;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."merged_target"(uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."merged_target"(uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."merged_target"(uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."merged_target"(uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."merged_target"(uuid) FROM PUBLIC, "anon";
