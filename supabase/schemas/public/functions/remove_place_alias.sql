CREATE OR REPLACE FUNCTION public.remove_place_alias (
  p_alias text
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if not public.is_moderator() then
    raise exception 'only moderators' using errcode = 'SE404';
  end if;
  delete from public.place_aliases where lower(alias) = lower(btrim(p_alias));
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."remove_place_alias"(text) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."remove_place_alias"(text) TO "service_role";

REVOKE ALL ON FUNCTION "public"."remove_place_alias"(text) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."remove_place_alias"(text) TO "postgres";

REVOKE ALL ON FUNCTION "public"."remove_place_alias"(text) FROM PUBLIC, "anon";
