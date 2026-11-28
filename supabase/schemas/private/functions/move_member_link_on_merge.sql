CREATE OR REPLACE FUNCTION private.move_member_link_on_merge()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if new.merged_into is not null and old.merged_into is null then
    update public.workspace_members m set connection_id = new.merged_into
    where m.connection_id = new.id
      and not exists (
        select 1 from public.workspace_members o
        where o.connection_id = new.merged_into and o.user_id <> m.user_id
      );
  end if;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "private"."move_member_link_on_merge"() FROM PUBLIC;
