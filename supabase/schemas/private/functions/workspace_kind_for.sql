CREATE OR REPLACE FUNCTION private.workspace_kind_for (
  p_type public.group_type
)
  RETURNS text
  LANGUAGE sql
  IMMUTABLE
  SET search_path TO ''
  AS $function$
  select case p_type when 'label' then 'label' when 'promoter_collective' then 'promoter' else 'band' end
$function$;
