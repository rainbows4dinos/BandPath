CREATE OR REPLACE FUNCTION private.listing_missing (
  p_connection_id uuid,
  p_workspace_id  uuid,
  p_what          text
)
  RETURNS boolean
  LANGUAGE sql
  STABLE
  SET search_path TO ''
  AS $function$
  with c as (
    select kind, group_type, photo_path, locality_id from public.connections where id = p_connection_id
  ),
  l as (
    select
      coalesce(bool_or(lower(url) ~ '^[a-z][a-z0-9+.-]*://([a-z0-9-]+\.)*instagram\.com(/|$)'
        or lower(trim(label)) = 'instagram'), false) as instagram,
      coalesce(bool_or(lower(url) ~ '^[a-z][a-z0-9+.-]*://([a-z0-9-]+\.)*bandcamp\.com(/|$)'
        or lower(trim(label)) = 'bandcamp'), false) as bandcamp,
      coalesce(bool_or(not private.is_platform_url(url)), false) as website
    from public.connection_links where connection_id = p_connection_id
  ),
  m as (
    select
      not l.instagram as instagram,
      c.group_type in ('band', 'label') and not l.bandcamp as bandcamp,
      c.kind = 'group' and not l.website as website,
      not exists (select 1 from public.connection_band_details d
        where d.workspace_id = p_workspace_id and d.connection_id = p_connection_id
          and nullif(trim(d.email), '') is not null) as email,
      c.group_type = 'band' and not exists (select 1 from public.affiliations a
        where a.to_connection_id = p_connection_id and a.kind = 'member') as members,
      c.photo_path is null as photo,
      c.locality_id is null as town
    from c cross join l
  )
  select case p_what
    when 'instagram' then m.instagram
    when 'bandcamp' then m.bandcamp
    when 'website' then m.website
    when 'email' then m.email
    when 'members' then m.members
    when 'photo' then m.photo
    when 'town' then m.town
    when 'any' then m.instagram or m.bandcamp or m.website or m.email or m.members or m.photo or m.town
    else true end
  from m
$function$;

GRANT EXECUTE ON FUNCTION "private"."listing_missing"(uuid, uuid, text) TO "authenticated";

REVOKE ALL ON FUNCTION "private"."listing_missing"(uuid, uuid, text) FROM PUBLIC;
