-- Looking for Shows (#409): a band sets its dates for its own page, anyone
-- signed in can see them, and the Directory filters by ranges that haven't
-- ended.
-- Run with: npm run db:test. Fixture data is fictional and rolled back.
begin;
create extension if not exists pgtap with schema extensions;

select plan(12);

insert into auth.users (id, email) values
  ('7e111111-1111-1111-1111-111111111111', 'lf-a@example.com'),
  ('7e222222-2222-2222-2222-222222222222', 'lf-b@example.com');
insert into public.workspaces (id, name) values
  ('7eaaaaaa-0000-0000-0000-0000000000a1', 'Damp Cellar'),
  ('7eaaaaaa-0000-0000-0000-0000000000a2', 'Other Band');
insert into public.workspace_members (workspace_id, user_id, role, display_name) values
  ('7eaaaaaa-0000-0000-0000-0000000000a1', '7e111111-1111-1111-1111-111111111111', 'member', 'Ada'),
  ('7eaaaaaa-0000-0000-0000-0000000000a2', '7e222222-2222-2222-2222-222222222222', 'owner', 'Bo');
insert into public.connections (id, workspace_id, name, kind, group_type, person_roles, is_us, created_by) values
  ('7ecccccc-0000-0000-0000-000000000001', '7eaaaaaa-0000-0000-0000-0000000000a1', 'Damp Cellar', 'group', 'band', '{}', true, null),
  ('7ecccccc-0000-0000-0000-000000000002', '7eaaaaaa-0000-0000-0000-0000000000a2', 'Other Band', 'group', 'band', '{}', true, null);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"7e111111-1111-1111-1111-111111111111","role":"authenticated"}', true);

select lives_ok($$ select public.set_looking_for_shows('7eaaaaaa-0000-0000-0000-0000000000a1', current_date, current_date + 30) $$,
  'any member sets dates');
select is((select open_until from public.looking_for_shows where connection_id = '7ecccccc-0000-0000-0000-000000000001'),
  current_date + 30, 'which are saved');
select lives_ok($$ select public.set_looking_for_shows('7eaaaaaa-0000-0000-0000-0000000000a1', current_date + 5, current_date + 40) $$,
  'and can change them');
select throws_ok($$ select public.set_looking_for_shows('7eaaaaaa-0000-0000-0000-0000000000a1', current_date, current_date - 1) $$,
  '22023', 'bad dates', 'not ending in the past');
select throws_ok($$ select public.set_looking_for_shows('7eaaaaaa-0000-0000-0000-0000000000a1', current_date, current_date + 400) $$,
  '22023', 'bad dates', 'at most a year');
select throws_ok($$ select public.set_looking_for_shows('7eaaaaaa-0000-0000-0000-0000000000a2', current_date, current_date + 10) $$,
  '42501', 'not a member', 'not for another band');
select throws_ok($$ insert into public.looking_for_shows (connection_id, workspace_id, open_until)
  values ('7ecccccc-0000-0000-0000-000000000002', '7eaaaaaa-0000-0000-0000-0000000000a1', current_date) $$,
  '42501', null, 'the table itself takes no writes');

select set_config('request.jwt.claims', '{"sub":"7e222222-2222-2222-2222-222222222222","role":"authenticated"}', true);
select is((public.directory_page('7eaaaaaa-0000-0000-0000-0000000000a2', false, p_looking => true) -> 'rows' -> 0 ->> 'id'),
  '7ecccccc-0000-0000-0000-000000000001', 'the Directory filter finds it');

-- A range that's ended doesn't count.
reset role;
-- Yesterday where the viewing band is (Los Angeles, the default), not in UTC.
update public.looking_for_shows set open_from = (now() at time zone 'America/Los_Angeles')::date - 20,
  open_until = (now() at time zone 'America/Los_Angeles')::date - 1;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"7e222222-2222-2222-2222-222222222222","role":"authenticated"}', true);
select is(jsonb_array_length(public.directory_page('7eaaaaaa-0000-0000-0000-0000000000a2', false, p_looking => true) -> 'rows'), 0,
  'an ended range drops out');

select set_config('request.jwt.claims', '{"sub":"7e111111-1111-1111-1111-111111111111","role":"authenticated"}', true);
select public.set_looking_for_shows('7eaaaaaa-0000-0000-0000-0000000000a1', current_date, null);
select is((select count(*)::int from public.looking_for_shows), 0, 'no until stops looking');

reset role;
set local role anon;
select throws_ok($$ select * from public.looking_for_shows $$, '42501', null, 'signed out sees nothing');

-- Today is the band's (#409): far west of UTC, its today can be UTC's yesterday.
reset role;
update public.workspaces set time_zone = 'Pacific/Pago_Pago' where id = '7eaaaaaa-0000-0000-0000-0000000000a1';
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"7e111111-1111-1111-1111-111111111111","role":"authenticated"}', true);
select lives_ok($$ select public.set_looking_for_shows('7eaaaaaa-0000-0000-0000-0000000000a1',
  (now() at time zone 'Pacific/Pago_Pago')::date, (now() at time zone 'Pacific/Pago_Pago')::date) $$,
  'until today, in the band''s time zone');

select * from finish();
rollback;
