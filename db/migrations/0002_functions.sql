-- ---------------------------------------------------------------- busca PT/EN
-- Tolera acentos, maiúsculas, erros de digitação e palavras parciais.
create or replace function search_items(q text, max_results int default 10)
returns table (item_id bigint, slug text, matched_name text, lang text, score real)
language sql stable
set search_path = public, extensions
as $$
  with input as (select f_norm(coalesce(q, '')) as qn),
  scored as (
    select n.item_id, n.name, n.lang,
           greatest(
             similarity(n.name_norm, i.qn),
             -- palavra parecida dentro de um nome mais longo vale um pouco menos que o nome inteiro
             0.9 * word_similarity(i.qn, n.name_norm),
             case when n.name_norm = i.qn then 1.0
                  when n.name_norm like i.qn || '%' then 0.9
                  when n.name_norm like '%' || i.qn || '%' then 0.75
                  else 0 end
           )::real as score
    from item_name n, input i
    where length(i.qn) > 0
      and (n.name_norm % i.qn or i.qn <% n.name_norm or n.name_norm like '%' || i.qn || '%')
  ),
  best as (
    select distinct on (s.item_id) s.item_id, s.name, s.lang, s.score
    from scored s
    order by s.item_id, s.score desc
  )
  select b.item_id, it.slug, b.name, b.lang, b.score
  from best b join item it on it.id = b.item_id
  order by b.score desc, b.name
  limit greatest(max_results, 1)
$$;

-- ---------------------------------------------------------------- contribuidor do login atual
-- No Supabase, auth.uid() é o usuário logado. Sem login (testes, importações), devolve NULL.
create or replace function current_contributor() returns bigint
language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_id  bigint;
begin
  if v_uid is null then return null; end if;
  select id into v_id from contributor where auth_user_id = v_uid;
  if v_id is null then
    insert into contributor (auth_user_id, display_name)
    values (v_uid, coalesce(nullif(split_part(auth.jwt()->>'email', '@', 1), ''), 'Contribuidor'))
    on conflict (auth_user_id) do update set auth_user_id = excluded.auth_user_id
    returning id into v_id;
  end if;
  return v_id;
end $$;

-- ---------------------------------------------------------------- vendedores e servidores
create or replace function resolve_seller(p jsonb) returns bigint
language plpgsql security definer set search_path = public as $$
declare
  v_id bigint;
  v_rid bigint := nullif(p->>'roblox_user_id', '')::bigint;
  v_user text := nullif(btrim(p->>'username'), '');
  v_disp text := nullif(btrim(p->>'display_name'), '');
begin
  if p is null or jsonb_typeof(p) = 'null' or (v_rid is null and v_user is null and v_disp is null) then
    return null;
  end if;
  if v_rid is not null then
    select id into v_id from seller where roblox_user_id = v_rid;
  end if;
  if v_id is null and v_user is not null then
    select id into v_id from seller where lower(username) = lower(v_user);
  end if;
  -- Só nome de exibição (ex.: estande): liga a um vendedor que também só tem nome de exibição.
  -- Limitação conhecida: nomes de exibição não são únicos no Roblox.
  if v_id is null and v_user is null and v_rid is null then
    select id into v_id from seller
     where username is null and roblox_user_id is null and lower(display_name) = lower(v_disp)
     order by id limit 1;
  end if;
  if v_id is null then
    insert into seller (roblox_user_id, username, display_name) values (v_rid, v_user, v_disp)
    returning id into v_id;
  else
    update seller set
      roblox_user_id = coalesce(roblox_user_id, v_rid),
      username       = coalesce(username, v_user),
      display_name   = coalesce(v_disp, display_name)
    where id = v_id;
  end if;
  return v_id;
end $$;

create or replace function resolve_server(p_code text, p_players int, p_capacity int, p_at timestamptz)
returns bigint language plpgsql security definer set search_path = public as $$
declare v_id bigint;
begin
  if nullif(btrim(p_code), '') is null then return null; end if;
  insert into server (short_code, last_players, last_capacity, last_seen_at)
  values (btrim(p_code), p_players, p_capacity, p_at)
  on conflict (short_code) do update set
    last_players  = coalesce(excluded.last_players, server.last_players),
    last_capacity = coalesce(excluded.last_capacity, server.last_capacity),
    last_seen_at  = greatest(server.last_seen_at, excluded.last_seen_at)
  returning id into v_id;
  return v_id;
end $$;

-- ---------------------------------------------------------------- registro de uma captura
-- p_capture: {contributor_id, captured_at, source, screen, shop_reopened, screenshot_path,
--             covers: {channel, item_id, seller}  -- opcional: a captura mostra TODOS os anúncios
--                                                  -- daquele item/vendedor; os ausentes viram "sumiu"}
-- p_listings: [{channel, side, item_id, seller:{...}, server:{short_code, players, capacity},
--               grade, shiny, legacy, counter_value, dual_wield, mutation,
--               attachments:[ids], attachments_complete, quantity, total_price, confidence, raw}]
--
-- Regra de duplicados: N anúncios idênticos no MESMO print = N anúncios.
-- Em prints diferentes, um anúncio idêntico é o MESMO anúncio, até que apareçam mais cópias juntas.
create or replace function record_capture(p_capture jsonb, p_listings jsonb)
returns bigint language plpgsql security definer set search_path = public, extensions as $$
declare
  v_cap      bigint;
  v_at       timestamptz := coalesce((p_capture->>'captured_at')::timestamptz, now());
  v_reopen   boolean := (p_capture->>'shop_reopened')::boolean;
  v_matched  bigint[] := '{}';
  r          record;
  v_need     int;
  v_existing bigint[];
  v_ids      bigint[];
  v_id       bigint;
  v_cov      jsonb := p_capture->'covers';
  v_cov_seller bigint;
begin
  if jsonb_typeof(coalesce(p_listings, '[]'::jsonb)) <> 'array' then
    raise exception 'p_listings precisa ser uma lista';
  end if;

  insert into capture (contributor_id, captured_at, source, screen, shop_reopened, screenshot_path, notes)
  -- Com login, o contribuidor vem do login; um contributor_id enviado pelo app é ignorado.
  values (coalesce(current_contributor(), (p_capture->>'contributor_id')::bigint), v_at, p_capture->>'source', p_capture->>'screen',
          v_reopen, p_capture->>'screenshot_path', p_capture->>'notes')
  returning id into v_cap;

  -- Normaliza cada anúncio observado numa linha com chave de identidade.
  if to_regclass('pg_temp._obs') is not null then drop table pg_temp._obs; end if;
  create temp table _obs on commit drop as
  select
    ord,
    x->>'channel'                                   as channel,
    coalesce(x->>'side', 'sell')                    as side,
    (x->>'item_id')::bigint                         as item_id,
    resolve_seller(x->'seller')                     as seller_id,
    resolve_server(x->'server'->>'short_code', (x->'server'->>'players')::int,
                   (x->'server'->>'capacity')::int, v_at) as server_id,
    nullif(x->>'grade', '')                         as grade,
    (x->>'shiny')::boolean                          as shiny,
    (x->>'legacy')::boolean                         as legacy,
    (x->>'counter_value')::bigint                   as counter_value,
    (x->>'dual_wield')::boolean                     as dual_wield,
    nullif(x->>'mutation', '')                      as mutation,
    (x->>'attachments_complete')::boolean           as attachments_complete,
    coalesce((select array_agg(a::bigint order by a::bigint)
                from jsonb_array_elements_text(coalesce(x->'attachments', '[]'::jsonb)) a), '{}') as attachments,
    (x->>'quantity')::int                           as quantity,
    (x->>'total_price')::bigint                     as total_price,
    coalesce((x->>'confidence')::numeric, 0.6)      as confidence,
    x->'raw'                                        as raw
  from jsonb_array_elements(coalesce(p_listings, '[]'::jsonb)) with ordinality as t(x, ord);

  -- Agrupa anúncios idênticos dentro desta captura.
  for r in
    select channel, side, item_id, seller_id, server_id, grade, shiny, legacy, counter_value,
           dual_wield, mutation, attachments_complete, attachments, quantity, total_price,
           max(confidence) as confidence, count(*)::int as n, jsonb_agg(raw order by ord) as raws
    from _obs
    group by channel, side, item_id, seller_id, server_id, grade, shiny, legacy, counter_value,
             dual_wield, mutation, attachments_complete, attachments, quantity, total_price
  loop
    v_need := r.n;

    -- Anúncios já conhecidos com a mesma identidade, ainda não sumidos nem vendidos.
    select coalesce(array_agg(id order by last_seen_at desc, id), '{}') into v_existing
    from (
      select l.id, l.last_seen_at
      from listing l
      where l.channel = r.channel and l.side = r.side and l.item_id = r.item_id
        and l.seller_id is not distinct from r.seller_id
        and l.grade is not distinct from r.grade
        and l.shiny is not distinct from r.shiny
        and l.legacy is not distinct from r.legacy
        and l.counter_value is not distinct from r.counter_value
        and l.quantity = r.quantity and l.total_price = r.total_price
        and l.sold_reported_at is null
        and (l.gone_at is null or l.gone_at < l.last_seen_at)
        and coalesce((select array_agg(la.attachment_id order by la.attachment_id)
                        from listing_attachment la where la.listing_id = l.id), '{}') = r.attachments
        and not (l.id = any (v_matched))
      order by l.last_seen_at desc, l.id
      limit v_need
    ) s;

    v_ids := v_existing;

    -- Atualiza os existentes.
    update listing set
      last_seen_at      = greatest(last_seen_at, v_at),
      last_confirmed_at = case when v_reopen then greatest(coalesce(last_confirmed_at, v_at), v_at)
                               else last_confirmed_at end,
      server_id         = coalesce(r.server_id, server_id),
      gone_at           = null
    where id = any (v_existing);

    -- Cria os que faltam.
    while coalesce(array_length(v_ids, 1), 0) < v_need loop
      insert into listing (channel, side, item_id, seller_id, server_id, grade, shiny, legacy,
                           counter_value, dual_wield, mutation, attachments_complete,
                           quantity, total_price, first_seen_at, last_seen_at, last_confirmed_at)
      values (r.channel, r.side, r.item_id, r.seller_id, r.server_id, r.grade, r.shiny, r.legacy,
              r.counter_value, r.dual_wield, r.mutation, r.attachments_complete,
              r.quantity, r.total_price, v_at, v_at, case when v_reopen then v_at end)
      returning id into v_id;
      insert into listing_attachment (listing_id, attachment_id)
      select v_id, unnest(r.attachments);
      v_ids := v_ids || v_id;
    end loop;

    insert into listing_observation (listing_id, capture_id, observed_at, was_present, confidence, raw)
    select lid, v_cap, v_at, true, r.confidence, r.raws->((ord - 1)::int)
    from unnest(v_ids) with ordinality as u(lid, ord);

    v_matched := v_matched || v_ids;
  end loop;

  -- Captura completa: o que deveria aparecer e não apareceu passa a "sumiu".
  -- Só vale com a loja recém-aberta, porque a loja não se atualiza sozinha.
  if v_cov is not null and v_reopen is true then
    v_cov_seller := resolve_seller(v_cov->'seller');
    with gone as (
      update listing l set gone_at = v_at
      where l.channel = v_cov->>'channel'
        and (v_cov->>'item_id' is null or l.item_id = (v_cov->>'item_id')::bigint)
        and (v_cov_seller is null or l.seller_id = v_cov_seller)
        and (v_cov->>'item_id' is not null or v_cov_seller is not null)
        and not (l.id = any (v_matched))
        and l.last_seen_at < v_at
        and l.sold_reported_at is null
        and (l.gone_at is null or l.gone_at < l.last_seen_at)
      returning l.id
    )
    insert into listing_observation (listing_id, capture_id, observed_at, was_present, confidence)
    select id, v_cap, v_at, false, 0.8 from gone;
  end if;

  return v_cap;
end $$;
