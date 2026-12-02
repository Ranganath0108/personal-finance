-- Task:     6.6
-- Purpose:  guards that apply to every table, including ones added later:
--           RLS on, no broad API-role privileges, no automatic grants on new tables
begin;
create extension if not exists pgtap with schema extensions;
select plan(6);

select is(
  (select count(*)::int
   from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity),
  0, 'every table in public has RLS enabled');

select is(
  (select count(*)::int
   from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'r'
     and has_table_privilege('anon', c.oid, 'SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER,MAINTAIN')),
  0, 'anon has no privilege on any table in public');

select is(
  (select count(*)::int
   from pg_class c join pg_namespace n on n.oid = c.relnamespace,
        unnest(array['authenticated', 'service_role']) as r(role_name)
   where n.nspname = 'public' and c.relkind = 'r'
     and has_table_privilege(r.role_name, c.oid, 'TRUNCATE,REFERENCES,TRIGGER,MAINTAIN')),
  0, 'API roles cannot truncate, reference, trigger or maintain any table in public');

-- A table created from now on must start with no grants for the API roles.
create table public.zz_guard_probe (id int);
select is(
  (select count(*)::int
   from unnest(array['anon', 'authenticated', 'service_role']) as r(role_name)
   where has_table_privilege(r.role_name, 'public.zz_guard_probe',
     'SELECT,INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER,MAINTAIN')),
  0, 'a new table in public gets no automatic grants for API roles');

select is(
  (select count(*)::int
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and has_function_privilege('anon', p.oid, 'EXECUTE')),
  0, 'anon cannot execute any function in public');

select is(
  (select count(*)::int
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.prosecdef and has_function_privilege('authenticated', p.oid, 'EXECUTE')),
  0, 'authenticated cannot execute any SECURITY DEFINER function in public');

select * from finish();
rollback;
