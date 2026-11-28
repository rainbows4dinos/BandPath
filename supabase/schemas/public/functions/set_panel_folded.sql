CREATE OR REPLACE FUNCTION public.set_panel_folded (
  p_panel  text,
  p_folded boolean
)
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  if p_panel is null or p_panel !~ '^[a-z0-9-]{1,60}$' then
    raise exception 'bad panel id' using errcode = '22023';
  end if;
  insert into public.folded_panels (user_id, panels)
  values (auth.uid(), case when p_folded then array[p_panel] else '{}' end)
  on conflict (user_id) do update set
    panels = case
      when p_folded then array_append(array_remove(public.folded_panels.panels, p_panel), p_panel)
      else array_remove(public.folded_panels.panels, p_panel)
    end,
    updated_at = now();
end;
$function$;

GRANT EXECUTE ON FUNCTION "public"."set_panel_folded"(text, boolean) TO "authenticated";

GRANT EXECUTE ON FUNCTION "public"."set_panel_folded"(text, boolean) TO "service_role";

REVOKE ALL ON FUNCTION "public"."set_panel_folded"(text, boolean) FROM "postgres";

GRANT EXECUTE ON FUNCTION "public"."set_panel_folded"(text, boolean) TO "postgres";

REVOKE ALL ON FUNCTION "public"."set_panel_folded"(text, boolean) FROM PUBLIC, "anon";
