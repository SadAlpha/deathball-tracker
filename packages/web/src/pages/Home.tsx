import { useEffect, useMemo, useState } from "react";
import { getItemsByIds, listItems, searchItems, type Item } from "../api";
import { RARITY_CLASS, nameEn, namePt } from "../labels";
import { href } from "../router";

export function Home({ q }: { q: string }) {
  const [items, setItems] = useState<Item[] | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [category, setCategory] = useState<string>("all");

  useEffect(() => {
    let alive = true;
    setItems(null);
    setError(null);
    (async () => {
      try {
        if (q.trim()) {
          const hits = await searchItems(q);
          const byId = new Map((await getItemsByIds(hits.map((h) => h.item_id))).map((i) => [i.id, i]));
          const ordered = hits.map((h) => byId.get(h.item_id)).filter((i): i is Item => Boolean(i));
          if (alive) setItems(ordered);
        } else {
          const all = await listItems();
          all.sort((a, b) => namePt(a).localeCompare(namePt(b), "pt-BR"));
          if (alive) setItems(all);
        }
      } catch (e) {
        if (alive) setError((e as Error).message);
      }
    })();
    return () => {
      alive = false;
    };
  }, [q]);

  const categories = useMemo(() => {
    const m = new Map<string, string>();
    for (const i of items ?? []) m.set(i.category_code, i.item_category?.label_pt ?? i.category_code);
    return [...m.entries()].sort((a, b) => a[1].localeCompare(b[1], "pt-BR"));
  }, [items]);

  const shown = (items ?? []).filter((i) => category === "all" || i.category_code === category);

  return (
    <main className="page">
      <h1>{q ? `Resultados para "${q}"` : "Catálogo"}</h1>
      {!q && (
        <div className="chips" role="tablist" aria-label="Categoria">
          <button className={category === "all" ? "chip on" : "chip"} onClick={() => setCategory("all")}>
            Todos
          </button>
          {categories.map(([code, label]) => (
            <button key={code} className={category === code ? "chip on" : "chip"} onClick={() => setCategory(code)}>
              {label}
            </button>
          ))}
        </div>
      )}
      {error && <p className="error">Não foi possível carregar: {error}</p>}
      {items === null && !error && <p className="muted">Carregando…</p>}
      {items && shown.length === 0 && (
        <p className="muted">
          Nenhum item encontrado. Tente outro nome, em português ou em inglês.
        </p>
      )}
      <ul className="item-grid">
        {shown.map((i) => (
          <li key={i.id}>
            <a className={`item-card ${RARITY_CLASS[i.rarity_code] ?? ""}`} href={href({ name: "item", slug: i.slug })}>
              <span className="item-name">{namePt(i)}</span>
              {nameEn(i) && nameEn(i) !== namePt(i) && <span className="item-en">{nameEn(i)}</span>}
              <span className="item-meta">
                {i.rarity?.label_pt ?? "Raridade ?"} · {i.item_category?.label_pt ?? "Categoria ?"}
              </span>
            </a>
          </li>
        ))}
      </ul>
    </main>
  );
}
