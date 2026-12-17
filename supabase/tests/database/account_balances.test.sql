-- Task:     8.4
-- Purpose:  account_balances: computed balance per account, isolation, grants
begin;
create extension if not exists pgtap with schema extensions;
select plan(9);

insert into auth.users (id, email) values
  ('aaaaaaaa-0000-0000-0000-000000000000', 'alice@example.com'),
  ('bbbbbbbb-0000-0000-0000-000000000000', 'bob@example.com');
insert into public.categories (id, user_id, name, kind) values
  ('cccccccc-0000-0000-0000-000000000001', null, 'Test spend', 'expense'),
  ('cccccccc-0000-0000-0000-000000000002', null, 'Test pay', 'income');
insert into public.accounts (id, user_id, name, type, opening_balance) values
  ('a0000000-0000-0000-0000-00000000000a', 'aaaaaaaa-0000-0000-0000-000000000000', 'Main', 'bank', 1000),
  ('a0000000-0000-0000-0000-00000000000b', 'aaaaaaaa-0000-0000-0000-000000000000', 'Savings', 'bank', 50),
  ('a0000000-0000-0000-0000-00000000000c', 'aaaaaaaa-0000-0000-0000-000000000000', 'Empty', 'cash', 0),
  ('a0000000-0000-0000-0000-00000000000d', 'aaaaaaaa-0000-0000-0000-000000000000', 'Card', 'credit_card', -2000),
  ('b0000000-0000-0000-0000-00000000000a', 'bbbbbbbb-0000-0000-0000-000000000000', 'Bob Bank', 'bank', 0);
insert into public.transactions
  (user_id, kind, amount, account_id, to_account_id, category_id, occurred_at, deleted_at) values
  ('aaaaaaaa-0000-0000-0000-000000000000', 'income', 200, 'a0000000-0000-0000-0000-00000000000a', null, 'cccccccc-0000-0000-0000-000000000002', now(), null),
  ('aaaaaaaa-0000-0000-0000-000000000000', 'expense', 75.25, 'a0000000-0000-0000-0000-00000000000a', null, 'cccccccc-0000-0000-0000-000000000001', now(), null),
  ('aaaaaaaa-0000-0000-0000-000000000000', 'transfer', 100, 'a0000000-0000-0000-0000-00000000000a', 'a0000000-0000-0000-0000-00000000000b', null, now(), null),
  ('aaaaaaaa-0000-0000-0000-000000000000', 'expense', 999, 'a0000000-0000-0000-0000-00000000000a', null, 'cccccccc-0000-0000-0000-000000000001', now(), now()),
  ('aaaaaaaa-0000-0000-0000-000000000000', 'expense', 300, 'a0000000-0000-0000-0000-00000000000d', null, 'cccccccc-0000-0000-0000-000000000001', now(), null),
  ('bbbbbbbb-0000-0000-0000-000000000000', 'income', 500, 'b0000000-0000-0000-0000-00000000000a', null, 'cccccccc-0000-0000-0000-000000000002', now(), null);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"aaaaaaaa-0000-0000-0000-000000000000","role":"authenticated"}', true);

select is((select balance from public.account_balances where name = 'Main'), 1024.75::numeric, 'opening + income - expense - transfer out, ignoring the deleted expense');
select is((select balance from public.account_balances where name = 'Savings'), 150.00::numeric, 'a transfer in adds to the receiving account');
select is((select balance from public.account_balances where name = 'Empty'), 0::numeric, 'an account with no transactions shows its opening balance');
select is((select balance from public.account_balances where name = 'Card'), -2300.00::numeric, 'a credit card can go further negative');
select is((select count(*)::int from public.account_balances), 4, 'a user sees only their own accounts');
select is((select count(*)::int from public.account_balances where name = 'Bob Bank'), 0, 'another user''s account is not visible');
select has_column('public', 'account_balances', 'archived_at', 'the view carries the account columns');
select table_privs_are('public', 'account_balances', 'authenticated', array['SELECT'], 'users can only read the view');

set local role anon;
select throws_ok($$select * from public.account_balances$$, '42501', null, 'anon cannot read balances');

select * from finish();
rollback;
