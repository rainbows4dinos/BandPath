-- Looking for Shows (#409): a band sets the dates it's looking for shows on
-- its own page, or clears them (no until). Any member can.
CREATE OR REPLACE FUNCTION public.set_looking_for_shows (
  p_workspace_id uuid,
  p_from         date,
  p_until        date
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_listing uuid;
  v_today date;
  v_from date;
begin
  if p_workspace_id is null or p_workspace_id not in (select private.my_workspace_ids()) then
    raise exception 'not a member' using errcode = '42501';
  end if;
  -- The band's own page: the one it marked as us, or the listing it claimed.
  select c.id, (now() at time zone w.time_zone)::date into v_listing, v_today
  from public.workspaces w
  join public.connections c on c.id = coalesce(
    (select u.id from public.connections u where u.workspace_id = w.id and u.is_us limit 1), w.listing_id)
  where w.id = p_workspace_id and w.kind = 'band' and c.kind = 'group' and c.group_type = 'band';
  if v_listing is null then
    raise exception 'no band listing' using errcode = 'check_violation';
  end if;
  -- Today where the band is, not in UTC: a Portland evening is still today.
  v_from := coalesce(p_from, v_today);
  if p_until is null then
    delete from public.looking_for_shows where connection_id = v_listing;
    return;
  end if;
  if p_until < v_today or p_until < v_from or p_until > v_from + 366 then
    raise exception 'bad dates' using errcode = 'invalid_parameter_value';
  end if;
  insert into public.looking_for_shows (connection_id, workspace_id, open_from, open_until)
  values (v_listing, p_workspace_id, v_from, p_until)
  on conflict (connection_id) do update
    set open_from = excluded.open_from, open_until = excluded.open_until, updated_at = now();
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."set_looking_for_shows"(uuid, date, date) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."set_looking_for_shows"(uuid, date, date) TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_looking_for_shows"(uuid, date, date) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_looking_for_shows"(uuid, date, date) TO "postgres";

REVOKE ALL ON FUNCTION "public"."set_looking_for_shows"(uuid, date, date) FROM PUBLIC, "anon";
