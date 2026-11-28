CREATE OR REPLACE FUNCTION public.purge_merged_connections()
  RETURNS integer
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_ws uuid;
  v_count integer := 0;
begin
  for v_ws in select private.my_workspace_ids() loop
    v_count := v_count + private.purge_merged(v_ws);
  end loop;
  return v_count;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."purge_merged_connections"() TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."purge_merged_connections"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."purge_merged_connections"() FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."purge_merged_connections"() TO "postgres";

REVOKE ALL ON FUNCTION "public"."purge_merged_connections"() FROM PUBLIC, "anon";
