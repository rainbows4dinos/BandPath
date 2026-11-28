CREATE OR REPLACE FUNCTION private.has_word (
  p_name text,
  p_word text
)
  RETURNS boolean
  LANGUAGE sql
  IMMUTABLE
  SET search_path TO ''
  AS $function$
  select case
    when p_word is null or char_length(p_word) < 2 then false
    when p_word = upper(p_word) and p_word <> lower(p_word)
      then p_name ~ ('(^|[^[:alnum:]])' || regexp_replace(p_word, '([^[:alnum:] ])', '\\\1', 'g') || '($|[^[:alnum:]])')
    else p_name ~* ('(^|[^[:alnum:]])' || regexp_replace(p_word, '([^[:alnum:] ])', '\\\1', 'g') || '($|[^[:alnum:]])')
  end
$function$;
