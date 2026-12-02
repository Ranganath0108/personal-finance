-- Task:     6.4
-- Purpose:  transactions: field rules per kind, ownership links, dedupe, soft delete, RLS, grants
begin;
create extension if not exists pgtap with schema extensions;
select plan(32);

-- The seed migration adds the real system categories; start from an empty list so
-- these tests control exactly which system rows exist.
delete from public.categories where user_id is null;

-- Fixed ids: Alice (a...), Bob (b...); her accounts A1, A2; his account B1; system categories.
insert into auth.users (id, email) values
  ('aaaaaaaa-0000-0000-0000-000000000000', 'alice@example.com'),
  ('bbbbbbbb-0000-0000-0000-000000000000', 'bob@example.com');
insert into public.accounts (id, user_id, name, type) values
  ('a1111111-0000-0000-0000-000000000001', 'aaaaaaaa-0000-0000-0000-000000000000', 'A1', 'bank'),
  ('a1111111-0000-0000-0000-000000000002', 'aaaaaaaa-0000-0000-0000-000000000000', 'A2', 'cash'),
  ('b1111111-0000-0000-0000-000000000001', 'bbbbbbbb-0000-0000-0000-000000000000', 'B1', 'bank');
insert into public.categories (id, user_id, name, kind) values
  ('cccccccc-0000-0000-0000-000000000001', null, 'Food', 'expense'),
  ('cccccccc-0000-0000-0000-000000000002', null, 'Salary', 'income');
insert into public.transactions (user_id, kind, amount, account_id, category_id, occurred_at) values
  ('bbbbbbbb-0000-0000-0000-000000000000', 'expense', 99, 'b1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now());

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"aaaaaaaa-0000-0000-0000-000000000000","role":"authenticated"}', true);

-- valid rows
select lives_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at, note) values ('expense', 500.50, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', '2026-11-30 10:00+05:30', 'lunch')$$, 'a user can add an expense');
select is((select user_id from public.transactions where note = 'lunch'), 'aaaaaaaa-0000-0000-0000-000000000000'::uuid, 'user_id defaults to the caller');
select lives_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at) values ('income', 50000, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000002', now())$$, 'a user can add an income');
select lives_ok($$insert into public.transactions (kind, amount, account_id, to_account_id, occurred_at) values ('transfer', 2000, 'a1111111-0000-0000-0000-000000000001', 'a1111111-0000-0000-0000-000000000002', now())$$, 'a user can add a transfer between two accounts in one row');
select is((select count(*)::int from public.transactions), 3, 'a user sees only their own transactions');

-- ownership
select throws_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at) values ('expense', 1, 'b1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now())$$, '23503', null, 'cannot use another user''s account');
select throws_ok($$insert into public.transactions (kind, amount, account_id, to_account_id, occurred_at) values ('transfer', 1, 'a1111111-0000-0000-0000-000000000001', 'b1111111-0000-0000-0000-000000000001', now())$$, '23503', null, 'cannot transfer to another user''s account');
select throws_ok($$insert into public.transactions (user_id, kind, amount, account_id, category_id, occurred_at) values ('bbbbbbbb-0000-0000-0000-000000000000', 'expense', 1, 'b1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now())$$, '42501', null, 'cannot create a transaction for someone else');

-- field rules
select throws_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at) values ('expense', 0, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now())$$, '23514', null, 'amount must be above zero');
select throws_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at) values ('expense', -5, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now())$$, '23514', null, 'negative amount is rejected');
select throws_ok($$insert into public.transactions (kind, amount, account_id, occurred_at) values ('transfer', 10, 'a1111111-0000-0000-0000-000000000001', now())$$, '23514', null, 'a transfer needs a destination account');
select throws_ok($$insert into public.transactions (kind, amount, account_id, to_account_id, occurred_at) values ('transfer', 10, 'a1111111-0000-0000-0000-000000000001', 'a1111111-0000-0000-0000-000000000001', now())$$, '23514', null, 'a transfer must use two different accounts');
select throws_ok($$insert into public.transactions (kind, amount, account_id, to_account_id, category_id, occurred_at) values ('transfer', 10, 'a1111111-0000-0000-0000-000000000001', 'a1111111-0000-0000-0000-000000000002', 'cccccccc-0000-0000-0000-000000000001', now())$$, '23514', null, 'a transfer has no category');
select throws_ok($$insert into public.transactions (kind, amount, account_id, occurred_at) values ('expense', 10, 'a1111111-0000-0000-0000-000000000001', now())$$, '23514', null, 'an expense needs a category');
select throws_ok($$insert into public.transactions (kind, amount, account_id, to_account_id, category_id, occurred_at) values ('income', 10, 'a1111111-0000-0000-0000-000000000001', 'a1111111-0000-0000-0000-000000000002', 'cccccccc-0000-0000-0000-000000000002', now())$$, '23514', null, 'an income has no destination account');
select throws_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at) values ('refund', 10, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now())$$, '23514', null, 'invalid kind is rejected');
select throws_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at, source) values ('expense', 10, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now(), 'telegram')$$, '23514', null, 'invalid source is rejected');
select throws_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at, note) values ('expense', 10, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now(), repeat('x', 501))$$, '23514', null, 'note longer than 500 characters is rejected');
select throws_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at) values ('expense', 1e12, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now())$$, '22003', null, 'amount beyond numeric(14,2) is rejected');

-- dedupe
select lives_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at, source, external_ref) values ('expense', 10, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now(), 'sms', 'MSG-1')$$, 'an imported transaction is accepted once');
select throws_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at, source, external_ref) values ('expense', 10, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now(), 'sms', 'MSG-1')$$, '23505', null, 'the same source and external_ref is rejected');
select lives_ok($$insert into public.transactions (kind, amount, account_id, category_id, occurred_at) values ('expense', 10, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now()), ('expense', 10, 'a1111111-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', now())$$, 'manual entries have no external_ref and can repeat');

-- edit, soft delete, grants
select lives_ok($$update public.transactions set amount = 600, note = 'lunch + tip' where note = 'lunch'$$, 'a user can edit their own transaction');
select is((select amount from public.transactions where note = 'lunch + tip'), 600.00::numeric, 'the edit was saved');
select lives_ok($$update public.transactions set deleted_at = now() where note = 'lunch + tip'$$, 'a user can soft-delete a transaction');
select is((select count(*)::int from public.transactions where note = 'lunch + tip' and deleted_at is not null), 1, 'the soft-deleted row is kept');
select throws_ok($$update public.transactions set kind = 'income' where note = 'lunch + tip'$$, '42501', null, 'kind cannot be changed');
select lives_ok($$update public.transactions set note = 'hacked' where amount = 99$$, 'updating another user''s transaction does not error (but changes nothing)');
select throws_ok($$delete from public.transactions where note = 'lunch + tip'$$, '42501', null, 'a user cannot delete a transaction');

reset role;
select is((select count(*)::int from public.transactions where note = 'hacked'), 0, 'another user''s transaction was not changed');

set local role anon;
select throws_ok($$select * from public.transactions$$, '42501', null, 'anon cannot read transactions');

reset role;
select lives_ok($$delete from auth.users where id = 'aaaaaaaa-0000-0000-0000-000000000000'$$, 'deleting a user removes their accounts and transactions without error');

select * from finish();
rollback;
