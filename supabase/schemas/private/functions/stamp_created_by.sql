CREATE OR REPLACE FUNCTION private.stamp_created_by()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
begin
  if tg_op = 'INSERT' then
    if auth.uid() is not null then
      new.created_by := auth.uid();
    end if;
  elsif new.created_by is distinct from old.created_by and new.created_by is not null then
    raise exception 'created_by can''t be changed'
      using errcode = 'check_violation';
  end if;
  return new;
end;
$function$;
