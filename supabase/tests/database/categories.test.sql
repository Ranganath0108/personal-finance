-- Task:     6.3
-- Purpose:  categories: system vs own visibility, RLS isolation, constraints, grants
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

-- The seed migration adds the real system categories; start from an empty list so
-- these tests control exactly which system rows exist.
delete from public.categories where user_id is null;

insert into auth.users (id, email) values
  ('11111111-1111-1111-1111-111111111111', 'alice@example.com'),
  ('22222222-2222-2222-2222-222222222222', 'bob@example.com');
insert into public.categories (user_id, name, kind) values
  (null, 'Food', 'expense'), (null, 'Salary', 'income'),
  ('22222222-2222-2222-2222-222222222222', 'Bob Secret', 'expense');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}', true);

select is((select count(*)::int from public.categories), 2, 'a user sees system categories but not another user''s');
select lives_ok($$insert into public.categories (name, kind) values ('Gym', 'expense')$$, 'a user can create a category');
select is((select user_id from public.categories where name = 'Gym'), '11111111-1111-1111-1111-111111111111'::uuid, 'user_id defaults to the caller');
select throws_ok($$insert into public.categories (user_id, name, kind) values (null, 'Sneaky', 'expense')$$, '42501', null, 'a user cannot create a system category');
select lives_ok($$update public.categories set name = 'Hacked' where name = 'Food'$$, 'renaming a system category does not error (but changes nothing)');
select throws_ok($$update public.categories set kind = 'income' where name = 'Gym'$$, '42501', null, 'kind cannot be changed');
select lives_ok($$insert into public.categories (name, kind) values (' food ', 'expense')$$, 'a custom name equal to a system name is allowed in the database (the API rejects it)');
select lives_ok($$insert into public.categories (name, kind) values ('Food', 'income')$$, 'the same name with another kind is allowed');
select throws_ok($$insert into public.categories (name, kind) values ('GYM', 'expense')$$, '23505', null, 'duplicate custom name is rejected, ignoring case');
select lives_ok($$update public.categories set archived_at = now() where name = 'Gym'; insert into public.categories (name, kind) values ('Gym', 'expense')$$, 'an archived category''s name can be reused');
select throws_ok($$insert into public.categories (name, kind) values ('x', 'transfer')$$, '23514', null, 'invalid kind is rejected');
select throws_ok($$delete from public.categories where name = 'Gym'$$, '42501', null, 'a user cannot delete a category');

reset role;
select is((select name from public.categories where user_id is null and kind = 'expense'), 'Food', 'the system category was not changed');

set local role anon;
select throws_ok($$select * from public.categories$$, '42501', null, 'anon cannot read categories');
select throws_ok($$select * from public.categories where user_id is null$$, '42501', null, 'anon cannot read system categories either');

select * from finish();
rollback;
