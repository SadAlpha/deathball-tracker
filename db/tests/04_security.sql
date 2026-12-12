-- Regras de acesso: sem login não lê nada; com login lê, mas só grava por record_capture,
-- e o contribuidor é sempre o do login (não dá para se passar por outra pessoa).
begin;

-- Sem login (anon): nenhuma tabela legível.
set local role anon;
do $$
begin
  begin
    perform 1 from item limit 1;
    raise exception 'anon conseguiu ler item';
  exception when insufficient_privilege then null;
  end;
  begin
    perform search_items('engolir', 1);
    raise exception 'anon conseguiu usar a busca';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

-- Com login.
set local request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
set local request.jwt.claims = '{"email": "amigo@example.com"}';
set local role authenticated;
do $$
declare
  v_cap bigint;
  v_item bigint;
begin
  select item_id into v_item from search_items('engolir', 1);
  assert v_item is not null, 'membro não conseguiu buscar';
  assert (select count(*) from item) > 0, 'membro não conseguiu ler o catálogo';

  -- Gravação direta é bloqueada.
  begin
    insert into listing (channel, item_id, quantity, total_price, first_seen_at, last_seen_at)
    values ('booth', v_item, 1, 10, now(), now());
    raise exception 'membro gravou direto em listing';
  exception when insufficient_privilege then null;
  end;

  -- Gravação pela função funciona, e o contributor_id enviado é ignorado.
  v_cap := record_capture('{"source":"manual","screen":"booth","contributor_id":1}',
            jsonb_build_array(jsonb_build_object('channel','booth','item_id',v_item,'quantity',1,'total_price',5000000)));
  assert v_cap is not null, 'record_capture não devolveu captura';
end $$;
reset role;

do $$
begin
  assert (select c.auth_user_id from capture cap join contributor c on c.id = cap.contributor_id
          order by cap.id desc limit 1) = '11111111-1111-1111-1111-111111111111',
    'captura não ficou com o contribuidor do login';
  assert (select display_name from contributor where auth_user_id = '11111111-1111-1111-1111-111111111111') = 'amigo',
    'nome do contribuidor não veio do e-mail';
end $$;

-- Um membro só vê o próprio registro de contribuidor.
set local request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
set local role authenticated;
do $$
begin
  assert (select count(*) from contributor) = 0, 'membro viu contribuidores de outras pessoas';
end $$;
reset role;

rollback;
