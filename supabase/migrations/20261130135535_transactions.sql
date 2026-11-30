-- Task:     6.4
-- Author:   ranganath0108
-- Purpose:  transactions: income, expense and transfer between two accounts (one row)
-- Decision: D-05 (multi-user from day one), D-26, D-27

-- Lets transactions link to (user_id, account id), so the database rejects an account that
-- belongs to another user. A plain foreign key would only check that the account exists.
alter table public.accounts
  add constraint accounts_user_id_id_key unique (user_id, id);

create table public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  kind text not null check (kind in ('income', 'expense', 'transfer')),
  -- Always positive; kind gives the direction.
  amount numeric(14, 2) not null check (amount > 0),
  -- The account affected. For a transfer, the account the money leaves.
  account_id uuid not null,
  -- Transfers only: the account the money arrives in.
  to_account_id uuid,
  -- Income and expense only. Plain foreign key: system categories have no owner, so a
  -- composite key cannot match them. The API checks the category is a system one or the
  -- caller's own, and that its kind matches (task 9.10).
  category_id uuid references public.categories (id),
  occurred_at timestamptz not null,
  note text check (length(note) <= 500),
  source text not null default 'manual' check (source in ('manual', 'sms', 'email', 'statement')),
  -- Id from the original alert or statement line, so a re-import cannot double-count.
  external_ref text,
  created_at timestamptz not null default now(),
  -- Soft delete: rows are never removed by the client.
  deleted_at timestamptz,

  constraint transactions_account_fk
    foreign key (user_id, account_id) references public.accounts (user_id, id),
  constraint transactions_to_account_fk
    foreign key (user_id, to_account_id) references public.accounts (user_id, id),
  constraint transactions_kind_fields_chk check (
    (kind = 'transfer'
      and to_account_id is not null and to_account_id <> account_id and category_id is null)
    or
    (kind in ('income', 'expense') and to_account_id is null and category_id is not null)
  ),
  -- Manual rows have no external_ref (null), so any number of them is allowed.
  constraint transactions_user_source_ref_key unique (user_id, source, external_ref)
);

-- Main list: a user's live transactions, newest first. Per-account views.
create index transactions_user_id_occurred_at_idx
  on public.transactions (user_id, occurred_at desc)
  where deleted_at is null;
create index transactions_user_id_account_id_idx
  on public.transactions (user_id, account_id);

alter table public.transactions enable row level security;

-- Explicit grants: this project does not auto-grant new tables to the API roles.
-- No delete (set deleted_at instead). kind is not updatable: it fixes which fields apply.
grant select on public.transactions to authenticated;
grant insert (
  user_id, kind, amount, account_id, to_account_id, category_id,
  occurred_at, note, source, external_ref
) on public.transactions to authenticated;
grant update (
  amount, account_id, to_account_id, category_id, occurred_at, note, deleted_at
) on public.transactions to authenticated;

create policy "transactions_select_own" on public.transactions
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy "transactions_insert_own" on public.transactions
  for insert to authenticated
  with check (user_id = (select auth.uid()));

create policy "transactions_update_own" on public.transactions
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
