# Plain Postgres 17 (same major version as Supabase) plus pgTAP and pg_prove for the database tests.
FROM postgres:17
RUN apt-get update \
 && apt-get install -y --no-install-recommends postgresql-17-pgtap libtap-parser-sourcehandler-pgtap-perl \
 && rm -rf /var/lib/apt/lists/*
