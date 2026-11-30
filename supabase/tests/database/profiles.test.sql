-- Task:     6.1
-- Purpose:  profiles: signup trigger, RLS isolation, grants
begin;
create extension if not exists pgtap with schema extensions;
select plan(10);

insert into auth.users (id, email, raw_user_meta_data) values
  ('11111111-1111-1111-1111-111111111111', 'alice@example.com', '{"display_name":"Alice"}'),
  ('22222222-2222-2222-2222-222222222222', 'bob@example.com', '{}');

select is((select count(*)::int from public.profiles), 2, 'signup trigger creates a profile per user');
select is((select display_name from public.profiles where user_id = '11111111-1111-1111-1111-111111111111'), 'Alice', 'display name comes from signup metadata');
select is((select display_name from public.profiles where user_id = '22222222-2222-2222-2222-222222222222'), 'bob', 'display name falls back to the email prefix');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}', true);

select is((select count(*)::int from public.profiles), 1, 'a user sees only their own profile');
select lives_ok($$update public.profiles set display_name = 'Alice B' where user_id = '11111111-1111-1111-1111-111111111111'$$, 'a user can edit their own display name');
select lives_ok($$update public.profiles set display_name = 'hacked' where user_id = '22222222-2222-2222-2222-222222222222'$$, 'updating another user''s profile does not error (but changes nothing)');
select throws_ok($$update public.profiles set user_id = '33333333-3333-3333-3333-333333333333' where user_id = '11111111-1111-1111-1111-111111111111'$$, '42501', null, 'a user cannot change user_id');
select throws_ok($$delete from public.profiles where user_id = '11111111-1111-1111-1111-111111111111'$$, '42501', null, 'a user cannot delete a profile');

reset role;
select is((select display_name from public.profiles where user_id = '22222222-2222-2222-2222-222222222222'), 'bob', 'another user''s profile was not changed');

set local role anon;
select throws_ok($$select * from public.profiles$$, '42501', null, 'anon cannot read profiles');

select * from finish();
rollback;
