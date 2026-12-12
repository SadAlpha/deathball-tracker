-- Regras de acesso.
-- O app é fechado: só usuários com login (convidados) leem os dados.
-- Ninguém escreve direto nas tabelas; contribuições passam por record_capture(),
-- que identifica quem enviou pelo login e ignora qualquer "contributor_id" vindo do app.


-- ---------------------------------------------------------------- RLS em todas as tabelas
do $$
declare t text;
begin
  foreach t in array array['rarity','item_category','attachment_type','item','item_name','attachment',
                           'seller','server','capture','listing','listing_attachment',
                           'listing_observation','item_stat_observation','contributor']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    if t <> 'contributor' then
      execute format('grant select on public.%I to authenticated', t);
      execute format('create policy "membros leem" on public.%I for select to authenticated using (true)', t);
    end if;
  end loop;
end $$;

-- Cada pessoa vê só o próprio registro de contribuidor.
grant select on public.contributor to authenticated;
create policy "ve o proprio registro" on public.contributor for select to authenticated
  using (auth_user_id = auth.uid());

-- A view respeita as regras de quem consulta.
alter view public.listing_with_status set (security_invoker = true);
revoke all on public.listing_with_status from anon, authenticated;
grant select on public.listing_with_status to authenticated;

-- ---------------------------------------------------------------- funções
revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function public.f_norm(text) to authenticated;
grant execute on function public.search_items(text, int) to authenticated;
grant execute on function public.record_capture(jsonb, jsonb) to authenticated;
grant usage on schema public to authenticated;
