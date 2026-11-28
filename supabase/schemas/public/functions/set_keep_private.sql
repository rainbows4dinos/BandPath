CREATE OR REPLACE FUNCTION public.set_keep_private (
  p_ids  uuid[],
  p_keep boolean
)
  RETURNS jsonb
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_allowed uuid[];
  v_changed int;
begin
  select coalesce(array_agg(c.id), '{}') into v_allowed
  from public.connections c
  where c.id = any (p_ids) and private.can_see_connection(c.id) and private.can_set_keep_private(c.id)
    and not (p_keep and c.is_us);

  perform set_config('seeens.keep_private_ok', 'on', true);
  update public.connections set keep_private = p_keep
  where id = any (v_allowed) and keep_private is distinct from p_keep;
  get diagnostics v_changed = row_count;
  perform set_config('seeens.keep_private_ok', 'off', true);

  return jsonb_build_object('changed', v_changed,
    'refused', cardinality(p_ids) - cardinality(v_allowed));
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."set_keep_private"(uuid[], boolean) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."set_keep_private"(uuid[], boolean) TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_keep_private"(uuid[], boolean) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_keep_private"(uuid[], boolean) TO "postgres";

REVOKE ALL ON FUNCTION "public"."set_keep_private"(uuid[], boolean) FROM PUBLIC, "anon";
