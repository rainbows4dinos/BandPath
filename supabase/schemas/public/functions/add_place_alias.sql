CREATE OR REPLACE FUNCTION public.add_place_alias (
  p_alias    text,
  p_place_id integer
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_alias text := btrim(coalesce(p_alias, ''));
begin
  if not public.is_moderator() then
    raise exception 'only moderators' using errcode = '42501';
  end if;
  if char_length(v_alias) not between 2 and 40 or v_alias !~ '^[[:alnum:]][[:alnum:] .''-]*$' then
    raise exception 'not a nickname' using errcode = 'check_violation';
  end if;
  if not exists (select 1 from public.places where id = p_place_id) then
    raise exception 'place not found' using errcode = 'no_data_found';
  end if;
  if exists (select 1 from public.place_aliases where lower(alias) = lower(v_alias)) then
    raise exception 'already a nickname' using errcode = 'unique_violation';
  end if;
  insert into public.place_aliases (alias, place_id) values (v_alias, p_place_id);
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."add_place_alias"(text, integer) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."add_place_alias"(text, integer) TO "service_role";

REVOKE ALL ON FUNCTION "public"."add_place_alias"(text, integer) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."add_place_alias"(text, integer) TO "postgres";

REVOKE ALL ON FUNCTION "public"."add_place_alias"(text, integer) FROM PUBLIC, "anon";
