-- Raridades vistas no jogo (em português). A ordem entre Divino, Mítico e Segredo ainda é hipótese.
insert into rarity (code, label_pt, label_en, sort_rank) values
  ('unknown',   'Desconhecida', 'Unknown',   0),
  ('common',    'Comum',        'Common',    1),
  ('rare',      'Raro',         'Rare',      2),
  ('legendary', 'Lendário',     'Legendary', 3),
  ('divine',    'Divino',       'Godly',     4),
  ('mythic',    'Mítico',       'Mythical',  5),
  ('secret',    'Segredo',      'Secret',    6);

-- Categorias da barra lateral da Listagem Global e do Mercado Global.
insert into item_category (code, label_pt, label_en) values
  ('unknown', 'Desconhecida', 'Unknown'),
  ('sword',   'Espadas',      'Swords'),
  ('skin',    'Skins',        'Skins'),
  ('spray',   'Sprays',       'Sprays'),
  ('callout', 'Chamadas',     'Callouts'),
  ('emote',   'Emotes',       'Emotes'),
  ('item',    'Itens',        'Items');

-- Acessórios que se acoplam a uma espada (detalhe do Inventário).
insert into attachment_type (code, label_pt, label_en) values
  ('finisher',  'Finalizador', 'Finisher'),
  ('explosion', 'Explosão',    'Explosion'),
  ('aura',      'Aura',        'Aura'),
  ('pose',      'Pose',        'Pose'),
  ('enchant',   'Encantar',    'Enchant');
