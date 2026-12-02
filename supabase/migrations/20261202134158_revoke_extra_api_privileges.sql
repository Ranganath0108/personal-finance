-- Task:     6.6
-- Author:   ranganath0108
-- Purpose:  remove the privileges the API roles got automatically on public tables
-- Decision: D-26, D-30
--
-- With auto-grant off, new tables still received TRUNCATE, REFERENCES, TRIGGER and MAINTAIN
-- for anon, authenticated and service_role. TRUNCATE ignores RLS and empties a whole table,
-- so none of these belong to the API roles. Needs PostgreSQL 17 (MAINTAIN).

-- Existing tables: keep only the explicit grants each migration made.
revoke truncate, references, trigger, maintain
  on all tables in schema public from anon, authenticated, service_role;

-- anon has no business with our tables at all.
revoke all on all tables in schema public from anon;

-- Tables and sequences created from now on start with no grants for the API roles, so every
-- table must grant explicitly (see supabase/README.md).
alter default privileges for role postgres in schema public
  revoke all on tables from anon, authenticated, service_role;
alter default privileges for role postgres in schema public
  revoke all on sequences from anon, authenticated, service_role;
