-- Task:     6.2
-- Purpose:  accounts: ownership defaults, RLS isolation, constraints, grants
begin;
create extension if not exists pgtap with schema extensions;
select plan(14);

insert into auth.users (id, email) values
  ('11111111-1111-1111-1111-111111111111', 'alice@example.com'),
  ('22222222-2222-2222-2222-222222222222', 'bob@example.com');
insert into public.accounts (user_id, name, type) values ('22222222-2222-2222-2222-222222222222', 'Bob Bank', 'bank');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}', true);

select lives_ok($$insert into public.accounts (name, type, opening_balance) values ('HDFC', 'bank', 1500.50)$$, 'a user can create an account');
select is((select user_id from public.accounts where name = 'HDFC'), '11111111-1111-1111-1111-111111111111'::uuid, 'user_id defaults to the caller');
select is((select count(*)::int from public.accounts), 1, 'a user sees only their own accounts');
select lives_ok($$update public.accounts set name = 'Bob hack' where name = 'Bob Bank'$$, 'updating another user''s account does not error (but changes nothing)');
select throws_ok($$insert into public.accounts (user_id, name, type) values ('22222222-2222-2222-2222-222222222222', 'Fake', 'cash')$$, '42501', null, 'a user cannot create an account for someone else');
select throws_ok($$insert into public.accounts (name, type) values ('x', 'crypto')$$, '23514', null, 'invalid type is rejected');
select throws_ok($$insert into public.accounts (name, type) values ('   ', 'cash')$$, '23514', null, 'blank name is rejected');
select throws_ok($$insert into public.accounts (name, type) values (' hdfc ', 'bank')$$, '23505', null, 'duplicate active name is rejected, ignoring case and spaces');
select lives_ok($$update public.accounts set archived_at = now() where name = 'HDFC'; insert into public.accounts (name, type) values ('HDFC', 'bank')$$, 'an archived account''s name can be reused');
select throws_ok($$update public.accounts set user_id = '22222222-2222-2222-2222-222222222222' where name = 'HDFC'$$, '42501', null, 'a user cannot reassign user_id');
select throws_ok($$delete from public.accounts where name = 'HDFC'$$, '42501', null, 'a user cannot delete an account');
select throws_ok($$insert into public.accounts (name, type, opening_balance) values ('Big', 'bank', 1e12)$$, '22003', null, 'balance beyond numeric(14,2) is rejected');

reset role;
select is((select name from public.accounts where user_id = '22222222-2222-2222-2222-222222222222'), 'Bob Bank', 'another user''s account was not changed');

set local role anon;
select throws_ok($$select * from public.accounts$$, '42501', null, 'anon cannot read accounts');

select * from finish();
rollback;
