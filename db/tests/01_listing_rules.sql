-- Regras básicas do anúncio. Tudo roda numa transação desfeita no fim.
begin;

do $$
declare
  v_item bigint := (select id from item where slug = 'fornecedores-de-db');
  v_id   bigint;
  v_unit numeric;
begin
  -- Lote de 15x por 300M: um único anúncio, preço por unidade calculado.
  insert into listing (channel, item_id, quantity, total_price, first_seen_at, last_seen_at)
  values ('booth', v_item, 15, 300000000, now(), now()) returning id into v_id;
  select unit_price into v_unit from listing where id = v_id;
  assert v_unit = 20000000, format('preço por unidade errado: %s', v_unit);
  assert (select count(*) from listing where item_id = v_item) = 1, 'lote virou vários anúncios';
  assert (select lot_required from listing where id = v_id), 'lote deveria ser obrigatório por padrão';

  -- Preço por unidade não inteiro é guardado com precisão.
  insert into listing (channel, item_id, quantity, total_price, first_seen_at, last_seen_at)
  values ('booth', v_item, 3, 100, now(), now()) returning id into v_id;
  assert (select round(unit_price, 4) from listing where id = v_id) = 33.3333, 'divisão imprecisa';

  -- Variante desconhecida fica NULL, sem valor inventado.
  assert (select grade is null and shiny is null and legacy is null from listing where id = v_id),
    'variante deveria ficar desconhecida';
end $$;

-- Quantidade zero e preço zero são rejeitados.
do $$
begin
  begin
    insert into listing (channel, item_id, quantity, total_price, first_seen_at, last_seen_at)
    values ('booth', (select id from item limit 1), 0, 10, now(), now());
    raise exception 'quantidade zero foi aceita';
  exception when check_violation then null;
  end;
  begin
    insert into listing (channel, item_id, quantity, total_price, first_seen_at, last_seen_at)
    values ('booth', (select id from item limit 1), 1, 0, now(), now());
    raise exception 'preço zero foi aceito';
  exception when check_violation then null;
  end;
  begin
    insert into listing (channel, item_id, grade, quantity, total_price, first_seen_at, last_seen_at)
    values ('booth', (select id from item limit 1), 'Z', 1, 10, now(), now());
    raise exception 'grau inexistente foi aceito';
  exception when check_violation then null;
  end;
end $$;

-- RAP não existe no anúncio: só em item_stat_observation.
do $$
begin
  assert not exists (select 1 from information_schema.columns
                     where table_name = 'listing' and column_name ilike '%rap%'),
    'anúncio não deve ter coluna de RAP';
  assert (select rap from item_stat_observation s join item i on i.id = s.item_id
          where i.slug = 'fornecedores-de-db') = 35050000, 'RAP do seed incorreto';
end $$;

rollback;
