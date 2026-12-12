import { useEffect, useMemo, useState } from "react";
import { getItem, getItemStats, getListings, type Item, type ItemStat, type Listing } from "../api";
import { CHANNEL_LABEL, RARITY_CLASS, STATUS_LABEL, gems, gemsShort, nameEn, namePt, timeAgo, variantLabel } from "../labels";
import { href } from "../router";

export function ItemPage({ slug }: { slug: string }) {
  const [item, setItem] = useState<Item | null | undefined>(undefined);
  const [stats, setStats] = useState<ItemStat[]>([]);
  const [listings, setListings] = useState<Listing[]>([]);
  const [showOld, setShowOld] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let alive = true;
    setItem(undefined);
    setError(null);
    (async () => {
      try {
        const it = await getItem(slug);
        if (!alive) return;
        setItem(it);
        if (it) {
          const [s, l] = await Promise.all([getItemStats(it.id), getListings(it.id)]);
          if (!alive) return;
          setStats(s);
          setListings(l);
        }
      } catch (e) {
        if (alive) setError((e as Error).message);
      }
    })();
    return () => {
      alive = false;
    };
  }, [slug]);

  // Estatística mais recente por variante (o jogo pode mostrar RAP diferente para cada variante).
  const latestStats = useMemo(() => {
    const seen = new Map<string, ItemStat>();
    for (const s of stats) {
      const k = `${s.grade}|${s.shiny}`;
      if (!seen.has(k)) seen.set(k, s);
    }
    return [...seen.values()];
  }, [stats]);

  const groups = useMemo(() => {
    const visible = listings.filter((l) => showOld || l.status === "recent" || l.status === "unconfirmed");
    const m = new Map<string, Listing[]>();
    for (const l of visible) {
      const k = variantLabel(l);
      m.set(k, [...(m.get(k) ?? []), l]);
    }
    return [...m.entries()].map(([label, ls]) => ({
      label,
      listings: ls.sort((a, b) => a.unit_price - b.unit_price),
    }));
  }, [listings, showOld]);

  const hiddenCount = listings.filter((l) => l.status === "gone" || l.status === "sold_reported").length;

  if (error) return <main className="page"><p className="error">Não foi possível carregar: {error}</p></main>;
  if (item === undefined) return <main className="page"><p className="muted">Carregando…</p></main>;
  if (item === null)
    return (
      <main className="page">
        <p>Item não encontrado.</p>
        <a href={href({ name: "home", q: "" })}>Voltar ao catálogo</a>
      </main>
    );

  return (
    <main className="page">
      <a className="back" href={href({ name: "home", q: "" })}>← Catálogo</a>
      <header className={`item-head ${RARITY_CLASS[item.rarity_code] ?? ""}`}>
        <h1>{namePt(item)}</h1>
        {nameEn(item) && nameEn(item) !== namePt(item) && <p className="item-en">Em inglês: {nameEn(item)}</p>}
        <p className="item-meta">
          {item.rarity?.label_pt ?? "Raridade desconhecida"} · {item.item_category?.label_pt ?? "Categoria desconhecida"}
          {item.limited_date && <> · Limitado ~ {new Date(item.limited_date).toLocaleDateString("pt-BR")}</>}
        </p>
      </header>

      <section>
        <h2>O que o jogo mostra</h2>
        <p className="muted small">RAP e quantidade existente são números do próprio jogo. RAP não é preço de venda.</p>
        {latestStats.length === 0 ? (
          <p className="muted">Ainda não há números do jogo para este item.</p>
        ) : (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Variante</th>
                  <th className="num">RAP</th>
                  <th className="num">Existem</th>
                  <th className="num">Vendidos em 24h</th>
                  <th className="num">Preço na vitrine</th>
                  <th>Visto</th>
                </tr>
              </thead>
              <tbody>
                {latestStats.map((s) => (
                  <tr key={s.id}>
                    <td>{s.grade === null && s.shiny === null ? "Item (variante não informada)" : variantLabel(s)}</td>
                    <td className="num">{gemsShort(s.rap)}</td>
                    <td className="num">{s.existing_count?.toLocaleString("pt-BR") ?? "—"}</td>
                    <td className="num">{s.sold_24h?.toLocaleString("pt-BR") ?? "—"}</td>
                    <td className="num">{gemsShort(s.showcase_price)}</td>
                    <td>{timeAgo(s.observed_at)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>

      <section>
        <div className="section-head">
          <h2>Anúncios</h2>
          <a className="button primary" href={href({ name: "new", slug: item.slug })}>+ Registrar anúncio</a>
        </div>
        <p className="muted small">
          Separados por variante, do menor preço por unidade para o maior. Um lote (ex.: 15x) é comprado inteiro.
        </p>
        {hiddenCount > 0 && (
          <label className="inline">
            <input type="checkbox" checked={showOld} onChange={(e) => setShowOld(e.target.checked)} />
            Mostrar anúncios que sumiram ou foram vendidos ({hiddenCount})
          </label>
        )}
        {groups.length === 0 ? (
          <p className="muted">Ninguém registrou anúncios deste item ainda.</p>
        ) : (
          groups.map((g) => (
            <div key={g.label} className="variant-group">
              <h3>{g.label}</h3>
              <div className="table-wrap">
                <table>
                  <thead>
                    <tr>
                      <th className="num">Preço por unidade</th>
                      <th className="num">Lote</th>
                      <th className="num">Preço total</th>
                      <th>Onde</th>
                      <th>Vendedor</th>
                      <th>Situação</th>
                    </tr>
                  </thead>
                  <tbody>
                    {g.listings.map((l) => (
                      <tr key={l.id} className={`st-${l.status}`}>
                        <td className="num strong">{gemsShort(l.unit_price)}</td>
                        <td className="num">{l.quantity > 1 ? `${l.quantity}x` : "1"}</td>
                        <td className="num" title={gems(l.total_price)}>{gemsShort(l.total_price)}</td>
                        <td>
                          {CHANNEL_LABEL[l.channel]}
                          {l.server && <span className="muted small"> · servidor {l.server.short_code}</span>}
                        </td>
                        <td>{l.seller?.username ?? l.seller?.display_name ?? <span className="muted">não informado</span>}</td>
                        <td>
                          <span className={`badge st-${l.status}`}>{STATUS_LABEL[l.status]}</span>
                          <span className="muted small"> · visto {timeAgo(l.last_seen_at)}</span>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          ))
        )}
      </section>
    </main>
  );
}
