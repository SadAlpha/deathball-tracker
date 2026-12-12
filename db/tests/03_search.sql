-- Critério de aceite da Etapa 1: a busca acha o item certo em 1º lugar em pelo menos 95%
-- de 50 consultas com erros de digitação, sem acento, parciais ou em inglês.
do $$
declare
  r record;
  hits int := 0;
  total int := 0;
  got text;
begin
  for r in select * from (values
    ('fornecedores de db', 'fornecedores-de-db'),
    ('fornecedores db', 'fornecedores-de-db'),
    ('fornecedres de db', 'fornecedores-de-db'),
    ('FORNECEDORES DE DB', 'fornecedores-de-db'),
    ('katana do lufus', 'katana-do-lufus'),
    ('katana lufus', 'katana-do-lufus'),
    ('katana do lufos', 'katana-do-lufus'),
    ('  katana   do lufus ', 'katana-do-lufus'),
    ('lotus esquecimento', 'lotus-do-esquecimento'),
    ('lótus do esquecimeto', 'lotus-do-esquecimento'),
    ('lunive', 'lunive'),
    ('luniv', 'lunive'),
    ('holiday bells', 'holiday-bells'),
    ('holliday bels', 'holiday-bells'),
    ('sombra demoniaca', 'sombra-demoniaca'),
    ('sombra demonica', 'sombra-demoniaca'),
    ('cortador nebulosa', 'cortador-de-nebulosa'),
    ('cortador de nebuloza', 'cortador-de-nebulosa'),
    ('nebulosa', 'cortador-de-nebulosa'),
    ('dalia de cristal', 'dalia-de-cristal'),
    ('crystal dahlia', 'dalia-de-cristal'),
    ('dalia cristal', 'dalia-de-cristal'),
    ('espada de cristal', 'espada-de-cristal'),
    ('interruptor de morte', 'interruptor-de-morte'),
    ('interuptor morte', 'interruptor-de-morte'),
    ('engolir', 'engolir'),
    ('engulir', 'engolir'),
    ('cabeca flamejante', 'cabeca-flamejante-colossal'),
    ('cabeça flamejante colosal', 'cabeca-flamejante-colossal'),
    ('flamejante', 'cabeca-flamejante-colossal'),
    ('garota california', 'garota-da-california'),
    ('garota da califórnia', 'garota-da-california'),
    ('bastao outono', 'bastao-de-outono'),
    ('bastão de outuno', 'bastao-de-outono'),
    ('snowsicle', 'snowsicle'),
    ('snowcicle', 'snowsicle'),
    ('katana keilos', 'katana-de-keilos'),
    ('keilos', 'katana-de-keilos'),
    ('espada do dragao', 'espada-do-dragao'),
    ('espada dragão', 'espada-do-dragao'),
    ('enigima', 'enigma'),
    ('sacerdote marfim', 'sacerdote-de-marfim'),
    ('sacerdote de marfin', 'sacerdote-de-marfim'),
    ('cornocopia', 'cornucopia'),
    ('lamina verde natal', 'lamina-verde-de-natal'),
    ('coloso', 'colosso'),
    ('foice cristal', 'foice-cristalina'),
    ('cosmic', 'cosmic-book'),
    ('livro basico', 'livro-basico'),
    ('lamina infernau', 'lamina-infernal')
  ) as q(query, expected)
  loop
    total := total + 1;
    select slug into got from search_items(r.query, 1);
    if got is not distinct from r.expected then
      hits := hits + 1;
    else
      raise notice 'erro: "%" → % (esperado %)', r.query, coalesce(got, 'nada'), r.expected;
    end if;
  end loop;
  raise notice 'busca: % de % corretas (% %%)', hits, total, round(100.0 * hits / total, 1);
  assert total = 50, format('o teste deveria ter 50 consultas, tem %s', total);
  assert hits::numeric / total >= 0.95, format('busca abaixo de 95%%: %s/%s', hits, total);
end $$;

-- Busca vazia não quebra e não devolve nada.
do $$
begin
  assert (select count(*) from search_items('', 5)) = 0, 'busca vazia devolveu resultados';
  assert (select count(*) from search_items(null, 5)) = 0, 'busca nula devolveu resultados';
end $$;
