CREATE OR REPLACE FUNCTION private.group_type_for (
  p_kind text
)
  RETURNS public.group_type
  LANGUAGE sql
  IMMUTABLE
  SET search_path TO ''
  AS $function$
  select (case p_kind when 'label' then 'label' when 'promoter' then 'promoter_collective' else 'band' end)::public.group_type
$function$;
