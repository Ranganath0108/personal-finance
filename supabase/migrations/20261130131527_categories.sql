-- Task:     6.3
-- Author:   ranganath0108
-- Purpose:  categories: system defaults (user_id null) plus each user's own
-- Decision: D-05 (multi-user from day one), D-26, D-27

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  -- null = system default, readable by everyone and editable by nobody through the API.
  user_id uuid default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (length(btrim(name)) between 1 and 100),
  kind text not null check (kind in ('income', 'expense')),
  -- Archive instead of delete so past transactions keep their category.
  archived_at timestamptz,
  created_at timestamptz not null default now()
);

-- One active category per owner, kind and name (case-insensitive). System rows share one "owner".
create unique index categories_owner_kind_name_idx
  on public.categories (
    coalesce(user_id, '00000000-0000-0000-0000-000000000000'::uuid),
    kind,
    lower(btrim(name))
  )
  where archived_at is null;

-- Not enforced here: a custom category duplicating a system default of the same kind. A unique
-- index cannot span two owners, so the API rejects it (task 9.12) instead of a trigger.

alter table public.categories enable row level security;

-- Explicit grants: this project does not auto-grant new tables to the API roles.
-- No delete (archive instead) and kind cannot be changed once created.
grant select on public.categories to authenticated;
grant insert (user_id, name, kind) on public.categories to authenticated;
grant update (name, archived_at) on public.categories to authenticated;

create policy "categories_select_system_or_own" on public.categories
  for select to authenticated
  using (user_id is null or user_id = (select auth.uid()));

create policy "categories_insert_own" on public.categories
  for insert to authenticated
  with check (user_id = (select auth.uid()));

create policy "categories_update_own" on public.categories
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
