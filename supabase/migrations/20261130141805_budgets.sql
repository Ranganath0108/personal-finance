-- Task:     6.5
-- Author:   ranganath0108
-- Purpose:  budgets: total spending limit, per-category spending limit, total income target
-- Decision: D-05 (multi-user from day one), D-26, D-27, D-29

create table public.budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  kind text not null check (kind in ('total_expense', 'category_expense', 'total_income')),
  -- First day of the month, so "December" has exactly one representation and the
  -- uniqueness rule below cannot be dodged with another date in the same month.
  month date not null check (extract(day from month) = 1),
  -- Only for category_expense. Plain foreign key: system categories have no owner. The API
  -- checks the category is a system one or the caller's own, and an expense category (10.5).
  category_id uuid references public.categories (id),
  amount numeric(14, 2) not null check (amount > 0),
  created_at timestamptz not null default now(),

  constraint budgets_kind_category_chk check (
    (kind = 'category_expense' and category_id is not null)
    or (kind in ('total_expense', 'total_income') and category_id is null)
  )
);

-- One budget per user, month and kind; for category budgets, one per category as well.
create unique index budgets_user_month_kind_category_idx
  on public.budgets (
    user_id,
    month,
    kind,
    coalesce(category_id, '00000000-0000-0000-0000-000000000000'::uuid)
  );

alter table public.budgets enable row level security;

-- Explicit grants: this project does not auto-grant new tables to the API roles.
-- Only the amount can be edited; to change month, kind or category, delete and re-create.
-- Budgets are really deleted (nothing else depends on them).
grant select, delete on public.budgets to authenticated;
grant insert (user_id, kind, month, category_id, amount) on public.budgets to authenticated;
grant update (amount) on public.budgets to authenticated;

create policy "budgets_select_own" on public.budgets
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy "budgets_insert_own" on public.budgets
  for insert to authenticated
  with check (user_id = (select auth.uid()));

create policy "budgets_update_own" on public.budgets
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "budgets_delete_own" on public.budgets
  for delete to authenticated
  using (user_id = (select auth.uid()));
