-- Catálogo inicial: itens vistos nos vídeos do Trading Hall de 12/12/2026 (jogo em português).
-- Nomes em português são traduções automáticas do jogo. Nome em inglês só quando apareceu
-- em inglês no próprio jogo (official) ou numa lista da comunidade (community_alias).
-- Categoria e raridade ficam 'unknown' quando não apareceram na tela.

create temp table _seed (slug text, category text, rarity text, pt text, en text, en_kind text);
insert into _seed values
  ('fornecedores-de-db',          'sword',   'secret',    'Fornecedores de DB',          null,            null),
  ('katana-do-lufus',             'sword',   'divine',    'Katana do Lufus',             null,            null),
  ('lotus-do-esquecimento',       'sword',   'unknown',   'Lótus do Esquecimento',       null,            null),
  ('lunive',                      'sword',   'secret',    'Lunive',                      'Lunive',        'official'),
  ('holiday-bells',               'item',    'unknown',   'Holiday Bells',               'Holiday Bells', 'official'),
  ('sombra-demoniaca',            'sword',   'secret',    'Sombra Demoníaca',            null,            null),
  ('cortador-de-nebulosa',        'sword',   'secret',    'Cortador de Nebulosa',        null,            null),
  ('dalia-de-cristal',            'sword',   'mythic',    'Dália de Cristal',            'Crystal Dahlia','community_alias'),
  ('espada-de-cristal',           'sword',   'mythic',    'Espada de Cristal',           null,            null),
  ('interruptor-de-morte',        'sword',   'secret',    'Interruptor de Morte',        null,            null),
  ('engolir',                     'sword',   'mythic',    'Engolir',                     null,            null),
  ('cabeca-flamejante-colossal',  'sword',   'mythic',    'Cabeça Flamejante Colossal',  null,            null),
  ('garota-da-california',        'unknown', 'unknown',   'Garota da Califórnia',        null,            null),
  ('bastao-de-outono',            'sword',   'divine',    'Bastão de Outono',            null,            null),
  ('snowsicle',                   'sword',   'legendary', 'Snowsicle',                   'Snowsicle',     'official'),
  ('katana-de-keilos',            'sword',   'divine',    'Katana de Keilos',            null,            null),
  ('espada-do-dragao',            'sword',   'divine',    'Espada do Dragão',            null,            null),
  ('enigma',                      'sword',   'unknown',   'Enigma',                      'Enigma',        'community_alias'),
  ('sacerdote-de-marfim',         'sword',   'unknown',   'Sacerdote de Marfim',         null,            null),
  ('cornucopia',                  'sword',   'unknown',   'Cornucópia',                  null,            null),
  ('lamina-verde-de-natal',       'sword',   'unknown',   'Lâmina Verde de Natal',       null,            null),
  ('colosso',                     'sword',   'unknown',   'Colosso',                     null,            null),
  ('foice-cristalina',            'sword',   'unknown',   'Foice Cristalina',            null,            null),
  ('lamina-infernal',             'sword',   'unknown',   'Lâmina Infernal',             null,            null),
  ('livro-do-dragao',             'item',    'unknown',   'Livro do Dragão',             null,            null),
  ('cosmic-book',                 'item',    'unknown',   'Cosmic Book',                 'Cosmic Book',   'official'),
  ('livro-basico',                'item',    'unknown',   'Livro Básico',                null,            null),
  ('ceifador-estiloso',           'unknown', 'unknown',   'Ceifador Estiloso',           null,            null);

insert into item (slug, category_code, rarity_code)
select slug, category, rarity from _seed;

insert into item_name (item_id, lang, name, kind)
select i.id, 'pt', s.pt, 'game_translation' from _seed s join item i on i.slug = s.slug;

insert into item_name (item_id, lang, name, kind)
select i.id, 'en', s.en, s.en_kind from _seed s join item i on i.slug = s.slug where s.en is not null;

-- Data "Limitado ~ ..." vista nos detalhes (horário do jogo; fuso não informado).
update item set limited_date = '2026-11-07 04:32' where slug = 'fornecedores-de-db';
update item set limited_date = '2025-04-13 14:20' where slug = 'espada-do-dragao';

-- Acessórios vistos no Inventário e nos detalhes de anúncios.
insert into attachment (type_code, name_pt, name_en) values
  ('finisher',  'Flashkill',                  'Flashkill'),
  ('finisher',  'Queimadura de Congelamento', null),
  ('pose',      'Protetor',                   null),
  ('explosion', 'Ascensão Amaldiçoada',       null),
  ('explosion', 'Perfurador do Céu',          null),
  ('aura',      'Espírito',                   null),
  ('enchant',   'Elétrico I',                 'Electric I'),
  ('enchant',   'Elétrico II',                'Electric II'),
  ('enchant',   'Elétrico III',               'Electric III'),
  ('enchant',   'Flame I',                    'Flame I'),
  ('enchant',   'Flame II',                   'Flame II'),
  ('enchant',   'Flame III',                  'Flame III'),
  ('enchant',   'Gelo I',                     null),
  ('enchant',   'Frost II',                   'Frost II');

-- Estatísticas mostradas pelo jogo nos vídeos.
insert into contributor (display_name) values ('Análise dos vídeos de 12/12/2026');

insert into capture (contributor_id, captured_at, source, screen, notes)
select id, '2026-12-12 14:19:00-03', 'import', 'market_catalog', 'Valores lidos dos vídeos do Trading Hall'
from contributor where display_name = 'Análise dos vídeos de 12/12/2026';

insert into item_stat_observation (item_id, capture_id, observed_at, grade, shiny, rap, existing_count, showcase_price)
select i.id, c.id, c.captured_at, v.grade, v.shiny, v.rap, v.existing, v.showcase
from (values
  ('fornecedores-de-db',          null, null,   35050000::bigint,  1010::bigint,  null::bigint),
  ('katana-do-lufus',             'A',  true,   2130000,           4950,          1499000),
  ('lunive',                      null, null,   40000000,          4900,          null),
  ('holiday-bells',               null, null,   500000,            1000,          null),
  ('sombra-demoniaca',            null, null,   60000000,          11070,         null),
  ('cortador-de-nebulosa',        null, null,   16000000,          194,           null),
  ('dalia-de-cristal',            null, null,   17990000,          13500,         null),
  ('espada-de-cristal',           null, null,   27000000,          467,           null),
  ('interruptor-de-morte',        null, null,   9500000,           1510,          null),
  ('engolir',                     'S',  true,   6000000000,        21,            1000000000),
  ('cabeca-flamejante-colossal',  'S',  true,   1010000000,        220,           300000000),
  ('garota-da-california',        null, null,   10000,             158790,        null),
  ('bastao-de-outono',            null, null,   22000,             183870,        null),
  ('snowsicle',                   null, null,   20000,             18610,         null),
  ('katana-de-keilos',            null, null,   130000,            446470,        null),
  ('espada-do-dragao',            'A',  null,   350000,            453880,        null)
) as v(slug, grade, shiny, rap, existing, showcase)
join item i on i.slug = v.slug
cross join (select id, captured_at from capture where notes = 'Valores lidos dos vídeos do Trading Hall') c;
