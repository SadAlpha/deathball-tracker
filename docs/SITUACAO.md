# Situação atual do projeto (12/12/2026)

## Em uma frase

O app funciona, mas os anúncios só entram digitados à mão. Isso dá trabalho demais, e o dono do projeto
avalia que, desse jeito, ninguém vai usar: é mais fácil abrir o mercado dentro do próprio jogo.

## O que já existe

- App web publicado: https://sadalpha.github.io/deathball-tracker/ (exige login; cadastro aberto)
- Banco Supabase/Postgres com regras de acesso (RLS): só quem fez login lê, e a gravação passa por uma função.
- Catálogo inicial de 28 itens, lidos de vídeos do jogo, com nomes em português e inglês, RAP e quantidade existente.
- Busca tolerante a erros e acentos (`db/migrations/0002_functions.sql`, função `search_items`).
- Modelo de dados com item → anúncio → observação. Variantes podem ficar desconhecidas; um lote de 15x é um anúncio;
  há regras para anúncios duplicados e para anúncios que sumiram (`db/migrations/0001_schema.sql`).
- Página do item com anúncios separados por variante e ordenados por preço por unidade.
- Formulário de anúncio manual (`packages/web/src/pages/NewListing.tsx`).
- Testes automáticos de lógica, interface e banco, que rodam no GitHub Actions antes de cada publicação.

## Como o mercado do jogo funciona (observado em vídeo)

- **Listagem Global**: mercado entre servidores. Até 10 anúncios por jogador e taxa de 1% a 3%. A vitrine mostra
  um preço por item, RAP, quantidade existente, "X vendidos em 24 horas" e "Y% abaixo do RAP".
  Abrindo um item, aparecem os anúncios individuais.
- **Estandes**: dentro de cada servidor. A tela "Localizar" lista os vendedores de um item em vários servidores,
  por preço, com teleporte.
- Cada cópia tem variante: grau (Base, A, A+, S), Shiny, Legacy, contador e até 5 acessórios.
- Um lote (ex.: 15x) é comprado inteiro. A loja só atualiza quando é fechada e aberta de novo.

## O problema

O dono queria que, ao entrar no jogo, o app pegasse todas as informações do mercado sozinho.
Isso não é possível sem quebrar regras: as listagens ficam nos servidores do jogo e nenhuma API pública as expõe.

Restrições que não podem ser quebradas:

- Nada de exploits, executores, injeção ou leitura de memória do Roblox (risco de banimento).
- Nada de contas robô nem macros que cliquem ou naveguem pelo jogador.
- Nada de raspar sites de terceiros sem autorização (Traderie, TradingKeep, Vaulted Values X; nenhum tem API pública).
- Sem contato com a desenvolvedora (Small World Games) por enquanto.

## Alternativas já consideradas

1. Digitação manual: é a que existe hoje, e dá trabalho demais.
2. Colar um print e o app ler o texto (OCR), com confirmação: menos trabalho, mas ainda um passo a mais.
3. Compartilhar a janela do Roblox com o site (o mesmo recurso de compartilhar tela do Discord/Meet), e o site ler e
   registrar sozinho o que o jogador abre, sem digitar nada. Limitação: só captura o que o jogador abre, e o valor
   depende de muitos usuários.

## A pergunta em aberto

Existe um jeito de coletar os dados com esforço quase zero, respeitando todas as restrições acima?
Ou de o app valer a pena mesmo com poucos usuários, oferecendo algo que o jogo não oferece?
