-- Task:     6.5
-- Purpose:  budgets: three kinds, uniqueness per month, structural rules, RLS, grants
begin;
create extension if not exists pgtap with schema extensions;
select plan(27);

-- The seed migration adds the real system categories; start from an empty list so
-- these tests control exactly which system rows exist.
delete from public.categories where user_id is null;

insert into auth.users (id, email) values
  ('aaaaaaaa-0000-0000-0000-000000000000', 'alice@example.com'),
  ('bbbbbbbb-0000-0000-0000-000000000000', 'bob@example.com');
insert into public.categories (id, user_id, name, kind) values
  ('cccccccc-0000-0000-0000-000000000001', null, 'Food', 'expense'),
  ('cccccccc-0000-0000-0000-000000000003', null, 'Rent', 'expense');
insert into public.budgets (user_id, kind, month, amount) values
  ('bbbbbbbb-0000-0000-0000-000000000000', 'total_expense', '2026-12-01', 777);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"aaaaaaaa-0000-0000-0000-000000000000","role":"authenticated"}', true);

-- valid budgets of all three kinds
select lives_ok($$insert into public.budgets (kind, month, amount) values ('total_expense', '2026-12-01', 60000)$$, 'a user can set a total spending limit');
select is((select user_id from public.budgets where kind = 'total_expense'), 'aaaaaaaa-0000-0000-0000-000000000000'::uuid, 'user_id defaults to the caller');
select lives_ok($$insert into public.budgets (kind, month, category_id, amount) values ('category_expense', '2026-12-01', 'cccccccc-0000-0000-0000-000000000001', 8000)$$, 'a user can set a category spending limit');
select lives_ok($$insert into public.budgets (kind, month, amount) values ('total_income', '2026-12-01', 100000)$$, 'a user can set a total income target');
select is((select count(*)::int from public.budgets), 3, 'a user sees only their own budgets');
select throws_ok($$insert into public.budgets (user_id, kind, month, amount) values ('bbbbbbbb-0000-0000-0000-000000000000', 'total_income', '2026-12-01', 1)$$, '42501', null, 'cannot create a budget for someone else');

-- structural rules
select throws_ok($$insert into public.budgets (kind, month, category_id, amount) values ('total_expense', '2027-02-01', 'cccccccc-0000-0000-0000-000000000001', 1)$$, '23514', null, 'a total budget has no category');
select throws_ok($$insert into public.budgets (kind, month, amount) values ('category_expense', '2027-02-01', 1)$$, '23514', null, 'a category budget needs a category');
select throws_ok($$insert into public.budgets (kind, month, amount) values ('total_expense', '2027-02-15', 1)$$, '23514', null, 'month must be the first day of a month');
select throws_ok($$insert into public.budgets (kind, month, amount) values ('total_expense', '2027-02-01', 0)$$, '23514', null, 'amount must be above zero');
select throws_ok($$insert into public.budgets (kind, month, amount) values ('total_expense', '2027-02-01', -1)$$, '23514', null, 'negative amount is rejected');
select throws_ok($$insert into public.budgets (kind, month, amount) values ('total_expense', '2027-02-01', 1e12)$$, '22003', null, 'amount beyond numeric(14,2) is rejected');
select throws_ok($$insert into public.budgets (kind, month, amount) values ('savings', '2027-02-01', 1)$$, '23514', null, 'invalid kind is rejected');

-- uniqueness
select throws_ok($$insert into public.budgets (kind, month, amount) values ('total_expense', '2026-12-01', 1)$$, '23505', null, 'one total spending limit per month');
select throws_ok($$insert into public.budgets (kind, month, category_id, amount) values ('category_expense', '2026-12-01', 'cccccccc-0000-0000-0000-000000000001', 1)$$, '23505', null, 'one budget per category per month');
select lives_ok($$insert into public.budgets (kind, month, amount) values ('total_expense', '2027-01-01', 1)$$, 'the same kind in another month is fine');
select lives_ok($$insert into public.budgets (kind, month, category_id, amount) values ('category_expense', '2026-12-01', 'cccccccc-0000-0000-0000-000000000003', 15000)$$, 'another category in the same month is fine');

-- edit and delete
select lives_ok($$update public.budgets set amount = 9000 where kind = 'category_expense' and category_id = 'cccccccc-0000-0000-0000-000000000001'$$, 'a user can change the amount');
select is((select amount from public.budgets where kind = 'category_expense' and category_id = 'cccccccc-0000-0000-0000-000000000001'), 9000.00::numeric, 'the new amount was saved');
select throws_ok($$update public.budgets set month = '2027-03-01' where kind = 'total_income'$$, '42501', null, 'only the amount can be edited');
select lives_ok($$update public.budgets set amount = 1 where amount = 777$$, 'updating another user''s budget does not error (but changes nothing)');
select lives_ok($$delete from public.budgets where kind = 'total_income'$$, 'a user can delete their own budget');
select is((select count(*)::int from public.budgets where kind = 'total_income'), 0, 'the budget is gone');
select lives_ok($$delete from public.budgets where amount = 777$$, 'deleting another user''s budget does not error (but removes nothing)');

reset role;
select is((select amount from public.budgets where user_id = 'bbbbbbbb-0000-0000-0000-000000000000'), 777.00::numeric, 'another user''s budget was not changed or deleted');

set local role anon;
select throws_ok($$select * from public.budgets$$, '42501', null, 'anon cannot read budgets');

reset role;
select lives_ok($$delete from auth.users where id = 'aaaaaaaa-0000-0000-0000-000000000000'$$, 'deleting a user removes their budgets without error');

select * from finish();
rollback;
