-- The few Supabase objects our migrations depend on (supabase/README.md), so plain Postgres
-- can run them. Local and CI only; never applied to the Supabase cloud project.

create role anon nologin noinherit;
create role authenticated nologin noinherit;
create role service_role nologin noinherit bypassrls;
-- The login role PostgREST connects as before switching to anon/authenticated per request.
-- Throwaway password for the ephemeral test database; not a secret.
create role authenticator login noinherit password 'postgres';
grant anon, authenticated, service_role to authenticator;

create schema extensions;
create schema auth;

grant usage on schema public, extensions, auth to anon, authenticated, service_role;
alter database postgres set search_path = "$user", public, extensions;

-- Minimal auth.users: just the columns our SQL uses.
create table auth.users (
  id uuid primary key,
  email text,
  raw_user_meta_data jsonb not null default '{}'::jsonb
);

-- Same contract as Supabase: the caller's id from the JWT claims set for the request.
create function auth.uid()
returns uuid
language sql stable
as $$
  select coalesce(
    nullif(current_setting('request.jwt.claim.sub', true), ''),
    (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub')
  )::uuid
$$;
