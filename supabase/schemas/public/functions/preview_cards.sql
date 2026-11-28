CREATE OR REPLACE FUNCTION public.preview_cards (
  p_limit integer DEFAULT 24
)
  RETURNS TABLE (
    id         uuid,
    name       text,
    group_type public.group_type,
    catalog_no integer,
    town       text,
    scenes     text[],
    photo_path text
  )
  LANGUAGE sql
  STABLE
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
  select
    c.id,
    c.name,
    c.group_type,
    c.catalog_no,
    case when l.id is null then null
      else concat_ws(', ', l.name, coalesce(l.region_code, l.region, l.country)) end,
    coalesce(
      (select array_agg(s.name order by s.name)
         from public.connection_scenes cs
         join public.scenes s on s.id = cs.scene_id
        where cs.connection_id = c.id and cs.workspace_id = c.workspace_id),
      '{}'
    ),
    c.photo_path
  from public.connections c
  left join public.localities l on l.id = c.locality_id
  where c.kind = 'group'
    and c.group_type in ('band', 'venue')
    and not c.keep_private
    and c.merged_into is null
    and c.photo_path is not null
  order by random()
  limit least(greatest(coalesce(p_limit, 24), 1), 48);
$function$;

GRANT EXECUTE ON FUNCTION "public"."preview_cards"(integer) TO "anon", "authenticated";

GRANT EXECUTE ON FUNCTION "public"."preview_cards"(integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."preview_cards"(integer) FROM PUBLIC;

REVOKE ALL ON FUNCTION "public"."preview_cards"(integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."preview_cards"(integer) TO "postgres";
