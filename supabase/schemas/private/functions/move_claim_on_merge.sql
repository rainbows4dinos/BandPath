CREATE OR REPLACE FUNCTION private.move_claim_on_merge()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if new.merged_into is not null and old.merged_into is null then
    update public.workspaces w set listing_id = new.merged_into
    where w.listing_id = new.id
      and not exists (select 1 from public.workspaces o where o.listing_id = new.merged_into);
  end if;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "private"."move_claim_on_merge"() FROM PUBLIC;
