CREATE OR REPLACE FUNCTION private.guard_scene_nesting()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
declare
  v_grandparent uuid;
begin
  if new.parent_id is null then
    return new;
  end if;

  -- Lock the parent so two bandmates can't nest two scenes inside each
  -- other at the same moment.
  select parent_id into v_grandparent
  from public.scenes
  where id = new.parent_id
  for update;

  if v_grandparent is not null then
    raise exception 'a scene can only go inside a top-level scene'
      using errcode = 'check_violation';
  end if;

  if exists (select 1 from public.scenes where parent_id = new.id) then
    raise exception 'a scene with scenes inside it can''t go inside another scene'
      using errcode = 'check_violation';
  end if;

  return new;
end;
$function$;
