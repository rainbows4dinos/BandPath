CREATE OR REPLACE FUNCTION public.set_not_active (
  p_id       uuid,
  p_inactive boolean
)
  RETURNS date
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_old public.connections;
  v_moderator boolean := public.is_moderator();
  v_by_band text := coalesce(private.my_claim_band(p_id), private.my_roster_label(p_id), private.my_person_name(p_id));
  v_ours boolean;
  v_new date;
begin
  select * into v_old from public.connections where id = p_id and merged_into is null for update;
  if not found or not private.can_see_connection(p_id) then
    raise exception 'connection not found' using errcode = 'no_data_found';
  end if;
  v_ours := v_old.workspace_id in (select private.my_workspace_ids());
  if not (v_ours or v_moderator or v_by_band is not null) then
    raise exception 'only its band or a moderator can change this' using errcode = '42501';
  end if;

  v_new := case when p_inactive then coalesce(v_old.inactive_since, current_date) end;
  if v_new is not distinct from v_old.inactive_since then
    return v_new;
  end if;
  update public.connections set inactive_since = v_new where id = p_id;

  -- Someone outside its band: logged like any fix to a shared record.
  if not v_ours then
    insert into public.connection_edits (connection_id, edited_by, changes, by_band)
    values (p_id, auth.uid(),
      jsonb_build_object('not_active', jsonb_build_array(v_old.inactive_since is not null, v_new is not null)),
      case when v_moderator then null else v_by_band end);
  end if;
  return v_new;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."set_not_active"(uuid, boolean) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."set_not_active"(uuid, boolean) TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_not_active"(uuid, boolean) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_not_active"(uuid, boolean) TO "postgres";

REVOKE ALL ON FUNCTION "public"."set_not_active"(uuid, boolean) FROM PUBLIC, "anon";
