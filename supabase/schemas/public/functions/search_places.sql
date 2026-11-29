CREATE OR REPLACE FUNCTION public.search_places (
  q                text,
  max_results      integer DEFAULT 8,
  prefer_countries text[]  DEFAULT NULL::text[],
  workspace_id     uuid    DEFAULT NULL::uuid
)
  RETURNS SETOF public.places
  LANGUAGE plpgsql
  STABLE
  SET search_path TO ''
  AS $function$
declare
  v_town text := lower(trim(split_part(q, ',', 1)));
  v_qual text := nullif(lower(trim(split_part(q, ',', 2))), '');
  v_prefer text[] := prefer_countries;
  v_nick integer[];
begin
  if length(v_town) < 2 then
    return;
  end if;

  if v_prefer is null then
    -- RLS limits this to workspaces the caller belongs to; workspace_id
    -- narrows it to the band they're working in.
    select coalesce(array_agg(distinct l.country_code), '{}') into v_prefer
    from public.localities l
    where l.country_code is not null
      and (search_places.workspace_id is null or l.workspace_id = search_places.workspace_id);
  end if;

  -- A nickname ("PDX", "Sactown") goes first: the town it means (#234).
  if v_qual is null then
    select coalesce(array_agg(a.place_id), '{}') into v_nick
    from public.place_aliases a where lower(a.alias) = v_town;
    return query select p.* from public.places p where p.id = any (v_nick);
  else
    v_nick := '{}';
  end if;

  -- The town prefix goes in as a literal so the planner can use the indexes.
  return query execute format($sql$
    select p.*
    from public.places p
    where (lower(p.ascii_name) like %1$L or lower(p.name) like %1$L)
      and p.id <> all ($6)
      and (
        $1 is null
        or lower(p.region_code) = $1
        or lower(p.region_name) like $2
        or lower(p.country_code) = $1
        or lower(p.country_name) like $2
      )
    order by (lower(p.ascii_name) = $3 or lower(p.name) = $3) desc,
             p.population::bigint * (case when p.country_code = any ($4) then 20 else 1 end) desc
    limit greatest(least(greatest($5, 1), 20) - cardinality($6), 0)
  $sql$, private.like_prefix(v_town))
  using v_qual, private.like_prefix(v_qual), v_town, v_prefer, max_results, v_nick;
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."search_places"(text, integer, text[], uuid) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."search_places"(text, integer, text[], uuid) TO "service_role";

REVOKE ALL ON FUNCTION "public"."search_places"(text, integer, text[], uuid) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."search_places"(text, integer, text[], uuid) TO "postgres";

REVOKE ALL ON FUNCTION "public"."search_places"(text, integer, text[], uuid) FROM PUBLIC, "anon";
