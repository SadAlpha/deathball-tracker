# Deathball Trading Tracker

Banco comunitário do mercado de Deathball (Roblox): catálogo de itens, busca em português e inglês,
anúncios com variantes e lotes, histórico de preços e, nas próximas etapas, envio de prints confirmados.

O projeto não interage com o Roblox: não usa executores, injeção, leitura de memória, macros nem contas automáticas.
Os dados entram por formulário ou por print enviado e confirmado por uma pessoa.

## Estrutura

| Pasta | Conteúdo |
| --- | --- |
| `db/migrations` | Esquema do banco (Postgres/Supabase), em ordem numérica |
| `db/seed` | Tabelas de apoio e catálogo inicial (itens vistos nos vídeos de 12/12/2026) |
| `db/tests` | Testes do banco: regras do anúncio, duplicados, disponibilidade, busca |
| `packages/core` | Lógica em TypeScript: números do jogo ("38.99M"), lotes, variantes, notas da vitrine |
| `db/local` | Simulação do Supabase usada só nos testes locais |
| `scripts` | Scripts de apoio: banco temporário para testes, arquivo único de instalação (`build-deploy.sh`) |

## Rodar os testes

Requisitos: Node 20+ e PostgreSQL 16 com as extensões `pg_trgm` e `unaccent`.

```bash
npm install
npm test            # lógica + banco
npm run test:core   # só a lógica
npm run test:db     # só o banco (cria e apaga um Postgres temporário)
```

## Modelo de dados em uma frase

**Item** (o que é) → **anúncio** (quem vende, qual variante, quantas unidades, por quanto) →
**observação** (quem viu, quando, com qual print). Variante desconhecida fica em branco; RAP nunca é tratado como preço;
um lote de 15x é um único anúncio com compra obrigatória do lote inteiro.

Decisões, pendências e histórico do projeto: veja o documento "Registro do projeto".
