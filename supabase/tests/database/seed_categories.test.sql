-- Task:     6.7
-- Purpose:  the seeded system categories exist, are shared and are read-only for users
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

insert into auth.users (id, email) values ('aaaaaaaa-0000-0000-0000-000000000000', 'alice@example.com');

select is((select count(*)::int from public.categories where user_id is null and kind = 'expense'), 19, '19 system expense categories are seeded');
select is((select count(*)::int from public.categories where user_id is null and kind = 'income'), 8, '8 system income categories are seeded');
select is((select count(*)::int from public.categories where user_id is null and archived_at is not null), 0, 'no seeded category starts archived');
select ok(exists (select 1 from public.categories where user_id is null and name = 'Investments' and kind = 'expense'), 'Investments is a system expense category');
select ok(exists (select 1 from public.categories where user_id is null and name = 'Salary' and kind = 'income'), 'Salary is a system income category');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"aaaaaaaa-0000-0000-0000-000000000000","role":"authenticated"}', true);

select is((select count(*)::int from public.categories), 27, 'a new user sees all 27 system categories');
select lives_ok($$update public.categories set name = 'Hacked' where name = 'Groceries'$$, 'renaming a system category does not error (but changes nothing)');
reset role;
select is((select count(*)::int from public.categories where name = 'Groceries' and user_id is null), 1, 'the system category was not changed');

select * from finish();
rollback;
