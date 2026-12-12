-- Deathball Trading Tracker — esquema inicial
-- Convenções:
--   * Preços em gems, inteiros (bigint).
--   * booleano NULL = "desconhecido" (nunca inventamos características).
--   * RAP e "Existir" são estatísticas do jogo e ficam em item_stat_observation,
--     nunca junto do preço de um anúncio.

-- No Supabase as extensões ficam no esquema "extensions"; fazemos igual no ambiente local.
create schema if not exists extensions;
create extension if not exists unaccent with schema extensions;
create extension if not exists pg_trgm with schema extensions;

-- unaccent() não é IMMUTABLE; este wrapper permite usá-lo em colunas geradas e índices.
create or replace function public.f_norm(t text) returns text
language sql immutable parallel safe strict as $$
  select regexp_replace(lower(extensions.unaccent('extensions.unaccent'::regdictionary, t)), '\s+', ' ', 'g')
$$;

-- ---------------------------------------------------------------- tabelas de apoio
create table rarity (
  code      text primary key,
  label_pt  text not null,
  label_en  text,
  sort_rank int  not null
);

create table item_category (
  code      text primary key,
  label_pt  text not null,
  label_en  text
);

create table attachment_type (
  code      text primary key,
  label_pt  text not null,
  label_en  text
);

-- ---------------------------------------------------------------- catálogo
create table item (
  id             bigint generated always as identity primary key,
  slug           text not null unique check (slug ~ '^[a-z0-9-]+$'),
  category_code  text not null default 'unknown' references item_category(code),
  rarity_code    text not null default 'unknown' references rarity(code),
  is_ascended    boolean,               -- "Espadas Ascendidas"; NULL = desconhecido
  limited_date   timestamptz,           -- data em "Limitado ~ 07 de novembro de 2026" (significado exato a confirmar)
  image_url      text,
  notes          text,
  created_at     timestamptz not null default now()
);

create table item_name (
  id         bigint generated always as identity primary key,
  item_id    bigint not null references item(id) on delete cascade,
  lang       text   not null check (lang in ('pt', 'en')),
  name       text   not null check (length(btrim(name)) > 0),
  kind       text   not null check (kind in ('official', 'game_translation', 'community_alias')),
  name_norm  text   generated always as (f_norm(name)) stored,
  unique (item_id, lang, name)
);
create index item_name_trgm on item_name using gin (name_norm extensions.gin_trgm_ops);
create index item_name_item on item_name (item_id);

create table attachment (
  id               bigint generated always as identity primary key,
  type_code        text not null references attachment_type(code),
  name_pt          text,
  name_en          text,
  code4            text check (code4 ~ '^[A-Z]{4}$'),   -- ex.: WCHP; mapeamento ainda incerto
  source_item_id   bigint references item(id),
  check (name_pt is not null or name_en is not null),
  unique (type_code, name_pt),
  unique (type_code, name_en)
);

-- ---------------------------------------------------------------- pessoas e lugares
create table contributor (
  id            bigint generated always as identity primary key,
  auth_user_id  uuid unique,            -- ligação com o login (Supabase) na publicação
  display_name  text not null,
  reputation    numeric not null default 0,
  created_at    timestamptz not null default now()
);

create table seller (
  id              bigint generated always as identity primary key,
  roblox_user_id  bigint unique,
  username        text,
  display_name    text,
  created_at      timestamptz not null default now(),
  check (roblox_user_id is not null or username is not null or display_name is not null)
);
create unique index seller_username_ci on seller (lower(username)) where username is not null;

create table server (
  id             bigint generated always as identity primary key,
  short_code     text not null unique,  -- ID curto mostrado no Seletor de Servidor, ex.: 007576
  country        text,
  region         text,
  last_players   int check (last_players >= 0),
  last_capacity  int check (last_capacity > 0),
  last_seen_at   timestamptz
);

-- ---------------------------------------------------------------- capturas (um print ou um envio)
create table capture (
  id               bigint generated always as identity primary key,
  contributor_id   bigint references contributor(id),
  captured_at      timestamptz not null default now(),
  source           text not null check (source in ('manual', 'screenshot', 'ocr', 'import', 'official_feed')),
  screen           text not null check (screen in ('item_page', 'showcase', 'locate', 'booth', 'market_catalog', 'inventory', 'other')),
  shop_reopened    boolean,              -- a loja foi reaberta antes da leitura? (anúncios só atualizam ao reabrir)
  screenshot_path  text,
  notes            text
);

-- ---------------------------------------------------------------- mercado
create table listing (
  id                   bigint generated always as identity primary key,
  channel              text   not null check (channel in ('global_listing', 'booth', 'locate')),
  side                 text   not null default 'sell' check (side in ('sell', 'buy')),
  item_id              bigint not null references item(id),
  seller_id            bigint references seller(id),           -- NULL quando a tela não mostra o vendedor
  server_id            bigint references server(id),
  -- variante (NULL = desconhecido)
  grade                text   check (grade in ('base', 'A', 'A+', 'S')),
  shiny                boolean,
  legacy               boolean,
  counter_value        bigint check (counter_value >= 0),
  dual_wield           boolean,
  mutation             text,
  attachments_complete boolean,          -- a lista de acessórios foi vista inteira?
  -- lote e preço
  quantity             int    not null check (quantity > 0),
  total_price          bigint not null check (total_price > 0),
  unit_price           numeric generated always as (total_price::numeric / nullif(quantity, 0)) stored,
  lot_required         boolean not null default true,   -- confirmado: compra-se o lote inteiro
  -- disponibilidade
  first_seen_at        timestamptz not null,
  last_seen_at         timestamptz not null,
  last_confirmed_at    timestamptz,       -- última vez vista com a loja recém-aberta
  gone_at              timestamptz,       -- sumiu de uma leitura em que deveria aparecer
  sold_reported_at     timestamptz,
  created_at           timestamptz not null default now(),
  check (last_seen_at >= first_seen_at)
);
create index listing_item on listing (item_id, channel);
create index listing_seller on listing (seller_id);

create table listing_attachment (
  listing_id     bigint not null references listing(id) on delete cascade,
  attachment_id  bigint not null references attachment(id),
  primary key (listing_id, attachment_id)
);

create table listing_observation (
  id           bigint generated always as identity primary key,
  listing_id   bigint not null references listing(id) on delete cascade,
  capture_id   bigint not null references capture(id) on delete cascade,
  observed_at  timestamptz not null,
  was_present  boolean not null default true,
  confidence   numeric not null default 0.6 check (confidence between 0 and 1),
  raw          jsonb
);
create index listing_observation_listing on listing_observation (listing_id, observed_at desc);

-- Estatísticas que o próprio jogo mostra (RAP, Existir, vendidos em 24h, preço da vitrine).
create table item_stat_observation (
  id               bigint generated always as identity primary key,
  item_id          bigint not null references item(id) on delete cascade,
  capture_id       bigint references capture(id) on delete set null,
  observed_at      timestamptz not null,
  grade            text check (grade in ('base', 'A', 'A+', 'S')),   -- variante a que o número se refere, se visível
  shiny            boolean,
  rap              bigint check (rap >= 0),
  existing_count   bigint check (existing_count >= 0),
  sold_24h         int check (sold_24h >= 0),
  showcase_price   bigint check (showcase_price > 0),
  check (rap is not null or existing_count is not null or sold_24h is not null or showcase_price is not null)
);
create index item_stat_item on item_stat_observation (item_id, observed_at desc);

-- ---------------------------------------------------------------- situação do anúncio
-- recent:        confirmado (loja recém-aberta) nas últimas 24h
-- unconfirmed:   visto, mas sem confirmação recente
-- gone:          sumiu numa leitura posterior
-- sold_reported: alguém relatou a venda
create view listing_with_status as
select l.*,
  case
    when l.sold_reported_at is not null then 'sold_reported'
    when l.gone_at is not null and l.gone_at >= l.last_seen_at then 'gone'
    when l.last_confirmed_at is not null and l.last_confirmed_at > now() - interval '24 hours' then 'recent'
    else 'unconfirmed'
  end as status
from listing l;
