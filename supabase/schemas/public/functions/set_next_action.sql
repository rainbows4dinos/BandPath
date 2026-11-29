CREATE OR REPLACE FUNCTION public.set_next_action (
  p_connection_id uuid,
  p_description   text,
  p_due_on        date DEFAULT NULL::date,
  p_assignee_id   uuid DEFAULT NULL::uuid,
  p_workspace_id  uuid DEFAULT NULL::uuid
)
  RETURNS public.next_actions
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
declare
  v_workspace_id uuid;
  v_action public.next_actions;
begin
  select coalesce(p_workspace_id, workspace_id) into v_workspace_id
  from public.connections
  where id = p_connection_id;

  if v_workspace_id is null then
    raise exception 'connection not found' using errcode = 'no_data_found';
  end if;

  update public.next_actions
  set status = 'replaced'
  where connection_id = p_connection_id and workspace_id = v_workspace_id and status = 'open';

  insert into public.next_actions
    (workspace_id, connection_id, description, due_on, assignee_id)
  values
    (v_workspace_id, p_connection_id, p_description, p_due_on, p_assignee_id)
  returning * into v_action;

  return v_action;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."set_next_action"(uuid, text, date, uuid, uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."set_next_action"(uuid, text, date, uuid, uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_next_action"(uuid, text, date, uuid, uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_next_action"(uuid, text, date, uuid, uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."set_next_action"(uuid, text, date, uuid, uuid) FROM PUBLIC, "anon";
