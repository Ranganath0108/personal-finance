-- Task:     6.1
-- Author:   ranganath0108
-- Purpose:  profiles table, one row per user, created automatically on signup
-- Decision: D-05 (multi-user from day one), D-26

create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Explicit grants: this project does not auto-grant new tables to the API roles.
-- Users may read their own row and edit only display_name. Rows are created by the
-- trigger below and removed by the cascade from auth.users, never by the client.
grant select on public.profiles to authenticated;
grant update (display_name) on public.profiles to authenticated;

create policy "profiles_select_own" on public.profiles
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Create the profile when a user signs up. SECURITY DEFINER so it can insert past RLS;
-- empty search_path so it cannot be tricked into calling look-alike objects.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (user_id, display_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', split_part(new.email, '@', 1))
  );
  return new;
end;
$$;

-- Not meant to be callable through the API (it would be exposed as an RPC otherwise).
revoke execute on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
