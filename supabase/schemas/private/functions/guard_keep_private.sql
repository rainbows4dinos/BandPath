CREATE OR REPLACE FUNCTION private.guard_keep_private()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
begin
  if new.keep_private is distinct from old.keep_private
    and auth.uid() is not null
    and coalesce(current_setting('seeens.keep_private_ok', true), 'off') <> 'on' then
    raise exception 'use set_keep_private' using errcode = '42501';
  end if;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "private"."guard_keep_private"() FROM PUBLIC;
