import { useEffect, useState, type FormEvent } from "react";
import type { Session } from "@supabase/supabase-js";
import { supabase, supabaseConfigured } from "./supabase";
import { href, useRoute } from "./router";
import { Home } from "./pages/Home";
import { ItemPage } from "./pages/ItemPage";
import { Login } from "./pages/Login";
import { NewListing } from "./pages/NewListing";

export function App() {
  const route = useRoute();
  const [session, setSession] = useState<Session | null | undefined>(undefined);
  const [query, setQuery] = useState(route.name === "home" ? route.q : "");

  useEffect(() => {
    supabase.auth.getSession().then(({ data }) => setSession(data.session));
    const { data } = supabase.auth.onAuthStateChange((_e, s) => setSession(s));
    return () => data.subscription.unsubscribe();
  }, []);

  useEffect(() => {
    if (route.name === "home") setQuery(route.q);
  }, [route]);

  if (!supabaseConfigured) {
    return <main className="page"><p className="error">O app não foi configurado com o endereço do banco.</p></main>;
  }
  if (session === undefined) return <main className="page"><p className="muted">Carregando…</p></main>;
  if (!session) return <Login />;

  function search(e: FormEvent) {
    e.preventDefault();
    window.location.hash = href({ name: "home", q: query.trim() });
  }

  return (
    <>
      <header className="topbar">
        <a className="brand" href={href({ name: "home", q: "" })}>
          <span className="gem" aria-hidden="true" />
          <span>Deathball Tracker</span>
        </a>
        <form className="search" onSubmit={search} role="search">
          <input
            type="search"
            placeholder="Buscar item (português ou inglês)"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            aria-label="Buscar item"
          />
        </form>
        <nav className="top-actions">
          <a className="button primary" href={href({ name: "new", slug: null })}>+ Anúncio</a>
          <button className="link" onClick={() => supabase.auth.signOut()}>Sair</button>
        </nav>
      </header>
      {route.name === "home" && <Home q={route.q} />}
      {route.name === "item" && <ItemPage slug={route.slug} />}
      {route.name === "new" && <NewListing key={route.slug ?? "new"} slug={route.slug} />}
      {route.name === "notfound" && (
        <main className="page">
          <p>Página não encontrada.</p>
          <a href={href({ name: "home", q: "" })}>Ir para o catálogo</a>
        </main>
      )}
    </>
  );
}
