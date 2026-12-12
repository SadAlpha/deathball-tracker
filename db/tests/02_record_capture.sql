-- Regra de duplicados, confirmação de disponibilidade e "sumiu".
begin;

create temp table _t as
select (select id from item where slug = 'fornecedores-de-db') as item,
       (select id from item where slug = 'engolir') as item2,
       (select id from attachment where name_pt = 'Flashkill') as att;

do $$
declare
  t record;
  v_l jsonb;
  v_cap bigint;
  n int;
begin
  select * into t from _t;
  v_l := jsonb_build_object('channel', 'locate', 'item_id', t.item,
           'seller', jsonb_build_object('username', 'iov3andpeace'),
           'quantity', 1, 'total_price', 34000000);

  -- 1) Dois anúncios idênticos no MESMO print = dois anúncios.
  perform record_capture('{"source":"screenshot","screen":"locate","shop_reopened":true,
                           "captured_at":"2026-12-12T15:00:00-03"}', jsonb_build_array(v_l, v_l));
  select count(*) into n from listing where item_id = t.item;
  assert n = 2, format('esperava 2 anúncios, há %s', n);

  -- 2) O mesmo print de novo, mais tarde: continuam dois (não duplica).
  perform record_capture('{"source":"screenshot","screen":"locate","shop_reopened":true,
                           "captured_at":"2026-12-12T15:10:00-03"}', jsonb_build_array(v_l, v_l));
  select count(*) into n from listing where item_id = t.item;
  assert n = 2, format('reenvio duplicou anúncios: %s', n);

  -- 3) Print com só um: casa com um existente, não cria novo.
  perform record_capture('{"source":"screenshot","screen":"locate","shop_reopened":false,
                           "captured_at":"2026-12-12T15:20:00-03"}', jsonb_build_array(v_l));
  select count(*) into n from listing where item_id = t.item;
  assert n = 2, format('print com um anúncio criou novo: %s', n);

  -- 4) Mesmo vendedor, preço diferente = anúncio diferente.
  perform record_capture('{"source":"screenshot","screen":"locate","shop_reopened":true,
                           "captured_at":"2026-12-12T15:30:00-03"}',
          jsonb_build_array(v_l || '{"total_price":35000000}'));
  select count(*) into n from listing where item_id = t.item;
  assert n = 3, format('preço diferente deveria criar anúncio: %s', n);

  -- 5) Mesma identidade, mas com grau ou acessório diferente = anúncio diferente.
  perform record_capture('{"source":"screenshot","screen":"locate"}',
          jsonb_build_array(v_l || '{"grade":"S"}',
                            v_l || jsonb_build_object('attachments', jsonb_build_array(t.att))));
  select count(*) into n from listing where item_id = t.item;
  assert n = 5, format('variante diferente deveria criar anúncio: %s', n);

  -- 6) Lote 15x é um anúncio com quantidade 15.
  perform record_capture('{"source":"manual","screen":"booth"}',
          jsonb_build_array(jsonb_build_object('channel','booth','item_id',t.item2,
            'seller', jsonb_build_object('display_name','EDWARD'),
            'quantity',15,'total_price',150000000)));
  assert (select count(*) = 1 and min(quantity) = 15 and min(unit_price) = 10000000
          from listing where item_id = t.item2), 'lote 15x mal registrado';

  -- 7) Vendedor só com nome de exibição é reaproveitado.
  perform record_capture('{"source":"manual","screen":"booth"}',
          jsonb_build_array(jsonb_build_object('channel','booth','item_id',t.item2,
            'seller', jsonb_build_object('display_name','edward'),
            'quantity',1,'total_price',9000000)));
  assert (select count(*) from seller where lower(display_name) = 'edward') = 1, 'vendedor duplicado';

  -- 8) Observações gravadas uma por anúncio visto.
  assert (select count(*) from listing_observation o join listing l on l.id = o.listing_id
          where l.item_id = t.item and l.total_price = 34000000 and l.grade is null
            and not exists (select 1 from listing_attachment la where la.listing_id = l.id)) = 5,
    'esperava 5 observações (2 + 2 + 1)';
end $$;

-- Confirmação só conta com a loja reaberta; captura completa marca ausentes como "sumiu".
do $$
declare
  t record;
  v_l jsonb;
  st text;
begin
  select * into t from _t;
  delete from listing;
  v_l := jsonb_build_object('channel','global_listing','item_id',t.item2,'quantity',1,'total_price',1000000000,'grade','S','shiny',true);

  perform record_capture(format('{"source":"screenshot","screen":"item_page","shop_reopened":false,"captured_at":"%s"}', now())::jsonb,
                         jsonb_build_array(v_l));
  select status into st from listing_with_status where item_id = t.item2;
  assert st = 'unconfirmed', format('sem reabrir a loja deveria ser unconfirmed, veio %s', st);

  perform record_capture(format('{"source":"screenshot","screen":"item_page","shop_reopened":true,"captured_at":"%s"}', now() + interval '1 minute')::jsonb,
                         jsonb_build_array(v_l));
  select status into st from listing_with_status where item_id = t.item2;
  assert st = 'recent', format('com a loja reaberta deveria ser recent, veio %s', st);

  -- Captura completa SEM reabrir: nada some.
  perform record_capture(format('{"source":"screenshot","screen":"item_page","shop_reopened":false,"captured_at":"%s",
                                  "covers":{"channel":"global_listing","item_id":%s}}', now() + interval '2 minutes', t.item2)::jsonb,
                         '[]'::jsonb);
  select status into st from listing_with_status where item_id = t.item2;
  assert st = 'recent', 'captura sem reabrir não pode marcar sumiço';

  -- Captura completa COM reabrir e o anúncio ausente: sumiu.
  perform record_capture(format('{"source":"screenshot","screen":"item_page","shop_reopened":true,"captured_at":"%s",
                                  "covers":{"channel":"global_listing","item_id":%s}}', now() + interval '3 minutes', t.item2)::jsonb,
                         '[]'::jsonb);
  select status into st from listing_with_status where item_id = t.item2;
  assert st = 'gone', format('deveria ter sumido, veio %s', st);

  -- Um anúncio idêntico depois do sumiço é um anúncio NOVO (o jogador anunciou de novo);
  -- o antigo continua como "sumiu", preservando o histórico.
  perform record_capture(format('{"source":"screenshot","screen":"item_page","shop_reopened":true,"captured_at":"%s"}', now() + interval '4 minutes')::jsonb,
                         jsonb_build_array(v_l));
  assert (select count(*) from listing where item_id = t.item2) = 2, 'reanúncio deveria criar anúncio novo';
  assert (select count(*) filter (where status = 'gone') = 1 and count(*) filter (where status = 'recent') = 1
          from listing_with_status where item_id = t.item2), 'esperava um sumido e um recente';
end $$;

rollback;
