import { useEffect, useState, type FormEvent } from "react";
import { formatCompact, parseGems, parseQuantity } from "@dbt/core";
import { getItem, getItemsByIds, searchItems, submitListing, type Channel, type Grade, type Item } from "../api";
import { CHANNEL_LABEL, namePt } from "../labels";
import { href } from "../router";

type Tri = "unknown" | "yes" | "no";
const triValue = (t: Tri): boolean | null => (t === "unknown" ? null : t === "yes");

export function NewListing({ slug }: { slug: string | null }) {
  const [item, setItem] = useState<Item | null>(null);
  const [itemQuery, setItemQuery] = useState("");
  const [options, setOptions] = useState<Item[]>([]);
  const [channel, setChannel] = useState<Channel>("global_listing");
  const [sellerName, setSellerName] = useState("");
  const [sellerKind, setSellerKind] = useState<"username" | "display_name">("username");
  const [serverCode, setServerCode] = useState("");
  const [grade, setGrade] = useState<Grade | "unknown">("unknown");
  const [shiny, setShiny] = useState<Tri>("unknown");
  const [legacy, setLegacy] = useState<Tri>("unknown");
  const [counter, setCounter] = useState("");
  const [quantityText, setQuantityText] = useState("1");
  const [priceText, setPriceText] = useState("");
  const [reopened, setReopened] = useState<Tri>("unknown");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [done, setDone] = useState(false);

  useEffect(() => {
    if (slug) getItem(slug).then(setItem).catch((e: Error) => setError(e.message));
  }, [slug]);

  useEffect(() => {
    if (item || itemQuery.trim().length < 2) {
      setOptions([]);
      return;
    }
    let alive = true;
    const t = setTimeout(async () => {
      try {
        const hits = await searchItems(itemQuery);
        const byId = new Map((await getItemsByIds(hits.slice(0, 8).map((h) => h.item_id))).map((i) => [i.id, i]));
        if (alive) setOptions(hits.slice(0, 8).map((h) => byId.get(h.item_id)).filter((i): i is Item => Boolean(i)));
      } catch (e) {
        if (alive) setError((e as Error).message);
      }
    }, 250);
    return () => {
      alive = false;
      clearTimeout(t);
    };
  }, [itemQuery, item]);

  const quantity = parseQuantity(quantityText);
  const totalPrice = parseGems(priceText);
  const unit = quantity && totalPrice ? totalPrice / quantity : null;
  const counterValue = counter.trim() === "" ? null : Number(counter.replace(/\D/g, ""));

  // Estandes mostram o nome de exibição; Localizar e outras telas, o nome de usuário.
  useEffect(() => {
    setSellerKind(channel === "booth" ? "display_name" : "username");
  }, [channel]);

  async function submit(e: FormEvent) {
    e.preventDefault();
    setError(null);
    if (!item) return setError("Escolha o item.");
    if (!quantity) return setError("Quantidade inválida. Use um número como 1 ou 15.");
    if (!totalPrice) return setError("Preço inválido. Exemplos: 34,000,000 · 38.99M · 1.01B · 500K.");
    setBusy(true);
    try {
      await submitListing({
        channel,
        itemId: item.id,
        seller: sellerName.trim() ? { [sellerKind]: sellerName.trim() } : null,
        serverCode: serverCode.trim() || null,
        grade: grade === "unknown" ? null : grade,
        shiny: triValue(shiny),
        legacy: triValue(legacy),
        counterValue: counterValue !== null && Number.isFinite(counterValue) ? counterValue : null,
        quantity,
        totalPrice,
        shopReopened: triValue(reopened),
      });
      setDone(true);
    } catch (err) {
      setError((err as Error).message);
    } finally {
      setBusy(false);
    }
  }

  if (done && item) {
    return (
      <main className="page narrow">
        <h1>Anúncio registrado</h1>
        <p>Obrigado! O anúncio de <strong>{namePt(item)}</strong> já aparece para todos.</p>
        <div className="row">
          <a className="button primary" href={href({ name: "item", slug: item.slug })}>Ver o item</a>
          <button
            onClick={() => {
              setDone(false);
              setPriceText("");
              setQuantityText("1");
            }}
          >
            Registrar outro do mesmo item
          </button>
        </div>
      </main>
    );
  }

  return (
    <main className="page narrow">
      <h1>Registrar anúncio</h1>
      <p className="muted small">
        Preencha só o que você viu na tela. O que não apareceu fica como "não sei"; o app nunca completa por conta própria.
      </p>
      <form onSubmit={submit} className="stack">
        <fieldset>
          <legend>Item</legend>
          {item ? (
            <div className="row">
              <strong>{namePt(item)}</strong>
              <button type="button" className="link" onClick={() => { setItem(null); setItemQuery(""); }}>trocar</button>
            </div>
          ) : (
            <div className="combo">
              <input
                placeholder="Digite o nome em português ou inglês"
                value={itemQuery}
                onChange={(e) => setItemQuery(e.target.value)}
                aria-label="Buscar item"
              />
              {options.length > 0 && (
                <ul className="combo-list">
                  {options.map((o) => (
                    <li key={o.id}>
                      <button type="button" onClick={() => { setItem(o); setOptions([]); }}>
                        {namePt(o)} <span className="muted small">{o.rarity?.label_pt}</span>
                      </button>
                    </li>
                  ))}
                </ul>
              )}
            </div>
          )}
        </fieldset>

        <fieldset>
          <legend>Onde você viu</legend>
          <div className="seg">
            {(Object.keys(CHANNEL_LABEL) as Channel[]).map((c) => (
              <button type="button" key={c} className={channel === c ? "on" : ""} onClick={() => setChannel(c)}>
                {CHANNEL_LABEL[c]}
              </button>
            ))}
          </div>
          <label>
            Vendedor {channel === "booth" ? "(nome que aparece no estande)" : "(nome de usuário)"} — opcional
            <input value={sellerName} onChange={(e) => setSellerName(e.target.value)} />
          </label>
          <label>
            Código do servidor — opcional
            <input placeholder="ex.: 007576" value={serverCode} onChange={(e) => setServerCode(e.target.value)} />
          </label>
        </fieldset>

        <fieldset>
          <legend>Variante</legend>
          <div className="grid2">
            <label>
              Grau
              <select value={grade} onChange={(e) => setGrade(e.target.value as Grade | "unknown")}>
                <option value="unknown">Não sei</option>
                <option value="base">Base</option>
                <option value="A">A</option>
                <option value="A+">A+</option>
                <option value="S">S</option>
              </select>
            </label>
            <TriSelect label="Shiny" value={shiny} onChange={setShiny} />
            <TriSelect label="Legacy" value={legacy} onChange={setLegacy} />
            <label>
              Contador na carta
              <input inputMode="numeric" placeholder="ex.: 000246" value={counter} onChange={(e) => setCounter(e.target.value)} />
            </label>
          </div>
        </fieldset>

        <fieldset>
          <legend>Preço</legend>
          <div className="grid2">
            <label>
              Quantidade do lote
              <input value={quantityText} onChange={(e) => setQuantityText(e.target.value)} placeholder="1, 15, 15x" />
            </label>
            <label>
              Preço total em gems
              <input value={priceText} onChange={(e) => setPriceText(e.target.value)} placeholder="34,000,000 ou 38.99M" />
            </label>
          </div>
          <p className="preview" aria-live="polite">
            {totalPrice && quantity
              ? quantity > 1
                ? `Lote de ${quantity}: ${formatCompact(totalPrice)} no total, ${formatCompact(unit ?? 0)} por unidade. Compra só do lote inteiro.`
                : `Preço: ${totalPrice.toLocaleString("pt-BR")} (${formatCompact(totalPrice)})`
              : "Digite quantidade e preço para ver o preço por unidade."}
          </p>
          <TriSelect
            label="Você fechou e abriu a loja logo antes de ver?"
            value={reopened}
            onChange={setReopened}
            help="A loja só atualiza ao reabrir. Com 'sim', o anúncio conta como confirmado."
          />
        </fieldset>

        {error && <p className="error" role="alert">{error}</p>}
        <button className="primary" disabled={busy}>{busy ? "Enviando…" : "Registrar anúncio"}</button>
      </form>
    </main>
  );
}

function TriSelect({ label, value, onChange, help }: { label: string; value: Tri; onChange: (t: Tri) => void; help?: string }) {
  return (
    <label>
      {label}
      <select value={value} onChange={(e) => onChange(e.target.value as Tri)}>
        <option value="unknown">Não sei</option>
        <option value="yes">Sim</option>
        <option value="no">Não</option>
      </select>
      {help && <span className="muted small">{help}</span>}
    </label>
  );
}
