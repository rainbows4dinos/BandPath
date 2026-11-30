-- Up for Local Bills (#305): a band turns it on or off for its own listing.
-- Any member can. Returns the date it's been on since, or null when off.
CREATE OR REPLACE FUNCTION public.set_local_bills (
  p_workspace_id uuid,
  p_up           boolean
)
  RETURNS date
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_listing uuid;
  v_since date;
begin
  if p_workspace_id is null or p_workspace_id not in (select private.my_workspace_ids()) then
    raise exception 'not a member' using errcode = '42501';
  end if;
  -- The band's own page: the one it marked as us, or the listing it claimed.
  select c.id into v_listing
  from public.workspaces w
  join public.connections c on c.id = coalesce(
    (select u.id from public.connections u where u.workspace_id = w.id and u.is_us limit 1), w.listing_id)
  where w.id = p_workspace_id and w.kind = 'band' and c.kind = 'group' and c.group_type = 'band';
  if v_listing is null then
    raise exception 'no band listing' using errcode = 'check_violation';
  end if;
  if not coalesce(p_up, false) then
    delete from public.local_bills where connection_id = v_listing;
    return null;
  end if;
  insert into public.local_bills (connection_id, workspace_id)
  values (v_listing, p_workspace_id)
  on conflict (connection_id) do nothing;
  select l.since into v_since from public.local_bills l where l.connection_id = v_listing;
  return v_since;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."set_local_bills"(uuid, boolean) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."set_local_bills"(uuid, boolean) TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_local_bills"(uuid, boolean) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_local_bills"(uuid, boolean) TO "postgres";

REVOKE ALL ON FUNCTION "public"."set_local_bills"(uuid, boolean) FROM PUBLIC, "anon";
