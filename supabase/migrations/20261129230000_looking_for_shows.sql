-- Looking for Shows (#409) replaces Up for Local Bills (#305): a date range
-- instead of yes/no. Written by hand from the schema files
-- (tables/looking_for_shows.sql, functions/set_looking_for_shows.sql, and
-- directory_page's p_looking).

-- Looking for Shows (#409, was Up for Local Bills #305): a band says it's
-- hunting for shows, and between which dates. Shared, so promoters and
-- touring bands can find it; only the band itself sets it
-- (set_looking_for_shows), so it has its own table. It stops counting once
-- the range ends, so it can't go stale.
CREATE TABLE "public"."looking_for_shows" (
  "connection_id" uuid                     NOT NULL,
  "workspace_id"  uuid                     NOT NULL,
  "open_from"     date                     NOT NULL DEFAULT CURRENT_DATE,
  "open_until"    date                     NOT NULL,
  "updated_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "looking_for_shows_range" CHECK (((open_until >= open_from) AND (open_until <= (open_from + 366)))),
  CONSTRAINT "looking_for_shows_pkey" PRIMARY KEY (connection_id),
  CONSTRAINT "looking_for_shows_connection_id_fkey" FOREIGN KEY (connection_id) REFERENCES public.connections(id) ON DELETE CASCADE,
  CONSTRAINT "looking_for_shows_workspace_id_fkey" FOREIGN KEY (workspace_id) REFERENCES public.workspaces(id) ON DELETE CASCADE
);

ALTER TABLE "public"."looking_for_shows"
  ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Signed in can view" ON "public"."looking_for_shows"
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (true);

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."looking_for_shows" TO "service_role";

REVOKE ALL ON TABLE "public"."looking_for_shows" FROM "postgres";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "public"."looking_for_shows" TO "postgres";

REVOKE ALL ON TABLE "public"."looking_for_shows" FROM "anon", "authenticated";

GRANT SELECT ON TABLE "public"."looking_for_shows" TO "authenticated";


-- Bands already up for local bills carry over, looking for the next 60 days.
INSERT INTO public.looking_for_shows (connection_id, workspace_id, open_from, open_until)
SELECT connection_id, workspace_id, current_date, current_date + 60 FROM public.local_bills;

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
  v_from date := coalesce(p_from, current_date);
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
  if p_until is null then
    delete from public.looking_for_shows where connection_id = v_listing;
    return;
  end if;
  if p_until < current_date or p_until < v_from or p_until > v_from + 366 then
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


-- directory_page's last argument is now p_looking: drop the old one first.
DROP FUNCTION IF EXISTS public.directory_page(uuid, boolean, text, public.connection_status[], public.connection_status, public.connection_kind, public.group_type, public.person_role, uuid[], uuid, boolean, jsonb, integer, boolean, text, text, text, text, text, boolean, text, text, uuid, boolean, boolean);

CREATE OR REPLACE FUNCTION public.directory_page (
  p_workspace_id uuid,
  p_archived     boolean,
  p_q            text                       DEFAULT ''::text,
  p_statuses     public.connection_status[] DEFAULT '{}'::public.connection_status[],
  p_list_status  public.connection_status   DEFAULT NULL::public.connection_status,
  p_kind         public.connection_kind     DEFAULT NULL::public.connection_kind,
  p_group_type   public.group_type          DEFAULT NULL::public.group_type,
  p_person_role  public.person_role         DEFAULT NULL::public.person_role,
  p_scene_ids    uuid[]                     DEFAULT NULL::uuid[],
  p_town         uuid                       DEFAULT NULL::uuid,
  p_hide_avoid   boolean                    DEFAULT true,
  p_after        jsonb                      DEFAULT NULL::jsonb,
  p_limit        integer                    DEFAULT 48,
  p_counts       boolean                    DEFAULT true,
  p_type         text                       DEFAULT NULL::text,
  p_instrument   text                       DEFAULT NULL::text,
  p_ages         text                       DEFAULT NULL::text,
  p_capacity     text                       DEFAULT NULL::text,
  p_scope        text                       DEFAULT 'all'::text,
  p_no_status    boolean                    DEFAULT false,
  p_space        text                       DEFAULT NULL::text,
  p_missing      text                       DEFAULT NULL::text,
  p_import       uuid                       DEFAULT NULL::uuid,
  p_roster       boolean                    DEFAULT false,
  p_looking      boolean                    DEFAULT false
)
  RETURNS jsonb
  LANGUAGE sql
  STABLE
  SET search_path TO ''
  AS $function$
  with params as (
    select
      least(greatest(coalesce(p_limit, 48), 1), 200) as lim,
      case when nullif(trim(coalesce(p_q, '')), '') is null then null
        else '%' || replace(replace(replace(trim(p_q), '\', '\\'), '%', '\%'), '_', '\_') || '%'
      end as pattern,
      -- "BND-0042", "0042", or "42"; at most 9 digits so it fits an integer.
      (substring(trim(coalesce(p_q, '')) from '^(?:[A-Za-z]{2,3}-)?([0-9]{1,9})$'))::integer as catalog_no,
      (select c.id from public.connections c
        where c.workspace_id = p_workspace_id and c.is_us limit 1) as us,
      -- A town is a place: every band's locality for it matches (#185).
      (select coalesce(l.place_id::text, l.id::text) from public.localities l where l.id = p_town) as town_key
  ),
  -- Everyone in this half, with its sort key and whether it passes the filters.
  half as (
    select
      c.id,
      -- No status (#192) sorts after the first four, and Avoid comes last
      -- (#273): the Directory shows everyone, and few scroll that far.
      -- Not Active (#335) sorts after the active ones with the same status.
      (case coalesce(b.status, cd.status)
        when 'avoid' then 7
        else coalesce(array_position(enum_range(null::public.connection_status), coalesce(b.status, cd.status)), 6)
      end) * 2 + (case when c.inactive_since is null then 0 else 1 end) as rank,
      public.name_sort_key(c.name) as sort_name,
      -- "Close to us" (#140): someone who's Heard of, or has no status, takes
      -- the closest status of the bands they're in now; any other status set
      -- on the person wins. A record this band never gave a status has none.
      coalesce(b.status, cd.status) as status,
      b.name as via,
      c.kind,
      -- My network (#192): what this band added, or has touched since: a
      -- status, notes, contacts, played together, an archive, a plan, outreach.
      (c.workspace_id = p_workspace_id
        or (cd.connection_id is not null and (cd.status is not null or cd.played_together or cd.notes is not null
          or cd.email is not null or cd.phone is not null or cd.archived_at is not null))
        or exists (select 1 from public.next_actions n where n.workspace_id = p_workspace_id and n.connection_id = c.id)
        or exists (select 1 from public.outreach_entries o where o.workspace_id = p_workspace_id and o.connection_id = c.id)
      ) as in_network,
      c.locality_id,
      -- Which directory tab it belongs to (#122).
      case
        when c.kind = 'person' then 'people'
        when c.group_type = 'band' then 'bands'
        when c.group_type = 'venue' then 'venues'
        else 'more'
      end as tab,
      -- Every filter except status and type.
      (pr.pattern is null or c.name ilike pr.pattern or c.catalog_no = pr.catalog_no)
        and (p_kind is null or c.kind = p_kind)
        and (p_group_type is null or c.group_type = p_group_type)
        and (p_person_role is null or p_person_role = any (c.person_roles))
        and (p_scene_ids is null or exists (
          select 1 from public.connection_scenes cs
          where cs.connection_id = c.id and cs.scene_id = any (p_scene_ids)))
        and (p_town is null or coalesce(loc.place_id::text, loc.id::text) = pr.town_key)
        -- Plays (#140): an instrument in any of their band roles, now or before.
        and (p_instrument is null or exists (
          select 1 from public.affiliations a
          where a.from_connection_id = c.id and a.kind = 'member'
            and p_instrument = any (public.role_instruments(a.role))))
        -- Venue details (#48): ages and capacity.
        and (p_ages is null or c.attributes ->> 'ages' = p_ages)
        and (p_capacity is null or c.attributes ->> 'capacity' = p_capacity)
        -- Space (#262): DIY or licensed, or one venue type.
        and (p_space is null or case
          when p_space in ('diy', 'licensed') then c.attributes ->> 'space' = p_space
          else coalesce(c.attributes -> 'venue_types', '[]'::jsonb) ? p_space end)
        -- Missing (#321): what a listing doesn't have yet. The app only sends
        -- it for moderators and admins.
        and (p_missing is null or private.listing_missing(c.id, p_workspace_id, p_missing))
        -- One import's listings (#321), from its done screen.
        and (p_import is null or c.id = any (private.import_ids(p_import, p_workspace_id)))
        -- A label's own roster (#357): its current bands.
        and (not p_roster or c.id in (
          select r.connection_id from public.label_roster(p_workspace_id) r where r.is_current))
        -- Looking for Shows (#409): bands whose range hasn't ended.
        and (not p_looking or exists (
          select 1 from public.looking_for_shows lf where lf.connection_id = c.id and lf.open_until >= current_date)) as passes
    from public.connections c
    cross join params pr
    left join public.localities loc on loc.id = c.locality_id
    -- This band's private layer (#181); a record it never touched has none.
    left join public.connection_band_details cd on cd.workspace_id = p_workspace_id and cd.connection_id = c.id
    left join lateral (
      select gd.status, g.name
      from public.affiliations a
      join public.connections g on g.id = a.to_connection_id
      join public.connection_band_details gd on gd.workspace_id = p_workspace_id and gd.connection_id = g.id
      where c.kind = 'person' and (cd.status is null or cd.status = 'neutral')
        and a.workspace_id = p_workspace_id
        and a.from_connection_id = c.id and a.kind = 'member' and a.is_current
        and gd.archived_at is null and not g.is_us
        -- Only closer than Heard of; a band in Avoid never pulls a person there.
        and gd.status in ('homies', 'lets_play', 'prospect')
      order by array_position(enum_range(null::public.connection_status), gd.status), public.name_sort_key(g.name)
      limit 1
    ) b on true
    -- This band's records, and the ones other bands share (#185). Not our own
    -- page, and nothing for a band you're not in.
    where p_workspace_id in (select private.my_workspace_ids())
      and (c.workspace_id = p_workspace_id or not c.keep_private)
      and not (c.is_us and c.workspace_id = p_workspace_id)
      and (cd.archived_at is not null) = p_archived
  ),
  -- Status: the asked-for statuses, or everyone but Avoid. Every tab.
  rated as (
    select h.*,
      case
        -- Only the ones with no status (#192).
        when p_no_status then h.status is null
        when cardinality(p_statuses) > 0 then coalesce(h.status = any (p_statuses), false)
        -- Everyone but Avoid; no status shows too.
        else h.status is null or not (p_hide_avoid and h.status = 'avoid')
      end as status_ok
    from half h
  ),
  -- My network or all scenes (#192).
  shown as (
    select r.* from rated r
    where r.passes and r.status_ok and (p_scope = 'all' or r.in_network)
  ),
  -- This tab ('bands', 'people', 'venues', 'more'; null or 'all' is everyone).
  matched as (
    select s.* from shown s
    where p_type is null or p_type = 'all' or s.tab = p_type
  ),
  -- One row past the page, to know whether there's a next one.
  page as (
    select m.id, m.rank, m.sort_name, m.status, m.via, row_number() over (order by m.rank, m.sort_name, m.id) as n
    from matched m
    where p_after is null or (m.rank, m.sort_name, m.id) >
      ((p_after ->> 'rank')::integer, p_after ->> 'name', (p_after ->> 'id')::uuid)
    order by m.rank, m.sort_name, m.id
    limit (select lim + 1 from params)
  )
  select jsonb_build_object(
    'rows', coalesce((
      select jsonb_agg(jsonb_build_object(
          'id', p.id,
          'status', p.status,
          'via', p.via,
          'label_mate', pr.us is not null and not p_archived and exists (
            select 1
            from public.affiliations mine
            join public.affiliations ours on ours.to_connection_id = mine.to_connection_id
            where mine.from_connection_id = p.id and mine.kind = 'on_label'
              and ours.from_connection_id = pr.us and ours.kind = 'on_label'),
          'shares_member', pr.us is not null and exists (
            select 1
            from public.affiliations theirs
            join public.affiliations ours on ours.from_connection_id = theirs.from_connection_id
            where theirs.to_connection_id = p.id and theirs.kind = 'member'
              and ours.to_connection_id = pr.us and ours.kind = 'member')
        ) order by p.n)
      from page p, params pr
      where p.n <= pr.lim), '[]'::jsonb),
    'next', (
      select jsonb_build_object('rank', p.rank, 'name', p.sort_name, 'id', p.id)
      from page p, params pr
      where p.n = pr.lim
        and exists (select 1 from page q where q.n = pr.lim + 1)),
    'counts', case when p_counts then (
      select jsonb_build_object(
        'view', (select count(*) from half),
        'total', (select count(*) from half h
          where (p_list_status is null or h.status = p_list_status)
            and (p_scope = 'all' or h.in_network)
            and (p_type is null or p_type = 'all' or h.tab = p_type)),
        'matched', (select count(*) from matched),
        'groups', (
          select jsonb_build_object(
            'homies', count(*) filter (where m.status = 'homies'),
            'lets_play', count(*) filter (where m.status = 'lets_play'),
            'prospect', count(*) filter (where m.status = 'prospect'),
            'neutral', count(*) filter (where m.status = 'neutral'),
            'avoid', count(*) filter (where m.status = 'avoid'),
            'none', count(*) filter (where m.status is null))
          from matched m),
        -- My network and all scenes, under every other filter.
        'scopes', (
          select jsonb_build_object(
            'network', count(*) filter (where r.in_network),
            'all', count(*))
          from rated r
          where r.passes and r.status_ok and (p_type is null or p_type = 'all' or r.tab = p_type)),
        'hidden_avoid', case when cardinality(p_statuses) = 0 and not p_no_status and p_hide_avoid then (
            select count(*) from half h where h.passes and h.status = 'avoid'
              and (p_scope = 'all' or h.in_network)
              and (p_type is null or p_type = 'all' or h.tab = p_type))
          else 0 end,
        -- How many in this tab are archived, for the "3 archived" link (no
        -- other filter applies; it opens the archived view fresh). 0 there.
        'archived', case when p_archived then 0 else (
            select count(*) from public.connections a
            join public.connection_band_details ad on ad.workspace_id = p_workspace_id and ad.connection_id = a.id
            where (a.workspace_id = p_workspace_id or not a.keep_private)
              and not (a.is_us and a.workspace_id = p_workspace_id) and ad.archived_at is not null
              and (p_type is null or p_type = 'all' or case
                when a.kind = 'person' then 'people'
                when a.group_type = 'band' then 'bands'
                when a.group_type = 'venue' then 'venues'
                else 'more' end = p_type)) end,
        -- Tab counts follow every other filter.
        'types', (
          select jsonb_build_object(
            'bands', count(*) filter (where s.tab = 'bands'),
            'people', count(*) filter (where s.tab = 'people'),
            'venues', count(*) filter (where s.tab = 'venues'),
            'more', count(*) filter (where s.tab = 'more'),
            'all', count(*))
          from shown s),
        -- Instruments people in this half play, for the Plays filter.
        'instruments', coalesce((
          select jsonb_agg(distinct i order by i)
          from half h
          join public.affiliations a on a.from_connection_id = h.id and a.kind = 'member' and a.workspace_id = p_workspace_id
          cross join unnest(public.role_instruments(a.role)) i
          where h.kind = 'person'), '[]'::jsonb),
        -- One per place, as this band's locality when it has one.
        'towns', coalesce((
          select jsonb_agg(jsonb_build_object(
              'id', t.id, 'name', t.name, 'region', t.region, 'region_code', t.region_code,
              'country', t.country, 'country_code', t.country_code))
          from (
            select distinct on (coalesce(l.place_id::text, l.id::text)) l.*
            from public.localities l
            where l.id in (select h.locality_id from half h where h.locality_id is not null)
            order by coalesce(l.place_id::text, l.id::text), (l.workspace_id = p_workspace_id) desc, l.id
          ) t), '[]'::jsonb)
      )) end
  );
$function$;

GRANT EXECUTE
  ON FUNCTION
    "public"."directory_page"(uuid, boolean, text, public.connection_status[], public.connection_status, public.connection_kind, public.group_type, public.person_role, uuid[],
    uuid, boolean, jsonb, integer, boolean, text, text, text, text, text, boolean, text, text, uuid, boolean, boolean)
  TO "authenticated";

GRANT EXECUTE
  ON FUNCTION
    "public"."directory_page"(uuid, boolean, text, public.connection_status[], public.connection_status, public.connection_kind, public.group_type, public.person_role, uuid[],
    uuid, boolean, jsonb, integer, boolean, text, text, text, text, text, boolean, text, text, uuid, boolean, boolean)
  TO "service_role";

REVOKE ALL
  ON FUNCTION
    "public"."directory_page"(uuid, boolean, text, public.connection_status[], public.connection_status, public.connection_kind, public.group_type, public.person_role, uuid[],
    uuid, boolean, jsonb, integer, boolean, text, text, text, text, text, boolean, text, text, uuid, boolean, boolean)
  FROM "postgres";

GRANT EXECUTE
  ON FUNCTION
    "public"."directory_page"(uuid, boolean, text, public.connection_status[], public.connection_status, public.connection_kind, public.group_type, public.person_role, uuid[],
    uuid, boolean, jsonb, integer, boolean, text, text, text, text, text, boolean, text, text, uuid, boolean, boolean)
  TO "postgres";

REVOKE ALL
  ON FUNCTION
    "public"."directory_page"(uuid, boolean, text, public.connection_status[], public.connection_status, public.connection_kind, public.group_type, public.person_role, uuid[],
    uuid, boolean, jsonb, integer, boolean, text, text, text, text, text, boolean, text, text, uuid, boolean, boolean)
  FROM PUBLIC, "anon";


DROP FUNCTION IF EXISTS public.set_local_bills(uuid, boolean);
DROP TABLE IF EXISTS public.local_bills;
