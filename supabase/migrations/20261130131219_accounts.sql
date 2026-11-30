-- Task:     6.2
-- Author:   ranganath0108
-- Purpose:  accounts table (bank, cash, credit card, wallet) owned by a user
-- Decision: D-05 (multi-user from day one), D-26, D-27

create table public.accounts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (length(btrim(name)) between 1 and 100),
  type text not null check (type in ('bank', 'cash', 'credit_card', 'wallet')),
  -- Starting balance only. The current balance is computed from this plus transactions
  -- (task 8.4), never stored, so it cannot drift.
  opening_balance numeric(14, 2) not null default 0,
  -- Archive instead of delete so past transactions keep their account.
  archived_at timestamptz,
  created_at timestamptz not null default now()
);

-- One active account per name per user (case-insensitive); archived names can be reused.
create unique index accounts_user_id_name_idx
  on public.accounts (user_id, lower(btrim(name)))
  where archived_at is null;

alter table public.accounts enable row level security;

-- Explicit grants: this project does not auto-grant new tables to the API roles.
-- No delete: accounts are archived (archived_at), never removed by the client.
grant select on public.accounts to authenticated;
grant insert (user_id, name, type, opening_balance) on public.accounts to authenticated;
grant update (name, type, opening_balance, archived_at) on public.accounts to authenticated;

create policy "accounts_select_own" on public.accounts
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy "accounts_insert_own" on public.accounts
  for insert to authenticated
  with check (user_id = (select auth.uid()));

create policy "accounts_update_own" on public.accounts
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
