-- SÓ PARA TESTES LOCAIS. Imita o que o Supabase já traz pronto:
-- os papéis anon/authenticated e as funções auth.uid(), auth.jwt() e auth.role().
-- Nunca rodar este arquivo no Supabase.
do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then create role authenticated nologin; end if;
end $$;

create schema if not exists auth;
grant usage on schema auth to anon, authenticated;

-- O Supabase já dá acesso de uso ao esquema das extensões para esses papéis.
create schema if not exists extensions;
grant usage on schema extensions to anon, authenticated;

create or replace function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;

create or replace function auth.jwt() returns jsonb language sql stable as $$
  select coalesce(nullif(current_setting('request.jwt.claims', true), '')::jsonb, '{}'::jsonb)
$$;

create or replace function auth.role() returns text language sql stable as $$
  select nullif(current_setting('request.jwt.claim.role', true), '')
$$;
