-- Up for Local Bills (#305): a band says so for its own page, anyone signed
-- in can see it, and the Directory filters by it.
-- Run with: npm run db:test. Fixture data is fictional and rolled back.
begin;
create extension if not exists pgtap with schema extensions;

select plan(9);

insert into auth.users (id, email) values
  ('7e111111-1111-1111-1111-111111111111', 'lb-a@example.com'),
  ('7e222222-2222-2222-2222-222222222222', 'lb-b@example.com');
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

select is(public.set_local_bills('7eaaaaaa-0000-0000-0000-0000000000a1', true), current_date, 'any member turns it on');
select is(public.set_local_bills('7eaaaaaa-0000-0000-0000-0000000000a1', true), current_date, 'turning it on again keeps the date');
select throws_ok($$ select public.set_local_bills('7eaaaaaa-0000-0000-0000-0000000000a2', true) $$,
  '42501', 'not a member', 'not for another band');
select throws_ok($$ insert into public.local_bills (connection_id, workspace_id)
  values ('7ecccccc-0000-0000-0000-000000000002', '7eaaaaaa-0000-0000-0000-0000000000a1') $$,
  '42501', null, 'the table itself takes no writes');

select set_config('request.jwt.claims', '{"sub":"7e222222-2222-2222-2222-222222222222","role":"authenticated"}', true);
select is((select count(*)::int from public.local_bills where connection_id = '7ecccccc-0000-0000-0000-000000000001'), 1,
  'other bands can see it');
select is(jsonb_array_length(public.directory_page('7eaaaaaa-0000-0000-0000-0000000000a2', false, p_local_bills => true) -> 'rows'), 1,
  'the Directory filter finds it');
select is((public.directory_page('7eaaaaaa-0000-0000-0000-0000000000a2', false, p_local_bills => true) -> 'rows' -> 0 ->> 'id'),
  '7ecccccc-0000-0000-0000-000000000001', 'and only it');

select set_config('request.jwt.claims', '{"sub":"7e111111-1111-1111-1111-111111111111","role":"authenticated"}', true);
select is(public.set_local_bills('7eaaaaaa-0000-0000-0000-0000000000a1', false), null, 'and turns it off');

reset role;
set local role anon;
select throws_ok($$ select * from public.local_bills $$, '42501', null, 'signed out sees nothing');

select * from finish();
rollback;
