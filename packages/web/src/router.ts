import { useEffect, useState } from "react";

// Rotas por "#" porque o GitHub Pages só serve arquivos estáticos.
export type Route =
  | { name: "home"; q: string }
  | { name: "item"; slug: string }
  | { name: "new"; slug: string | null }
  | { name: "notfound" };

export function parseRoute(hash: string): Route {
  const raw = hash.replace(/^#\/?/, "");
  const [path = "", query = ""] = raw.split("?");
  const params = new URLSearchParams(query);
  const parts = path.split("/").filter(Boolean).map(decodeURIComponent);
  if (parts.length === 0) return { name: "home", q: params.get("q") ?? "" };
  if (parts[0] === "item" && parts[1]) return { name: "item", slug: parts[1] };
  if (parts[0] === "novo") return { name: "new", slug: params.get("item") };
  return { name: "notfound" };
}

export function href(r: Route): string {
  switch (r.name) {
    case "home":
      return r.q ? `#/?q=${encodeURIComponent(r.q)}` : "#/";
    case "item":
      return `#/item/${encodeURIComponent(r.slug)}`;
    case "new":
      return r.slug ? `#/novo?item=${encodeURIComponent(r.slug)}` : "#/novo";
    default:
      return "#/";
  }
}

export function useRoute(): Route {
  const [route, setRoute] = useState(() => parseRoute(window.location.hash));
  useEffect(() => {
    const on = () => setRoute(parseRoute(window.location.hash));
    window.addEventListener("hashchange", on);
    return () => window.removeEventListener("hashchange", on);
  }, []);
  return route;
}
